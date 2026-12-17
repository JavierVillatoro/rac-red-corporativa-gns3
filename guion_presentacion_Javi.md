# Guion de Javi: presentación RAC

Para preparar mis diapositivas (11 a 14 y 19 a 21). Hecho el 25/11/2026 con ayuda de IA (Claude), a partir del `.pptx` del grupo, del repositorio y de `docs/decisiones_diseno.md`. Lo marcado con **[†]** es interpretación, no algo medido.

---

## 0. Antes de hacer capturas: preparar mi red

**Solo está hecha la sede principal.** En el repositorio, B1 y B2 solo tienen la fase 1 (direcciones, WAN y una ruta por defecto provisional).

**En mi GNS3** hay fase 1 y OSPF (fase 02) en los **8** routers de HQ (el log `logs/push_02_20261124_201804.txt` incluye los dos bordes, sin errores). **No hay** VLAN, RSTP, VRRP ni DHCP: para capturarlos hay que aplicarlos antes. Cerrar las consolas antes de cada `push_config.py` (solo admiten un cliente).

1. Pegar `SW-HQ-ACC1/04_vlan_rstp.sh` y `SW-HQ-ACC2/04_vlan_rstp.sh` en la consola de cada switch (RSTP activado en los switches antes de que los DIST creen el bridge **[†]**).
2. `python push_config.py 04`: bridge, RSTP y VLAN en DIST1 y DIST2.
3. `python push_config.py 05`, luego `06` (VRRP) y luego `07` (DHCP y SLAAC).
4. En cada PC de HQ: parar, *Edit config*, pegar `HQ-PCs/08_interfaces` (cambiando `hostname`) y arrancar.

---

## 1. Reparto para no repetir (proponérselo a Manu)

- **Diapositiva 6 (Manu)** ya explica qué son OSPF, VRRP y RSTP. Yo no repito definiciones: enseño **cómo están configurados y que funcionan**.
- **Diapositiva 15 (Manu)** tiene tres huecos: RSTP, VRRP y PC con DHCP. Propuesta: su hueco de VRRP pasa a ser **VLAN** (`/interface bridge vlan print`), y VRRP queda en mi diapositiva 13. RSTP y DHCP siguen en la suya.
- **Mis diapositivas 12 y 13** hablan las dos del script. Las **fusiono en la 12**, y la 13 pasa a ser **VRRP**.

---

## 2. Diapositiva por diapositiva

### 11 · OSPF en la sede principal

**Mensaje:** los 8 routers de HQ aprenden las rutas solos y reaccionan a los fallos.

**Imágenes:**
- Izquierda: `img_presentacion/codigo_ospf_dist1.png` (el `02_ospf.rsc` de HQ-DIST1).
- Derecha: `/routing ospf neighbor print` en HQ-CORE1 (ya tengo la captura: 10 vecinos en *Full*).

**Qué decir:**
- OSPFv2 para IPv4 y OSPFv3 para IPv6, los dos en el área 0, en los 8 routers de HQ.
- Enlaces punto a punto (`type=ptp`): no hace falta elegir router designado y se converge antes.
- Loopbacks y VLAN como **pasivas**: se anuncian, pero no se mandan *hello* hacia los usuarios.
- En CORE1 salen 10 vecinos: son 5 routers (FW1, FW2, CORE2, DIST1, DIST2), cada uno en v2 y en v3.
- Hay varios caminos del mismo coste (ECMP): si uno cae, OSPF usa otro.

### 12 · Cómo aplicamos la configuración (fusión de la 12 y la 13)

**Mensaje:** un solo script para todas las fases, reproducible y con registro.

**Imagen:** dejar el diagrama de 4 pasos y, en el hueco, la **captura real** de `python push_config.py 02` (la de ayer: routers con `OK` y `errores=0`). El código de la 13 sobra o se reduce mucho.

