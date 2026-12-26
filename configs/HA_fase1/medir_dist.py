#!/usr/bin/env python3
"""medir_dist.py - mide el enlace HQ-DIST1 <-> HQ-DIST2 (VLAN 255) para investigar el retraso intermitente tras arrancar.

    python medir_dist.py                  # una medicion de la red tal como esta (unos segundos)
    python medir_dist.py --arranques 5    # para y arranca TODA la red 5 veces y mide en cada una

En cada medicion: ping en los dos sentidos (IPv4 e IPv6), vecinos OSPF en Full y sesiones BFD activas (6 y 6), avisos de
vigila-bridge, cola de ether3 (el enlace), y CPU y memoria de los routers y del GNS3 VM.
Con --arranques, si el fallo aparece y sigue ahi pasado el margen, guarda un diagnostico y SE DETIENE sin tocar nada, para
poder estudiarlo. Los resultados se acumulan en logs/medir_dist.csv.

Contrasena de admin: por teclado o variable RAC_PASS (no se guarda). IP del GNS3 VM: --host o GNS3_HOST.
"""
import argparse
import csv
import datetime
import getpass
import os
import re
import threading
import time

import push_config as pc
from subir_servicios import GNS3, HERE

OTRO = {"HQ-DIST1": ("10.1.255.62", "fdce:f6ae:a8d8:10ff::1f"), "HQ-DIST2": ("10.1.255.61", "fdce:f6ae:a8d8:10ff::1e")}
VECINOS = BFD = 6
LENTO_MS = 100          # lo normal son 1-3 ms; el fallo visto el 24/12 eran 500-1000 ms
MINIMO, MARGEN = 120, 300   # segundos tras arrancar: antes de dar un arranque por bueno / de dar el fallo por confirmado
DIAG = ["/interface bridge print detail without-paging", "/interface bridge port print detail without-paging",
        ":foreach p in=[/interface bridge port find] do={:put [/interface bridge port get $p]}", "/queue tree print stats without-paging",
        "/interface print stats without-paging", "/routing ospf neighbor print without-paging", "/log print without-paging"]
CSV = os.path.join(HERE, "logs", "medir_dist.csv")


def ms(t):
    """'1ms424us' -> 1.424"""
    f = {"s": 1000, "ms": 1, "us": 0.001}
    return round(sum(int(n) * f[u] for n, u in re.findall(r"(\d+)(ms|us|s)", t)), 2)


def orden(con, linea, espera=12):
    """Ejecuta una orden y espera a una marca propia: el prompt solo no basta, porque el router repite la linea."""
    n = int(time.time() * 1000) % 1000000
    con.reset()
    con.send('%s;:put ("FI"."N%d")\r' % (linea, n))
    ok, t = con.read_until([("fin", re.compile(r"\nFIN%d\s" % n))], espera)
    if not ok:
        con.send("\x03")            # no dejar la consola colgada
        raise TimeoutError("sin respuesta a: " + linea)
    return t[:t.rfind("\nFIN%d" % n)]


def numero(con, expr):
    return int(re.findall(r"(\d+)\s*$", orden(con, ":put [%s]" % expr))[-1])


def ping(con, dst, veces, intervalo="100ms"):
    """RouterOS da por perdida la respuesta que tarda mas que el intervalo: si hay perdidas, se repite cada 1 s para
    distinguir un retraso (hasta 1 s) de una perdida real."""
    t = orden(con, "/ping %s count=%d interval=%s" % (dst, veces, intervalo), 25)
    perdida = int((re.findall(r"packet-loss=(\d+)%", t) or ["100"])[-1])
    if perdida and intervalo != "1s":
        return ping(con, dst, 5, "1s")
    media, maximo = re.findall(r"avg-rtt=(\S+)", t), re.findall(r"max-rtt=(\S+)", t)
    return perdida, ms(media[-1]) if media else None, ms(maximo[-1]) if maximo else None


