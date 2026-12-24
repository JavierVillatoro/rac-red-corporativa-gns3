#!/usr/bin/env python3
"""test_politicas.py - comprueba desde los equipos finales la politica de seguridad y los servicios (fases 4 a 6).

Lee tests_politicas.json: [equipo, prueba, "si"/"no" (debe funcionar o no), descripcion]. Tipos de prueba:
    ping <ip>          3 paquetes; "si" = responde alguno
    ssh <ip>           abre una conexion al puerto 22
    web <url>          descarga la pagina (certificado autofirmado admitido)
Entra en la consola auxiliar de cada contenedor. Los equipos se prueban a la vez y las pruebas de cada uno, en orden.
Escribe el informe en logs/test_politicas_<fecha>.md.

    python test_politicas.py
"""
import datetime
import json
import os
import re
import socket
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
HOST = os.environ.get("GNS3_HOST", "192.168.196.128")
GNS3 = os.path.join(HERE, "..", "..", "RAC_Red_HA", "RAC_Red_HA.gns3")


def shell(puerto, orden, espera=25):
    """Ejecuta una orden en la consola auxiliar y devuelve su salida (None si no termina a tiempo)."""
    marca = "FIN%d" % (time.time() * 1000 % 1000000)
    s = socket.create_connection((HOST, puerto), timeout=8)
    s.settimeout(0.5)
    s.sendall(("\n%s; echo %s\"\"%s\n" % (orden, marca[:3], marca[3:])).encode())
    buf, fin = b"", time.time() + espera
    while time.time() < fin and marca.encode() not in buf:
        try:
            buf += s.recv(65536)
        except socket.timeout:
            pass
    s.close()
    t = buf.decode("utf-8", "replace")
    return t if marca in t else None


def probar(puerto, prueba):
    tipo, _, arg = prueba.partition(" ")
    if tipo == "ping":
        t = shell(puerto, "ping -c 3 -W 2 " + arg)
        m = re.search(r"(\d+) packets received|, (\d+) received", t or "")
        return None if not m else int(m.group(1) or m.group(2)) > 0
    if tipo == "ssh":
        orden = "nc -w 4 %s 22 </dev/null >/dev/null 2>&1" % arg
    else:
        orden = "wget -q -T 6 --no-check-certificate -O - %s 2>/dev/null | grep -qi '<html'" % arg
    t = shell(puerto, "%s && echo RES\"\"OK || echo RES\"\"NO" % orden)
    return None if t is None else "RESOK" in t


def main():
    pruebas = json.load(open(os.path.join(HERE, "tests_politicas.json"), encoding="utf-8"))
    nodos = json.load(open(GNS3, encoding="utf-8"))["topology"]["nodes"]
    aux = {n["name"]: n["properties"]["aux"] for n in nodos if n["node_type"] == "docker"}
    res = [None] * len(pruebas)

    def equipo(nombre):
        for i, p in enumerate(pruebas):
            if p[0] == nombre:
                try:
                    res[i] = probar(aux[nombre], p[1])
                except OSError:
                    res[i] = None

    hilos = [threading.Thread(target=equipo, args=(n,)) for n in dict.fromkeys(p[0] for p in pruebas)]
    [h.start() for h in hilos]
    [h.join() for h in hilos]

    ok, filas = 0, []
    for p, r in zip(pruebas, res):
        bien = r is not None and r == (p[2] == "si")
        ok += bien
        real = "sin respuesta de la consola" if r is None else ("funciona" if r else "bloqueado")
        filas.append("| %s | `%s` | %s | %s | %s |" % (p[3], p[1], "funciona" if p[2] == "si" else "bloqueado", real, "OK" if bien else "**FALLO**"))
        print("%-5s %-52s %s" % ("OK" if bien else "FALLO", p[3], real))
    print("\n%d de %d correctas" % (ok, len(pruebas)))
    os.makedirs(os.path.join(HERE, "logs"), exist_ok=True)
    f = os.path.join(HERE, "logs", "test_politicas_%s.md" % datetime.datetime.now().strftime("%Y%m%d_%H%M%S"))
    with open(f, "w", encoding="utf-8") as h:
        h.write("# Pruebas de politica (%s)\n\n%d de %d correctas\n\n| Prueba | Orden | Esperado | Resultado | |\n|---|---|---|---|---|\n%s\n"
                % (datetime.datetime.now().strftime("%d/%m/%Y %H:%M"), ok, len(pruebas), "\n".join(filas)))
    print("Informe:", f)
    return 0 if ok == len(pruebas) else 1


if __name__ == "__main__":
    sys.exit(main())
