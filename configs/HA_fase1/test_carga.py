#!/usr/bin/env python3
"""test_carga.py - satura la red desde varios equipos y cuenta cuantas veces BFD da por caido un vecino que esta vivo.

La licencia gratuita del CHR limita cada interfaz a 1 Mbps, asi que basta una descarga para llenar un enlace. Mientras dura la
carga (paquetes de 1300 bytes, unos 2 Mbps ofrecidos por equipo) se mide el retardo que nota otro usuario.

    python test_carga.py [segundos]        (contrasena de admin en RAC_PASS)
"""
import json
import os
import re
import sys
import threading
import time

import push_config as pc
from test_politicas import GNS3, HOST, shell

CARGA = [("HQ-PC-INV", "10.2.10.1"), ("HQ-PC-CUR", "10.2.40.1"), ("B1-PC-INV", "10.1.70.10"), ("B2-PC-INV", "10.1.70.11")]
TESTIGO = ("HQ-PC-VEN", "10.2.30.1")
ROUTERS = "HQ-BORDER1 HQ-BORDER2 HQ-FW1 HQ-FW2 HQ-CORE1 HQ-CORE2 HQ-DIST1 HQ-DIST2 B1-R1 B1-R2 B2-R1 B2-R2".split()


def caidas(puerto):
    c = pc.Con(HOST, puerto)
    c.send("q"); time.sleep(0.3); c.send("\x03"); time.sleep(0.3); c.reset()
    pc.login(c, "admin", os.environ.get("RAC_PASS", ""), timeout=40)
    c.reset(); c.send(':put ("N=".[:len [/log find where message~"bfd down"]]."=")\r')
    _, t = c.read_until([("fin", re.compile(r"N=\d+="))], 15)
    c.close()
    return int(re.search(r"N=(\d+)=", t)[1])


def todos(puertos):
    r = {}
    def uno(n):
        try: r[n] = caidas(puertos[n])
        except Exception: r[n] = None
    h = [threading.Thread(target=uno, args=(n,)) for n in ROUTERS]
    [x.start() for x in h]; [x.join() for x in h]
    return r


def main():
    seg = int(sys.argv[1]) if len(sys.argv) > 1 else 25
    aux = {n["name"]: n["properties"]["aux"] for n in json.load(open(GNS3, encoding="utf-8"))["topology"]["nodes"] if n["node_type"] == "docker"}
    puertos = pc.consolas()
    a = todos(puertos)
    for pcs, dst in CARGA:
        shell(aux[pcs], "(ping -q -s 1300 -i 0.005 -w %d %s >/dev/null 2>&1 &)" % (seg, dst), 8)
    t = shell(aux[TESTIGO[0]], "ping -q -i 0.2 -w %d %s | tail -2" % (seg, TESTIGO[1]), seg + 10) or ""
    time.sleep(3)
    b = todos(puertos)
    d = {n: (b[n] - a[n]) if None not in (a[n], b[n]) else "?" for n in ROUTERS}
    print("Usuario testigo (%s a %s): %s" % (*TESTIGO, " | ".join(x.strip() for x in t.splitlines() if "packets" in x or "min/avg" in x)))
    print("Falsas caidas de vecinos durante %d s de carga: %d" % (seg, sum(x for x in d.values() if x != "?")))
    print("  " + ", ".join("%s %s" % x for x in d.items() if x[1]))


if __name__ == "__main__":
    main()