**Qué decir:**
- El argumento es el número de fase. El script busca, en la carpeta de cada router, el fichero que empieza por ese número: `01` direcciones, `02` OSPF, `03` BFD, `04` VLAN y RSTP, `05` IP de las VLAN, `06` VRRP, `07` DHCP y SLAAC.
- Lee el puerto de consola de cada router del `.gns3`, entra por telnet a la GNS3 VM y envía el fichero línea a línea.
- Es lo mismo que pegarlo a mano, pero con 14 routers a la vez, con log y detectando los errores. La contraseña se pide y no se guarda.

### 13 · VRRP: la pasarela que no se cae

**Imágenes:**
- `img_presentacion/codigo_vrrp_dist1.png`.
- `/interface vrrp print` en DIST1 y en DIST2, lado a lado: `RM` (maestro) en unas VLAN y `B` (respaldo) en las otras.
- La mejor captura: la prueba de fallo (ver la sección 3).

**Qué decir:**
- Un PC solo tiene una pasarela, la `.1`. Con VRRP la lleva el DIST que esté vivo.
- Una interfaz VRRP por VLAN; el VRID es el número de VLAN; prioridad 200 para el maestro y 100 para el respaldo.
- Reparto de carga: DIST1 es maestro en las VLAN 10, 20, 30 y 70; DIST2 en las 40, 50, 60, 80 y 99.
- Si el respaldo pasa unos 3 s sin oír al maestro, asume la `.1` **con la misma MAC virtual** (`00:00:5E:00:01:<VRID>`), así que el PC no nota nada.
- Solo IPv4. En IPv6, la redundancia la dan los anuncios RA de los dos DIST.
- VRRP es un estándar, frente a HSRP, que es de Cisco. RouterOS implementa VRRP.

### 14 · Pruebas en directo

**Mensaje:** cada fase se prueba antes de pasar a la siguiente.

**Imágenes:**
- Mantener `49/49` y la captura del informe de `test_fase1.py` (`configs/HA_fase1/logs/test_fase1_20261108_022036.md`).
- **Cambiar** la segunda captura (OSPF ya está en la 11) por un `traceroute` desde HQ-PC-INV hasta el borde: se ve PC → DIST → CORE → FW → BORDER, que junta VRRP y OSPF.

**Qué decir:**
- 49 pings automáticos de la fase 1, todos bien.
- Ping entre VLAN y hasta el borde, en IPv4 e IPv6.
- La prueba de fallo de VRRP.
- Quitar el punto "OSPF: vecinos Full…" de esta diapositiva, porque ya sale en la 11.

### 19 · Los 7 pasos (con foco en WireGuard y observabilidad)

**Qué decir:**
- Hechas: 1 (direcciones y WAN) y 2 (OSPF en HQ). En curso: 3 (HQ hecho; faltan los switches de servidores y las sucursales).
- **Fase 5, WireGuard:** dos túneles por sucursal, uno por ISP (B1: `10.255.1.0/30` y `10.255.1.4/30`; B2: `10.255.2.0/30` y `10.255.2.4/30`), con OSPF por encima para el encaminamiento entre sedes. Teletrabajo en `10.255.100.0/24`. Decir que la configuración de WireGuard en RouterOS **está por verificar** en la documentación oficial (problemática abierta del informe).
- **Fase 6, observabilidad:** Prometheus y Grafana en la VLAN 99 de gestión, y FreeRADIUS para autenticar el SSH. Los nodos están creados; HQ-MON (Prometheus) aún no arranca.

### 20 · Lo que nos queda

Se queda como está. Leerla rápido: cerrar la fase 3, perímetro (NAT, firewall, DMZ), túneles y observabilidad, y al final las pruebas de fallo que demuestran la disponibilidad.

### 21 · GitHub

**Imagen:** captura de la página de commits del repositorio en GitHub.

**Qué decir:** cada fase es un commit; `git pull` al empezar y `git push` al terminar; solo una persona edita el `.gns3`; y la configuración vive en los `.rsc`, no solo dentro del router (cada uno tiene los routers en su propia GNS3 VM).

---

