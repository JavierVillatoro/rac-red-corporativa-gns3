#!/usr/bin/env python3
"""subir_red_contenedores.py - sube por la API de GNS3 la red de los contenedores que no configura subir_servicios.py.

Es lo mismo que parar el nodo, pegar su fichero en "Edit config" y arrancarlo: PCs de B1, los tres puntos de acceso,
HQ-NAVEGADOR, TELETRAB y HQ-SRV-WEB (tambien su pagina y su certificado). Se puede repetir.

    python subir_red_contenedores.py --dry-run     # solo muestra que haria
    python subir_red_contenedores.py               # todos
    python subir_red_contenedores.py B1-PC-INV     # uno

La clave privada de la web no esta en el repositorio: la primera vez se genera aqui un par propio en logs/ (que git
ignora), con los mismos nombres y direcciones que web.crt.
"""
import os
import shutil
import subprocess
import sys

from subir_servicios import GNS3, HERE

RED = "etc/network/interfaces"
B1_PCS = ["B1-PC-INV", "B1-PC-COM", "B1-PC-VEN", "B1-PC-CUR", "B1-PC-SOP", "B1-PC-GUEST"]
CRT, KEY = "logs/web_local.crt", "logs/web_local.key"

# nodo -> {ruta en el contenedor: fichero de esta carpeta}
NODOS = {n: {RED: "B1-PCs/b1_06_interfaces"} for n in B1_PCS}
for sede in ("HQ", "B1", "B2"):
    NODOS[sede + "-AP-WIFI"] = {RED: sede + "-AP/15_interfaces", "data/dhcp.sh": "HQ-AP/dhcp.sh"}
NODOS["HQ-NAVEGADOR"] = {RED: "HQ-PCs/16_navegador_interfaces"}
NODOS["TELETRAB"] = {RED: "TELETRAB/09_interfaces"}
NODOS["HQ-SRV-WEB"] = {RED: "HQ-SRV-WEB/09_interfaces",
                       "etc/nginx/empresa/nginx.conf": "HQ-SRV-WEB/nginx.conf",
                       "etc/nginx/empresa/html/index.html": "HQ-SRV-WEB/index.html",
                       "etc/nginx/certs/web.crt": CRT, "etc/nginx/certs/web.key": KEY}


def certificado():
    crt, key = os.path.join(HERE, CRT), os.path.join(HERE, KEY)
    if os.path.exists(crt) and os.path.exists(key):
        return
    exe = shutil.which("openssl") or next((p for p in (r"C:\Program Files\Git\mingw64\bin\openssl.exe",
                                                       r"C:\Program Files\Git\usr\bin\openssl.exe") if os.path.exists(p)), None)
    if not exe:
        raise SystemExit("No encuentro openssl (viene con Git para Windows)")
    os.makedirs(os.path.dirname(crt), exist_ok=True)
    subprocess.run([exe, "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-days", "825", "-keyout", key, "-out", crt,
                    "-subj", "/O=Empresa RAC/CN=www.empresa-rac.example", "-addext",
                    "subjectAltName=DNS:www.empresa-rac.example,IP:203.0.113.34,IP:10.1.90.10,IP:2001:db8:1:90::10"],
                   check=True, capture_output=True)
    print("Certificado de la web generado en", CRT)


def contenido(nodo, fichero):
    t = open(os.path.join(HERE, fichero), encoding="utf-8").read()      # modo texto: quita los CRLF de Windows
    if nodo in B1_PCS:                                                  # misma plantilla para los seis
        t = t.replace("\thostname B1-PC-INV", "\thostname " + nodo)
    return t


def main():
    args = [a for a in sys.argv[1:] if a != "--dry-run"]
    seco = "--dry-run" in sys.argv
    malos = [a for a in args if a not in NODOS]
    if malos:
        raise SystemExit("No los configura este script: %s" % ", ".join(malos))
    elegidos = args or list(NODOS)
    if "HQ-SRV-WEB" in elegidos and not seco:
        certificado()
    g = GNS3()
    for nombre in elegidos:
        nodo = g.node(nombre)
        if seco:
            print("%-13s (%s) <- %s" % (nombre, nodo["status"], ", ".join(NODOS[nombre].values())))
            continue
        base = "/projects/%s/nodes/%s" % (g.pid, nodo["node_id"])
        textos = {dst: contenido(nombre, src) for dst, src in NODOS[nombre].items()}
        g.req("POST", base + "/stop", {})
        for dst, t in textos.items():
            g.req("POST", "%s/files/%s" % (base, dst), raw=t)
        g.req("POST", base + "/start", {})
        print("%-13s configurado (%d ficheros)" % (nombre, len(textos)))


if __name__ == "__main__":
    main()
