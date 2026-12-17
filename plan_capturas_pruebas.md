# Plan de configuración y pruebas en vivo: sede principal (HQ)

Hecho el 25/11/2026 con ayuda de IA (Claude), a partir de los scripts del repositorio y de `docs/decisiones_diseno.md`. Lo marcado con **[†]** no está comprobado en nuestra red: lo confirmaremos al hacerlo.

**Idea:** Manu enseña el **estado** de OSPF, RSTP y VRRP con todo funcionando. Nosotros enseñamos **qué pasa cuando algo falla**. Una diapositiva por prueba: el fallo provocado, la captura y la verificación.

**Lista de capturas sin repetir lo de Manu.** Su diapositiva de redundancia ya tiene el **estado normal**: rutas ECMP en HQ-CORE1, puertos RSTP de HQ-DIST2 y `/interface vrrp print`. Nosotros **no repetimos** esas; solo capturamos lo de esta lista:

| N.º | Captura | Cuándo se hace | Diapositiva |
|---|---|---|---|
| C1 | `/routing ospf neighbor print` en HQ-CORE1 (10 vecinos *Full*) | Ya hecha | OSPF |
| C2 | Terminal con `push_config.py` (OK, `errores=0`) | Paso A3 o A5 | Cómo aplicamos la configuración |
| C3 | Un PC con `ip -br addr` e `ip -6 route` | Paso A6 | DHCP y SLAAC |
| C4 | `traceroute 10.1.254.1` desde HQ-PC-INV | Prueba T1 | Conectividad |
| C5 | VRRP **después** del fallo + ping con el corte | Prueba T2 | VRRP |
| C6 | RSTP **después** del fallo + ping | Prueba T3 | RSTP |
| C7 | Una sola ruta tras cortar CORE1–DIST1 | Prueba T4 | OSPF |
| C8 | DIST1 apagado: ping, `ip -6 route` y lease de DIST2 | Prueba T5 | Peor caso |

En las diapositivas de prueba, el "antes" se cita de palabra ("como veíamos en la diapositiva de Manu") y solo se enseña el "después".

**Nombres de las capturas:** `docs/capturas/Tn_<que>_<router>.png` (por ejemplo `T2_vrrp_despues_DIST2.png`). Así sirven también para la memoria (apartado "Pruebas preliminares y testing").

---

## Parte A. Preparar la red

### A0. Arrancar solo la sede principal

1. Cerrar programas que no hagan falta (el PC estaba al 90 % de RAM).
2. En GNS3, arrancar **primero los 8 routers de HQ**: HQ-BORDER1/2, HQ-FW1/2, HQ-CORE1/2, HQ-DIST1/2. Esperar 2 o 3 minutos.
3. Después, **SW-HQ-ACC1 y SW-HQ-ACC2**.
4. Los PCs se arrancan en el paso A6.
5. **No arrancar** ISP, B1, B2, servidores, Prometheus, Grafana ni RADIUS.

**Comprobar:** en HQ-CORE1, `/routing ospf neighbor print` muestra 10 vecinos en *Full*.

### A1. SW-HQ-ACC1 (ya hecho): comprobar que se guardó

En su consola: `ovs-vsctl --columns=name,tag,trunks list port`.
- Si `eth2` sigue con `tag: 10` y `eth0`/`eth1` con `trunks: [10, 20, 30, 99]`, **la configuración de los switches persiste**. Hay que apuntarlo en `decisiones_diseno.md`.
- Si no, volver a pegar `SW-HQ-ACC1/04_vlan_rstp.sh` y avisar al grupo de que hay que pegarlo cada vez que se arranca.

### A2. SW-HQ-ACC2

Pegar `SW-HQ-ACC2/04_vlan_rstp.sh` en su consola.

**Comprobar:** `eth0`/`eth1` con `trunks: [40, 50, 60, 99]`; `eth2` con `tag: 40`, `eth3` con `tag: 50`, `eth4` y `eth5` con `tag: 60`.

### A3. Bridge, RSTP y VLAN en los DIST (fase 04)

Cerrar las consolas de los routers y, en la terminal de VS Code:
```
cd C:\Users\franc\Desktop\Asignaturas\RAC\Trabajo_final\configs\HA_fase1
$env:RAC_PASS = "<contraseña de admin>"
python push_config.py 04 --si
```
**Comprobar:**
- En HQ-DIST1, `/interface bridge monitor br-hq once` → `root-bridge: yes`.
- En HQ-DIST2, `/interface bridge port monitor [find] once` → `ether3` como `root-port`; `ether4` y `ether5` como `alternate-port`.
- En SW-HQ-ACC1, `ovs-appctl rstp/show` → la raíz es DIST1 y el puerto raíz es `eth0`.
- En HQ-DIST1, `/routing ospf neighbor print` → el vecino DIST2 vuelve a *Full*, ahora por `vlan255-TRANS`.

### A4. Direcciones de las VLAN (fase 05)

`python push_config.py 05 --si`

**Comprobar:** en HQ-CORE1, `/ip route print where dst-address=10.1.10.0/24` → dos rutas `DAo+`, una por `ether4` y otra por `ether5` (ECMP).

### A5. VRRP (06) y DHCP con SLAAC (07)

