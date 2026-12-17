#!/usr/bin/env python3
"""wg_pares.py - Fase 5: empareja los extremos de los tuneles WireGuard (despues de push_config.py 12).

Cada router genera su par de claves al crear la interfaz WireGuard. Este script lee la clave PUBLICA de cada
extremo y la configura como par en el otro. Las claves privadas no salen nunca del router (ni del contenedor del
teletrabajador) y no se guardan en el repositorio. Se puede repetir: borra los pares anteriores y los vuelve a crear.

    python wg_pares.py             # tuneles HQ-B1, HQ-B2 y teletrabajador
    python wg_pares.py --sin-tele  # solo los tuneles entre sedes

Contrasena de admin: por teclado o variable RAC_PASS (no se guarda). IP del GNS3 VM: --host o GNS3_HOST.
"""
import argparse
import getpass
import json
import os
import re
import socket
import time

import push_config as pc

# (router HQ, interfaz, router sucursal, ip publica de la sucursal, ip publica de HQ, puerto en HQ, direcciones permitidas)
TUNELES = [
    ("HQ-BORDER1", "wg-b1", "B1-R1", "203.0.113.10", "203.0.113.2", 13231, "0.0.0.0/0,::/0"),
    ("HQ-BORDER2", "wg-b1", "B1-R2", "203.0.113.18", "203.0.113.6", 13231, "0.0.0.0/0,::/0"),
    ("HQ-BORDER1", "wg-b2", "B2-R1", "203.0.113.14", "203.0.113.2", 13232, "0.0.0.0/0"),
    ("HQ-BORDER2", "wg-b2", "B2-R2", "203.0.113.22", "203.0.113.6", 13232, "0.0.0.0/0"),
]
TELE_CONF = ("[Interface]\\nPrivateKey = %s\\nAddress = 10.255.100.2/24, fdce:f6ae:a8d8:ff64::2/64\\n\\n"
             "[Peer]\\n# HQ-BORDER2 (por ISP2)\\nPublicKey = {pub}\\nEndpoint = 203.0.113.6:13240\\n"
             "AllowedIPs = 10.1.0.0/16, fdce:f6ae:a8d8:1000::/52\\nPersistentKeepalive = 25\\n")


class Router:
    def __init__(self, host, port, pw):
        self.c = pc.Con(host, port)
        self.c.send("\x03")                 # cancela cualquier pregunta que se haya quedado a medias en la consola
        pc.login(self.c, "admin", pw)

    def cmd(self, line):
        self.c.reset()
        self.c.send(line + "\r")
        name, text = self.c.read_until([("prompt", pc.PROMPT)], 25)
        if name is None or pc.ERR.search(text):
            raise RuntimeError("fallo en '%s': %s" % (line, text.strip()[-200:]))
        body = text.split("\n", 1)[1] if "\n" in text else ""
        return re.sub(r"\[[^\]]*@[^\]]*\] > ?$", "", body.rstrip()).strip()

    def pub(self, iface):
        out = self.cmd(':put [/interface wireguard get [find name=%s] public-key]' % iface)
        k = re.findall(r"(?m)^\s*([A-Za-z0-9+/]{43}=)\s*$", out)
        if not k:
            raise RuntimeError("no encuentro la clave publica de %s: %r" % (iface, out[-200:]))
        return k[-1]


def shell(host, port, command, timeout=30):
    """Ejecuta un comando en la consola (sin login) de un contenedor Docker de GNS3 y devuelve la salida."""
    s = socket.create_connection((host, port), timeout=8)
    s.settimeout(0.5)
    mark = "FIN%d" % int(time.time() * 1000 % 100000)
    s.sendall(("\n%s; echo __%s\"\"%s__\n" % (command, mark[:2], mark[2:])).encode())
    buf, end = b"", time.time() + timeout
    while time.time() < end and ("__%s__" % mark).encode() not in buf:
        try:
            buf += s.recv(65536)
        except socket.timeout:
            pass
    s.close()
    t = pc.clean(buf)
    j = t.find("__%s__" % mark)
    i = t.rfind('""%s__' % mark[2:], 0, j)
    return t[t.find("\n", i) + 1:j].strip()