def abrir(host, puerto, pw):
    con = pc.Con(host, puerto)
    try:
        pc.login(con, "admin", pw, timeout=25)
    except BaseException:
        con.close()
        raise
    return con


def router(host, puerto, pw, nombre, sal):
    try:
        con = abrir(host, puerto, pw)
        try:
            v4, v6 = OTRO[nombre]
            r = {"ping4": ping(con, v4, 20), "ping6": ping(con, v6, 10)}
            r["ospf"] = numero(con, ':len [/routing ospf neighbor find where state="Full"]')
            r["bfd"] = numero(con, ':len [/routing bfd session find where state="up"]')
            r["vigila"] = numero(con, ':len [/log find where message~"vigila"]')
            r["cpu"] = numero(con, "/system resource get cpu-load")
            q = re.findall(r"queued-packets=(\d+)", orden(con, "/queue tree print stats without-paging where name=qos-ether3"))
            r["cola"] = int(q[0]) if q else None
            sal[nombre] = r
        finally:
            con.close()
    except PermissionError as e:
        sal[nombre] = {"clave": str(e)}
    except (OSError, TimeoutError, IndexError) as e:
        sal[nombre] = {"error": str(e) or type(e).__name__}


def medir(g, host, ports, pw):
    sal = {}
    hilos = [threading.Thread(target=router, args=(host, ports[n], pw, n, sal)) for n in OTRO]
    [h.start() for h in hilos]
    [h.join() for h in hilos]
    for r in sal.values():
        if "clave" in r:
            raise SystemExit("Contrasena de admin incorrecta")
    vm = next((c for c in g.req("GET", "/computes") if c["compute_id"] == "vm"), {})
    return sal, vm.get("cpu_usage_percent"), vm.get("memory_usage_percent")


def problemas(sal):
    p = []
    for n in OTRO:
        r = sal[n]
        if "error" in r:
            p.append("%s: %s" % (n, r["error"]))
            continue
        for v in ("ping4", "ping6"):
            perdida, media, _ = r[v]
            if perdida or media is None or media > LENTO_MS:
                p.append("%s %s: %s%% perdidas, media %s ms" % (n, v, perdida, media))
        if r["ospf"] != VECINOS:
            p.append("%s: %d vecinos OSPF de %d" % (n, r["ospf"], VECINOS))
        if r["bfd"] != BFD:
            p.append("%s: %d sesiones BFD de %d" % (n, r["bfd"], BFD))
    return p