```
python push_config.py 06 --si
python push_config.py 07 --si
```
**Comprobar:**
- `/interface vrrp print` → DIST1 en `RM` en las VLAN 10, 20, 30 y 70; DIST2 en las 40, 50, 60, 80 y 99.
- `/ip dhcp-server print` → 6 servidores activos en cada DIST.

### A6. PCs de usuario (08)

Para HQ-PC-INV, COM, VEN, CUR, SOP y GUEST:
1. Clic derecho → **Stop** → **Edit config**.
2. Pegar el bloque de `HQ-PCs/08_interfaces` desde `auto eth0`, cambiando `hostname`.
3. **Save** y **Start**.

**Comprobar** en cada PC: `ip -br addr` → IPv4 de su VLAN (por ejemplo `10.1.10.x`) y, salvo GUEST, dos IPv6 (GUA y ULA). GUEST solo tiene GUA.

---

## Parte B. Las pruebas (una diapositiva cada una)

En todas: el **ping continuo** desde un PC mientras se provoca el fallo. Cada número `icmp_seq` que falta es aproximadamente un segundo perdido. Es el tiempo de recuperación medido. Con `ping -i 0.2` se mide más fino **[†]**.

### T1. Conectividad base (la "foto inicial")

- **Desde HQ-PC-INV:** `ping -c 3 10.1.40.174` (o la IP que tenga HQ-PC-CUR, que está en otra VLAN) y `traceroute 10.1.254.1` (loopback de HQ-BORDER1).
- **Captura:** el traceroute (PC → DIST → CORE → FW → BORDER).
- **Mensaje:** routing entre VLAN y hasta el borde.

### T2. VRRP: cae la pasarela de la VLAN 10

1. En HQ-PC-INV: `ping 10.1.254.1` (dejarlo corriendo: sale por la pasarela `.1`).
2. **Captura "antes":** en HQ-DIST2, `/interface vrrp print` → `vrrp10-INV` en `B`.
3. **Fallo:** en HQ-DIST1, `/interface vrrp disable vrrp10-INV`.
4. **Captura "después":** en HQ-DIST2, `/interface vrrp print` → `vrrp10-INV` en `RM`.
5. **Captura del ping:** los `icmp_seq` que faltan (tiempo de corte).
6. **Extra:** en el PC, `ip neigh` → `10.1.10.1` con MAC `00:00:5e:00:01:0a` (la misma antes y después).
7. **Vuelta (*preempt*):** `/interface vrrp enable vrrp10-INV` en DIST1 → vuelve a `RM`.

### T3. RSTP: cae un uplink de SW-HQ-ACC1

1. En HQ-PC-INV: `ping 10.1.254.1`.
2. **Captura "antes":** en HQ-DIST2, `/interface bridge port monitor [find] once` → `ether4` en `alternate`.
3. **Fallo:** en HQ-DIST1, `/interface disable ether4` (cable hacia SW-HQ-ACC1).
4. **Captura "después":** el mismo comando en DIST2 → `ether4` pasa a reenviar. En SW-HQ-ACC1, `ovs-appctl rstp/show` → su puerto raíz pasa a ser `eth1`.
5. **Captura del ping** y vuelta con `/interface enable ether4`.

### T4. OSPF: cae un enlace del core

1. **Captura "antes":** en HQ-CORE1, `/ip route print where dst-address=10.1.10.0/24` → dos rutas.
2. **Fallo:** en HQ-CORE1, `/interface disable ether4` (hacia DIST1).
3. **Captura "después":** la misma orden → una sola ruta, por `ether5`. Y `/routing ospf neighbor print` → 8 vecinos en lugar de 10.
4. **Vuelta:** `/interface enable ether4` → vuelven las dos rutas.

### T5. Peor caso: se apaga HQ-DIST1 entero (DHCP y SLAAC)

1. En HQ-PC-INV: `ping 10.1.254.1` e `ip -6 route` (dos rutas por defecto `fe80::`).
2. **Fallo:** en GNS3, **Stop** de HQ-DIST1.
3. **Capturas:**
   - El ping: este corte puede ser largo, hasta unos 40 s, si OSPF tarda en notar la caída (aviso de `decisiones_diseno.md`) **[†]**.
   - `ip -6 route` pasados unos 30 s → una sola ruta por defecto (`ra-lifetime=30s`).
   - Reiniciar otro PC (Stop y Start) y ver en HQ-DIST2 `/ip dhcp-server lease print` → le ha dado una IP del rango de DIST2 (`.175` a `.250`).
4. **Vuelta:** Start de HQ-DIST1, esperar y comprobar que vuelve a ser maestro VRRP.

### Diapositiva final: tabla de tiempos medidos

| Prueba | Fallo | Tiempo de corte medido |
|---|---|---|
| T2 | VRRP desactivado en DIST1 | … s |
| T3 | Uplink DIST1–ACC1 caído | … s |
| T4 | Enlace CORE1–DIST1 caído | … s |
| T5 | HQ-DIST1 apagado | … s |

Estos tiempos alimentan el cálculo de disponibilidad de la fase 7.

---

## Diseño de cada diapositiva de prueba (minimalista)

- **Título:** "Prueba 2 · VRRP: cae la pasarela".
- **Izquierda, una línea:** el fallo provocado y el comando.
- **Centro:** la captura "después" grande, con la línea clave recuadrada (el `RM`, el `alternate`…).
- **Abajo, una línea:** el resultado, por ejemplo "La .1 pasa a DIST2 · 2 s de corte".