def main():
    ap = argparse.ArgumentParser(description="Empareja los tuneles WireGuard")
    ap.add_argument("--host", default=os.environ.get("GNS3_HOST", "192.168.196.128"))
    ap.add_argument("--sin-tele", action="store_true", help="no configurar el teletrabajador")
    a = ap.parse_args()
    pw = os.environ.get("RAC_PASS") or getpass.getpass("Contrasena de admin de los routers (no se guarda): ")
    ports = pc.consolas()
    rt = {}

    def r(n):
        if n not in rt:
            rt[n] = Router(a.host, ports[n], pw)
        return rt[n]

    for hq, iface, suc, ip_suc, ip_hq, port_hq, allowed in TUNELES:
        k_hq, k_suc = r(hq).pub(iface), r(suc).pub("wg-hq")
        r(hq).cmd('/interface wireguard peers remove [find interface=%s]' % iface)
        # lineas cortas: la consola del router mide 200 columnas
        r(hq).cmd('/interface wireguard peers add interface=%s public-key="%s" allowed-address=%s' % (iface, k_suc, allowed))
        r(hq).cmd('/interface wireguard peers set [find interface=%s] endpoint-address=%s endpoint-port=13231 comment="%s"' % (iface, ip_suc, suc))
        r(suc).cmd('/interface wireguard peers remove [find interface=wg-hq]')
        r(suc).cmd('/interface wireguard peers add interface=wg-hq public-key="%s" allowed-address=%s' % (k_hq, allowed))
        r(suc).cmd('/interface wireguard peers set [find interface=wg-hq] endpoint-address=%s endpoint-port=%d' % (ip_hq, port_hq))
        r(suc).cmd('/interface wireguard peers set [find interface=wg-hq] persistent-keepalive=25s comment="%s"' % hq)
        print("%-10s %-6s <-> %-6s  par configurado" % (hq, iface, suc))

    if not a.sin_tele:
        proy = json.load(open(pc.PROYECTO, encoding="utf-8"))
        tele = [n for n in proy["topology"]["nodes"] if n["name"] == "TELETRAB"][0]
        aux = tele["properties"].get("aux") or tele["console"]
        # La clave privada se genera DENTRO del contenedor y no sale de el.
        k_tele = shell(a.host, aux, "[ -s /etc/wireguard/privatekey ] || (umask 077; wg genkey > /etc/wireguard/privatekey); "
                                    "wg pubkey < /etc/wireguard/privatekey")
        k_tele = (re.findall(r"(?m)^\s*([A-Za-z0-9+/]{43}=)\s*$", k_tele) or [k_tele])[-1]
        if not re.fullmatch(r"[A-Za-z0-9+/]{43}=", k_tele):
            raise SystemExit("no he podido leer la clave publica de TELETRAB: %r" % k_tele)
        k_b2 = r("HQ-BORDER2").pub("wg-tele")
        r("HQ-BORDER2").cmd('/interface wireguard peers remove [find interface=wg-tele]')
        r("HQ-BORDER2").cmd('/interface wireguard peers add interface=wg-tele public-key="%s" '
                            'allowed-address=10.255.100.2/32,fdce:f6ae:a8d8:ff64::2/128' % k_tele)
        r("HQ-BORDER2").cmd('/interface wireguard peers set [find interface=wg-tele] comment="TELETRAB"')
        conf = TELE_CONF.replace("{pub}", k_b2)
        out = shell(a.host, aux, "umask 077; printf '%s' \"$(cat /etc/wireguard/privatekey)\" > /etc/wireguard/wg0.conf; "
                                 "bash /usr/bin/wg-quick down wg0 >/dev/null 2>&1; bash /usr/bin/wg-quick up wg0 >/dev/null 2>&1; wg show wg0 | head -3" % conf)
        print("TELETRAB   wg0    <-> HQ-BORDER2 wg-tele  par configurado\n" + out)
    for x in rt.values():
        x.c.close()


if __name__ == "__main__":
    main()
