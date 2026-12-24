#!/usr/bin/env python3
"""fijar_mac.py - Fija la MAC de cada contenedor en su propio /etc/network/interfaces.

GNS3 asigna una MAC distinta a cada nodo, pero en un arranque (24-12) no la aplico a HQ-PC-SOP ni a HQ-AP-WIFI: los dos
tenian la misma, el DHCP les dio la misma IP y el conmutador repartia las respuestas entre ambos (25-60 % de perdidas).
Con esta linea la MAC del proyecto se pone siempre antes de levantar la red. No toca los conmutadores Open vSwitch.

    python fijar_mac.py              # proyecto RAC_Red_HA (abierto); se aplica al arrancar cada nodo
    python fijar_mac.py OTRO_NOMBRE  # una copia importada con otro nombre
"""
import re
import sys
import urllib.request

import subir_servicios as ss


class Proyecto(ss.GNS3):
    def __init__(self, nombre):
        try:
            super().__init__()
        except SystemExit:
            pass                        # RAC_Red_HA no esta abierto: vale si se pide otro proyecto
        p = [x["project_id"] for x in self.req("GET", "/projects") if x["name"] == nombre and x["status"] == "opened"]
        if not p:
            raise SystemExit("Abre el proyecto %s en GNS3 antes de ejecutar este script" % nombre)
        self.pid = p[0]


def main():
    g = Proyecto(sys.argv[1] if len(sys.argv) > 1 else "RAC_Red_HA")
    bien = 0
    for n in g.req("GET", "/projects/%s/nodes" % g.pid):
        if n["node_type"] != "docker" or "openvswitch" in n["properties"].get("image", ""):
            continue
        ruta = "/projects/%s/nodes/%s/files/etc/network/interfaces" % (g.pid, n["node_id"])
        r = urllib.request.Request(g.base + ruta)
        if g.auth:
            r.add_header("Authorization", "Basic " + g.auth)
        t = urllib.request.urlopen(r, timeout=30).read().decode()
        linea = "\tpre-up ip link set dev eth0 address %s" % n["properties"]["mac_address"]
        t2 = re.sub(r"(?m)^\s*pre-up ip link set dev eth0 address .*\n", "", t)
        t2, k = re.subn(r"(?m)^(iface eth0 inet (?:static|dhcp|manual)[^\n]*)$", lambda m: m[1] + "\n" + linea, t2, count=1)
        if not k:
            print("REVISAR %s: no tiene 'iface eth0 inet'" % n["name"])
            continue
        if t2 != t:
            g.req("POST", ruta, raw=t2)
        bien += 1
    print("%d contenedores con la MAC fijada" % bien)


if __name__ == "__main__":
    main()