## 3. Comandos para comprobarlo en directo

**OSPF**
```
/routing ospf neighbor print                       (HQ-CORE1: 10 vecinos Full)
/ip route print where ospf                         (rutas aprendidas)
/ip route print where dst-address=10.1.10.0/24     (HQ-CORE1, tras la 05: dos rutas = ECMP)
/tool traceroute 10.1.254.22                       (desde HQ-BORDER1)
```

**VRRP y prueba de fallo**
1. En HQ-PC-INV: `ping 10.1.10.1` (dejarlo corriendo).
2. En HQ-DIST1: `/interface vrrp disable vrrp10-INV`.
3. En HQ-DIST2: `/interface vrrp print`: `vrrp10-INV` pasa de `B` a `RM`. El ping sigue tras un corte breve.
4. En HQ-DIST1: `/interface vrrp enable vrrp10-INV`: vuelve a ser maestro (*preemption*).
5. En el PC: `ip neigh` muestra la MAC `00:00:5e:00:01:0a` para `10.1.10.1` (`0a` = VLAN 10).

**RSTP y VLAN**
```
/interface bridge monitor br-hq        (HQ-DIST1: root-bridge: yes)
/interface bridge port monitor [find]  (HQ-DIST2: puertos alternate)
/interface bridge vlan print
/interface vlan print
ovs-appctl rstp/show                   (en SW-HQ-ACC1)
ovs-vsctl show
```

**DHCP y SLAAC**
```
/ip dhcp-server lease print            (en los DIST)
ip -br addr                            (en un PC: IPv4 por DHCP, GUA y ULA por SLAAC)
ip -6 route                            (dos rutas por defecto fe80::, una por DIST)
traceroute 10.1.254.1                  (desde HQ-PC-INV hasta HQ-BORDER1)
```

---

## 4. Preguntas que pueden hacer

- **¿Por qué OSPF y no rutas estáticas?** Las estáticas no se adaptan a los fallos, y con todo duplicado hacen falta caminos alternativos automáticos.
- **¿Por qué salen 10 vecinos?** Son 5 routers, cada uno con OSPFv2 (IPv4) y OSPFv3 (IPv6).
- **¿Qué pasa si cae HQ-DIST1?** VRRP pasa la `.1` a DIST2, RSTP reactiva los uplinks bloqueados y OSPF retira las rutas de DIST1.
- **¿Cuánto tarda en recuperarse?** VRRP, unos 3 s. OSPF sin BFD, puede tardar hasta unos 40 s. **Aún no está medido**: es la fase 7.
- **¿Está hecha toda la red?** No: solo la sede principal. B1 y B2 tienen direcciones y WAN.

---

## 5. Demostración en vivo (unos 3 minutos)

Ensayarla antes y llevar capturas de reserva por si GNS3 falla en clase.

1. **OSPF:** en HQ-CORE1, `/routing ospf neighbor print` (10 vecinos *Full*) y `/ip route print where dst-address=10.1.10.0/24` (dos rutas: ECMP).
2. **RSTP:** en HQ-DIST2, `/interface bridge port monitor [find]` (puertos hacia los accesos en `alternate`). En HQ-DIST1, `/interface disable ether4` (cable hacia SW-HQ-ACC1): en DIST2 ese puerto pasa a reenviar y el ping del PC sigue. Volver a activarlo con `/interface enable ether4`.
3. **VRRP:** ping continuo desde HQ-PC-INV a `10.1.10.1`; en HQ-DIST1, `/interface vrrp disable vrrp10-INV`; en HQ-DIST2, `/interface vrrp print` (`vrrp10-INV` en `RM`). Reactivar y ver que vuelve a DIST1.
4. **DHCP y SLAAC:** en HQ-PC-INV, `ip -br addr` y `ip -6 route`; en el DIST, `/ip dhcp-server lease print`.

Que el ping siga durante la prueba de RSTP depende de los tiempos de convergencia: comprobarlo en el ensayo **[†]**.
