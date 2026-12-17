#!/usr/bin/env python3
"""subir_servicios.py - Fase 6: configura los contenedores de gestion de HQ por la API de GNS3.

Sube a cada nodo sus ficheros (cambiando ${VARIABLE} por los valores de .env), fija su Start command, variables de
entorno, volumenes persistentes y tipo de consola, y lo reinicia. Es lo mismo que hacer a mano Configure / Edit config
en la interfaz de GNS3, pero repetible.

    python subir_servicios.py            # todos
    python subir_servicios.py HQ-MON     # uno

Necesita el proyecto RAC_Red_HA abierto en GNS3. Lee el usuario y la clave del servidor GNS3 local de
%APPDATA%/GNS3/2.2/gns3_server.ini en el momento (no los guarda).
"""
import base64
import configparser
import json
import os
import re
import sys
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))


def secretos():
    v = {}
    f = os.path.join(HERE, ".env")
    if os.path.exists(f):
        for ln in open(f, encoding="utf-8"):
            if "=" in ln and not ln.lstrip().startswith("#"):
                k, val = ln.strip().split("=", 1)
                v[k.strip()] = val.strip()
    v.update({k: os.environ[k] for k in v if k in os.environ})
    return v


def render(path):
    t = open(os.path.join(HERE, path), encoding="utf-8").read()
    sec = secretos()
    for k in re.findall(r"\$\{(\w+)\}", t):
        if k not in sec:
            raise SystemExit("Falta la variable %s en .env" % k)
        t = t.replace("${%s}" % k, sec[k])
    return t


class GNS3:
    def __init__(self):
        cp = configparser.ConfigParser()
        cp.read(os.path.join(os.environ.get("APPDATA", ""), "GNS3", "2.2", "gns3_server.ini"))
        s = cp["Server"] if "Server" in cp else {}
        host = s.get("host", "localhost")
        self.base = "http://%s:%s/v2" % ("localhost" if host in ("0.0.0.0", "") else host, s.get("port", "3080"))
        self.auth = None
        if s.get("auth", "false").lower() == "true":
            self.auth = base64.b64encode(("%s:%s" % (s.get("user", ""), s.get("password", ""))).encode()).decode()
        self.pid = [p["project_id"] for p in self.req("GET", "/projects") if p["name"] == "RAC_Red_HA" and p["status"] == "opened"]
        if not self.pid:
            raise SystemExit("Abre el proyecto RAC_Red_HA en GNS3 antes de ejecutar este script")
        self.pid = self.pid[0]

    def req(self, method, path, data=None, raw=None, timeout=180):
        r = urllib.request.Request(self.base + path, method=method)
        if self.auth:
            r.add_header("Authorization", "Basic " + self.auth)
        body = raw.encode() if raw is not None else (json.dumps(data).encode() if data is not None else None)
        if data is not None:
            r.add_header("Content-Type", "application/json")
        with urllib.request.urlopen(r, body, timeout=timeout) as resp:
            t = resp.read()
            return json.loads(t) if t and resp.headers.get_content_type() == "application/json" else None

    def node(self, name):
        return [n for n in self.req("GET", "/projects/%s/nodes" % self.pid) if n["name"] == name][0]


# GNS3_USER=root (en environment): el arranque de GNS3 acaba con "su $GNS3_USER" y los usuarios de las imagenes de
# Prometheus y Grafana (nobody, grafana) no tienen shell, asi que el servicio no llegaba a arrancar.
# HQ-MON necesita ademas /var/run como volumen: su imagen no lo trae y GNS3 no podia configurar la red (ifup).
# nodo -> (propiedades, ficheros {ruta en el contenedor: plantilla del repositorio}, tipo de consola, puerto http)
SERVICIOS = {
    "HQ-SNMP": ({"extra_volumes": ["/data"], "start_command": "HQ-SNMP/start_command.txt"},
                {"data/auth.yml": "HQ-SNMP/auth.yml"}, "telnet", None),
    "HQ-MON": ({"extra_volumes": ["/data", "/var/run"], "start_command": "HQ-MON/start_command.txt", "environment": "HQ-MON/environment.txt"},
               {"data/prometheus.yml": "HQ-MON/prometheus.yml", "data/alertas.yml": "HQ-MON/alertas.yml"}, "http", 9090),
    "HQ-GRAFANA": ({"extra_volumes": ["/data"], "environment": "HQ-GRAFANA/environment.txt"},
                   {"data/provisioning/datasources/prometheus.yml": "HQ-GRAFANA/provisioning/datasources/prometheus.yml",
                    "data/provisioning/dashboards/rac.yml": "HQ-GRAFANA/provisioning/dashboards/rac.yml",
                    "data/dashboards/red_rac.json": "HQ-GRAFANA/dashboards/red_rac.json"}, "http", 3000),
    "HQ-RADIUS": ({"extra_volumes": ["/data"], "start_command": "HQ-RADIUS/start_command.txt"},
                  {"data/clients.conf": "HQ-RADIUS/clients.conf", "data/authorize": "HQ-RADIUS/authorize"}, "telnet", None),
    "HQ-SYSLOG": ({"extra_volumes": ["/var/log"]}, {}, "telnet", None),
}


def main():
    g = GNS3()
    for name in (sys.argv[1:] or list(SERVICIOS)):
        props, files, ctype, hport = SERVICIOS[name]
        n = g.node(name)
        nid = n["node_id"]
        g.req("POST", "/projects/%s/nodes/%s/stop" % (g.pid, nid), {})
        p = {}
        for k, v in props.items():
            p[k] = render(v).strip() if isinstance(v, str) else v
        if hport:
            p["console_http_port"] = hport
            p["console_http_path"] = "/"
        body = {"properties": p, "console_type": ctype}
        g.req("PUT", "/projects/%s/nodes/%s" % (g.pid, nid), body)
        files = dict(files)
        files["etc/network/interfaces"] = "%s/09_interfaces" % name
        for dst, src in files.items():
            g.req("POST", "/projects/%s/nodes/%s/files/%s" % (g.pid, nid, dst), raw=render(src))
        g.req("POST", "/projects/%s/nodes/%s/start" % (g.pid, nid), {})
        n = g.node(name)
        extra = "  ->  abre http://<IP del GNS3 VM>:%s" % n["console"] if ctype == "http" else ""
        print("%-11s configurado (%d ficheros, consola %s)%s" % (name, len(files), ctype, extra))


if __name__ == "__main__":
    main()
