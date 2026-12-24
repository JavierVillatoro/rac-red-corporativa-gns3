#!/usr/bin/env python3
"""test_fallos.py - pruebas de alta disponibilidad: apaga un equipo y mide el corte que notan los usuarios.

Para cada equipo indicado: lanza pings continuos (5 por segundo) desde varios PCs, apaga el equipo de golpe por la API de
GNS3 (como un corte de corriente; los vecinos NO ven caer el enlace, es el caso peor), espera, y cuenta los paquetes
perdidos (la web, que no responde a ping, se comprueba descargandola por HTTPS cada 0,2 s). Despues lo vuelve a encender y mide tambien el corte de la vuelta. Informe en logs/test_fallos_<fecha>.md.

    python test_fallos.py HQ-FW1 HQ-DIST1 --ventana 50 --vuelta 80 --nota "sin BFD"

--ventana: segundos que se mide con el equipo apagado; --vuelta: segundos que se mide desde que se enciende.
"""
import argparse
import datetime
import os
import re
import sys
import threading
import time

from subir_servicios import GNS3
from test_politicas import HERE, shell

INTERVALO = 0.2
WEB, STO, CPU, NET = "10.1.90.10", "10.1.70.10", "10.1.80.10", "8.8.8.8"
# equipo que se apaga -> [(PC, destino, que se comprueba)]
SONDAS = {
    "HQ-DIST1": [("HQ-PC-INV", "10.1.254.1", "VLAN 10 (pasarela en DIST1) -> borde"), ("HQ-PC-CUR", STO, "VLAN 40 (pasarela en DIST2) -> almacenamiento"),
                 ("HQ-PC-COM", "fdce:f6ae:a8d8:10fe::1", "VLAN 20 -> borde por IPv6"), ("B1-PC-INV", CPU, "B1 -> computo de HQ")],
    "HQ-CORE1": [("HQ-PC-INV", NET, "HQ -> Internet"), ("HQ-PC-CUR", WEB, "HQ -> web"), ("B1-PC-INV", CPU, "B1 -> computo de HQ")],
    "HQ-FW1": [("HQ-PC-INV", NET, "HQ -> Internet"), ("HQ-PC-CUR", WEB, "HQ -> web (DMZ)"), ("B1-PC-INV", CPU, "B1 -> computo de HQ"),
               ("TELETRAB", STO, "teletrabajo -> almacenamiento")],
    "HQ-BORDER1": [("HQ-PC-INV", NET, "HQ -> Internet"), ("B1-PC-INV", CPU, "B1 -> computo de HQ"), ("B2-PC-INV", CPU, "B2 -> computo de HQ")],
    "B1-R1": [("B1-PC-INV", CPU, "B1 -> computo de HQ"), ("B1-PC-CUR", NET, "B1 -> Internet"), ("B1-PC-VEN", STO, "B1 -> almacenamiento de HQ")],
    "B2-R1": [("B2-PC-INV", CPU, "B2 -> computo de HQ"), ("B2-PC-CUR", NET, "B2 -> Internet")],
}
AWK = ("awk '/seq=/{sub(/.*seq=/,\"\");n=$1+0;r++;if(r>1&&n>u+1){p+=n-u-1;if(n-u-1>m)m=n-u-1}u=n} "
       "/transmitted/{split($0,a,\" \");t=a[1]} END{print \"RES=\" t+0 \",\" r+0 \",\" m+0 \",\" (r?t-1-u:t)}'")


# Web: cada descarga correcta apunta la hora (uptime); el corte es el mayor hueco entre dos correctas.
WEB_ON = ("rm -f /tmp/ha.txt /tmp/ha.fin; (while [ ! -f /tmp/ha.fin ]; do wget -q -T 1 --no-check-certificate -O /dev/null https://%s/ "
          "2>/dev/null; e=$?; read u x < /proc/uptime; echo $u $e >> /tmp/ha.txt; sleep 0.2; done >/dev/null 2>&1 &)")
