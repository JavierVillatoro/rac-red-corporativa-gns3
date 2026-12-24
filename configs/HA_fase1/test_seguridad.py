#!/usr/bin/env python3
"""test_seguridad.py - provoca eventos de seguridad inofensivos dentro de la maqueta y comprueba que el SIEM los recoge.

Desde Internet (TELETRAB): peticiones web con patrones de ataque y conexiones a puertos cerrados. Desde dentro: un invitado
y un comercial intentan entrar donde no deben. Despues pregunta a Loki, a traves de Grafana, que eventos han llegado.

    python test_seguridad.py
"""
import base64
import json
import os
import sys
import time
import urllib.parse
import urllib.request

from subir_servicios import GNS3, secretos
from test_politicas import HOST, shell

ACCIONES = [
    ("TELETRAB", "inyeccion SQL en la web", "wget -q -T 3 -O /dev/null 'http://203.0.113.34/?id=1+union+select+clave'"),
    ("TELETRAB", "lectura de ficheros del sistema", "wget -q -T 3 -O /dev/null 'http://203.0.113.34/?f=/etc/passwd'"),
    ("TELETRAB", "herramienta de escaneo (nikto)", "wget -q -T 3 -U nikto -O /dev/null http://203.0.113.34/"),
    ("TELETRAB", "barrido de puertos al borde", "for p in 21 22 23 25 110 143 445 3306 3389 8080; do nc -w 1 203.0.113.2 $p </dev/null; done"),
    ("HQ-PC-GUEST", "invitado -> almacenamiento", "ping -c 3 -W 1 10.1.70.10"),
    ("HQ-PC-COM", "comercial -> computo", "ping -c 3 -W 1 10.1.80.10"),
    ("HQ-SRV-WEB", "servidor web -> red interna", "ping -c 3 -W 1 10.1.70.10"),
]


def main():
    g = GNS3()
    nodos = {n["name"]: n for n in g.req("GET", "/projects/%s/nodes" % g.pid)}
    t0 = time.time()
    for eq, que, orden in ACCIONES:
        shell(nodos[eq]["properties"]["aux"], orden + " >/dev/null 2>&1", 30)
        print("provocado: %-34s desde %s" % (que, eq))
    time.sleep(6)
    q = 'sum by (evento, equipo) (count_over_time({job="syslog", evento!="OTROS"}[%ds]))' % (time.time() - t0 + 5)
    url = "http://%s:%s/api/datasources/proxy/uid/loki-rac/loki/api/v1/query?%s" % (HOST, nodos["HQ-GRAFANA"]["console"], urllib.parse.urlencode({"query": q}))
    cred = base64.b64encode(("admin:" + secretos()["GRAFANA_ADMIN_PASS"]).encode()).decode()
    r = json.loads(urllib.request.urlopen(urllib.request.Request(url, headers={"Authorization": "Basic " + cred}), timeout=20).read())
    visto = sorted((x["metric"].get("evento", "?"), x["metric"].get("equipo", "?"), int(float(x["value"][1]))) for x in r["data"]["result"])
    print("\nEventos en el SIEM:")
    for ev, eq, n in visto:
        print("  %-14s %-12s %d" % (ev, eq, n))
    falta = {"IDS", "BORDE-IN", "VLAN-GUEST", "VLAN-CPU", "FW-DMZ"} - {v[0] for v in visto}
    print("\nRESULTADO:", "todos los tipos esperados han llegado" if not falta else "FALTAN %s" % ", ".join(sorted(falta)))
    return 1 if falta else 0


if __name__ == "__main__":
    sys.exit(main())
