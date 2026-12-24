#!/usr/bin/env python3
"""exportar.py - genera el .gns3project para entregar, con las imagenes de MikroTik dentro.

Hace lo mismo que File > Export portable project y ademas quita el perfil de Firefox de HQ-NAVEGADOR: sus nombres de
fichero son tan largos que en Windows superan los 260 caracteres y GNS3 no puede importar el proyecto. Tampoco lleva el
historico de Loki, por lo mismo: el SIEM empieza vacio.

Antes: todos los nodos parados y el proyecto abierto.     python exportar.py C:/ruta/RAC_Red_HA.gns3project
"""
import os
import re
import sys
import urllib.request
import zipfile

from subir_servicios import GNS3

FUERA = re.compile(r"/root/(\.config/mozilla|\.mozilla|\.cache|\.local)/|/docker/[^/]+/loki/")
MAXIMO = 150        # deja unos 110 caracteres para la carpeta donde se importe


def main():
    destino = sys.argv[1]
    g = GNS3()
    vivos = [n["name"] for n in g.req("GET", "/projects/%s/nodes" % g.pid) if n["status"] == "started" and n["node_type"] != "nat"]
    if vivos:
        raise SystemExit("Para antes todos los nodos (Control > Stop all nodes): %s" % ", ".join(vivos[:5]))
    url = "%s/projects/%s/export?include_images=yes&include_snapshots=no&reset_mac_addresses=no&compression=zip" % (g.base, g.pid)
    req = urllib.request.Request(url, headers={"Authorization": "Basic " + g.auth} if g.auth else {})
    tmp = destino + ".tmp"
    with urllib.request.urlopen(req, timeout=1200) as r, open(tmp, "wb") as f:
        while True:
            b = r.read(1 << 20)
            if not b:
                break
            f.write(b)
    quitados, largos = 0, []
    with zipfile.ZipFile(tmp) as a, zipfile.ZipFile(destino, "w", zipfile.ZIP_DEFLATED, allowZip64=True) as b:
        for i in a.infolist():
            if FUERA.search("/" + i.filename):
                quitados += 1
                continue
            if len(i.filename) > MAXIMO:
                largos.append(i.filename)
            with a.open(i) as o, b.open(i.filename, "w", force_zip64=True) as d:
                while True:
                    c = o.read(1 << 20)
                    if not c:
                        break
                    d.write(c)
    os.remove(tmp)
    print("%s: %.0f MB, %d ficheros de navegador e historico fuera" % (destino, os.path.getsize(destino) / 1e6, quitados))
    print("Rutas demasiado largas: %s" % (largos or "ninguna"))


if __name__ == "__main__":
    main()