WEB_OFF = ("touch /tmp/ha.fin; sleep 2; awk '{n++;z=$1} $2==0{k++;if(k>1&&$1-u>m)m=$1-u;u=$1} "
           "END{printf \"RES=%d,%d,%d,%d\\n\",n,k,m*5,(k?(z-u)*5:n)}' /tmp/ha.txt")


def en_paralelo(tareas):
    hilos = [threading.Thread(target=f, args=a) for f, *a in tareas]
    [h.start() for h in hilos]
    [h.join() for h in hilos]


def medir(aux, sondas, segundos, accion):
    """Lanza los pings, ejecuta accion() a los 3 s y devuelve [(enviados, recibidos, mayor corte en s, corte al final en s)]."""
    en_paralelo([(shell, aux[pc], WEB_ON % dst if dst == WEB else "rm -f /tmp/ha.txt; (ping -i %s %s > /tmp/ha.txt 2>&1 &)" % (INTERVALO, dst), 10) for pc, dst, _ in sondas])
    time.sleep(3)
    accion()
    time.sleep(segundos)
    res = {}

    def leer(pc, dst):
        t = shell(aux[pc], WEB_OFF if dst == WEB else "kill -INT $(pidof ping) 2>/dev/null; sleep 1; %s /tmp/ha.txt" % AWK, 20) or ""
        m = re.search(r"RES=(\d+),(\d+),(\d+),(-?\d+)", t)
        res[pc] = None if not m else (int(m[1]), int(m[2]), int(m[3]) * INTERVALO, max(0, int(m[4])) * INTERVALO)
    en_paralelo([(leer, pc, dst) for pc, dst, _ in sondas])
    return [res[pc] for pc, _, _ in sondas]


def texto(r):
    if r is None:
        return "sin datos"
    env, rec, corte, final = r
    if final > 2:
        return "NO SE RECUPERA (sin respuesta los ultimos %.0f s)" % final
    return "corte %.1f s (%d de %d perdidos)" % (corte, env - rec, env)


def main():
    ap = argparse.ArgumentParser(description="Pruebas de fallo")
    ap.add_argument("equipos", nargs="*", default=list(SONDAS))
    ap.add_argument("--ventana", type=int, default=25)
    ap.add_argument("--vuelta", type=int, default=80)
    ap.add_argument("--nota", default="")
    a = ap.parse_args()
    g = GNS3()
    nodos = {n["name"]: n for n in g.req("GET", "/projects/%s/nodes" % g.pid)}
    aux = {k: n["properties"].get("aux") for k, n in nodos.items() if n["node_type"] == "docker"}
    lineas = ["# Pruebas de fallo (%s) %s" % (datetime.datetime.now().strftime("%d/%m/%Y %H:%M"), a.nota), "",
              "| Equipo apagado | Comprobacion | Al apagarlo | Al volver |", "|---|---|---|---|"]
    for eq in a.equipos:
        url = "/projects/%s/nodes/%s/" % (g.pid, nodos[eq]["node_id"])
        s = SONDAS[eq]
        try:
            caida = medir(aux, s, a.ventana, lambda: g.req("POST", url + "stop", {}))
        finally:
            vuelta = medir(aux, s, a.vuelta, lambda: g.req("POST", url + "start", {}))
        for (pc, dst, que), c, v in zip(s, caida, vuelta):
            lineas.append("| %s | %s (`%s` a `%s`) | %s | %s |" % (eq, que, pc, dst, texto(c), texto(v)))
            print("%-11s %-45s apagado: %-42s vuelta: %s" % (eq, que, texto(c), texto(v)), flush=True)
    f = os.path.join(HERE, "logs", "test_fallos_%s.md" % datetime.datetime.now().strftime("%Y%m%d_%H%M%S"))
    open(f, "w", encoding="utf-8").write("\n".join(lineas) + "\n")
    print("Informe:", f)


if __name__ == "__main__":
    sys.exit(main())