def apuntar(arranque, seg, sal, cpu, mem, mal):
    os.makedirs(os.path.dirname(CSV), exist_ok=True)
    nuevo = not os.path.exists(CSV)
    with open(CSV, "a", newline="", encoding="utf-8") as f:
        w = csv.writer(f, delimiter=";")
        if nuevo:
            w.writerow(["fecha", "arranque", "seg_tras_arrancar", "router", "perdida4_%", "media4_ms", "max4_ms", "perdida6_%",
                        "media6_ms", "max6_ms", "ospf_full", "bfd_up", "avisos_vigila", "cpu_router_%", "cola_ether3",
                        "cpu_vm_%", "ram_vm_%", "resultado"])
        for n in OTRO:
            r = sal[n]
            datos = [r["error"]] + [""] * 10 if "error" in r else \
                [*r["ping4"], *r["ping6"], r["ospf"], r["bfd"], r["vigila"], r["cpu"], r["cola"]]
            w.writerow([datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"), arranque, seg, n] + datos +
                       [cpu, mem, "MAL" if mal else "bien"])


def mostrar(sal, cpu, mem, mal):
    for n in OTRO:
        r = sal[n]
        if "error" in r:
            print("  %s  aun no responde (%s)" % (n, r["error"]))
        else:
            print("  %s  ping IPv4 %s ms (max %s), IPv6 %s ms | OSPF %d/%d | BFD %d/%d | vigila-bridge %d | cola %s | CPU %d%%" % (
                n, r["ping4"][1], r["ping4"][2], r["ping6"][1], r["ospf"], VECINOS, r["bfd"], BFD, r["vigila"], r["cola"], r["cpu"]))
    print("  GNS3 VM   CPU %s%%, memoria %s%%   ->  %s" % (cpu, mem, "BIEN" if not mal else "MAL: " + "; ".join(mal)), flush=True)


def diagnostico(host, ports, pw):
    f = os.path.join(HERE, "logs", "medir_dist_diag_%s.txt" % datetime.datetime.now().strftime("%Y%m%d_%H%M%S"))
    with open(f, "w", encoding="utf-8") as d:
        for n in OTRO:
            try:
                con = abrir(host, ports[n], pw)
            except (OSError, TimeoutError, PermissionError) as e:
                d.write("===== %s: %s\n" % (n, e))
                continue
            for c in DIAG:
                try:
                    d.write("===== %s %s\n%s\n" % (n, c, orden(con, c, 20)))
                except (OSError, TimeoutError) as e:
                    d.write("===== %s %s\nERROR %s\n" % (n, c, e))
            con.close()
    print("Diagnostico guardado en", f)


def encendidos(g):
    return [n["name"] for n in g.req("GET", "/projects/%s/nodes" % g.pid) if n["status"] == "started" and n["node_type"] != "nat"]


def reiniciar(g):
    print("  parando todos los nodos...", flush=True)
    g.req("POST", "/projects/%s/nodes/stop" % g.pid, {}, timeout=600)
    fin = time.time() + 120
    while encendidos(g):
        if time.time() > fin:
            raise SystemExit("No se han parado: %s" % ", ".join(encendidos(g)))
        time.sleep(2)
    print("  arrancando...", flush=True)
    g.req("POST", "/projects/%s/nodes/start" % g.pid, {}, timeout=600)
    return time.time()


def main():
    ap = argparse.ArgumentParser(description="Mide el enlace HQ-DIST1 <-> HQ-DIST2")
    ap.add_argument("--arranques", type=int, default=0, help="para y arranca toda la red N veces y mide en cada una")
    ap.add_argument("--host", default=os.environ.get("GNS3_HOST", "192.168.196.128"))
    a = ap.parse_args()
    pw = os.environ.get("RAC_PASS") or getpass.getpass("Contrasena de admin de los routers (no se guarda): ")
    g, ports = GNS3(), pc.consolas()

    if not a.arranques:
        sal, cpu, mem = medir(g, a.host, ports, pw)
        mal = problemas(sal)
        mostrar(sal, cpu, mem, mal)
        apuntar("suelta", "", sal, cpu, mem, mal)
        return

    if os.name == "nt":             # que Windows no se suspenda a mitad (se anula solo al terminar)
        import ctypes
        ctypes.windll.kernel32.SetThreadExecutionState(0x80000001)
    medir(g, a.host, ports, pw)     # comprueba la contrasena antes de reiniciar nada
    resumen = []
    for i in range(1, a.arranques + 1):
        print("\nArranque %d de %d" % (i, a.arranques))
        t0 = reiniciar(g)
        while True:
            sal, cpu, mem = medir(g, a.host, ports, pw)
            seg, mal = int(time.time() - t0), problemas(sal)
            print("  --- %d s tras arrancar" % seg)
            mostrar(sal, cpu, mem, mal)
            apuntar(i, seg, sal, cpu, mem, mal)
            if (not mal and seg >= MINIMO) or seg >= MARGEN:
                break
            time.sleep(10)
        resumen.append((i, "MAL" if mal else "bien", seg))
        if mal:
            diagnostico(a.host, ports, pw)
            print("\nEL FALLO SIGUE AHI. Me detengo y no toco nada, para poder estudiarlo.")
            break
    print("\nResumen: " + ", ".join("arranque %d %s (%d s)" % r for r in resumen))
    print("Todas las mediciones:", CSV)


if __name__ == "__main__":
    main()
