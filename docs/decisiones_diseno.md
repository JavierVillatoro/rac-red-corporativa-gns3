# Decisiones de diseño (para la memoria)

Registro de cada decisión tomada durante la configuración: **qué** se decidió, **por qué** y qué **alternativas** se descartaron. Sirve de base para redactar la memoria.

## Generales

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Doble pila en HQ y B1 (IPv4 + IPv6); B2 solo IPv4 | Acordado con el profesor; es el diseño de la fase 1 | Solo IPv6 en HQ (se probó y se descartó) |
| Configuración por scripts `.rsc` aplicados con `push_config.py` | El repositorio es la referencia del grupo: reproducible, con historial y revisable. El resultado en el router es el mismo que a mano | Configurar a mano en la consola (no queda registro y no se puede repetir) |
| Entrega: proyecto portable de GNS3 + repositorio | El `.gns3` solo guarda la topología; la configuración vive en los discos de los nodos, que el portable sí incluye | Entregar solo el repositorio (el profesor vería los routers vacíos) |

## Fase 2: OSPF en HQ

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| OSPFv2 (IPv4) y OSPFv3 (IPv6) en el área 0 | Enrutamiento dinámico: reacciona solo a fallos y reparte carga entre caminos iguales (ECMP), necesario para la alta disponibilidad | Rutas estáticas (no se adaptan a fallos) |
| Enlaces punto a punto (`type=ptp`) | Solo dos routers por enlace: no hace falta elegir router designado y se converge antes | Tipo broadcast (por defecto) |
| Loopbacks y redes de usuarios como interfaces **pasivas** | Se anuncian, pero no se envían *hello* donde no hay routers vecinos | Activas (tráfico OSPF inútil y riesgo de vecinos no deseados) |

**Incidencia corregida:** en RouterOS 7 `passive` es un *flag* sin valor. Con `passive=yes` el router daba `expected end of command` y no creaba la plantilla de la loopback, así que las loopbacks no se anunciaban. Se detectó porque el traceroute a la loopback de HQ-DIST2 salía por el ISP (ruta por defecto). Corregido en los 8 `02_ospf.rsc`.

**Prueba:** vecinos `Full` en HQ-CORE1 (5 en IPv4 y 5 en IPv6); ping IPv4/IPv6 de HQ-BORDER1 a la loopback de HQ-DIST2 (TTL 62 = 2 routers intermedios); traceroute por FW2 → CORE1 → DIST2.

## Fase 3: VLAN, RSTP, gateways redundantes, DHCP y SLAAC en HQ

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Una VLAN y una subred por departamento (plan del informe) | Separa departamentos (seguridad, *Zero Trust*) y limita los dominios de *broadcast* | Una sola red plana |
| HQ-DIST1/2 como switches multicapa (bridge con filtrado de VLAN + interfaz VLAN por departamento) | Enrutan entre VLAN cerca de los usuarios y hacia el CORE | Enrutar en el CORE o en el firewall (más carga y más saltos) |
| **RSTP** con HQ-DIST1 como raíz y HQ-DIST2 de respaldo; switches de acceso con prioridad máxima | Cada switch de acceso tiene dos uplinks, lo que crea bucles de nivel 2; RSTP bloquea un puerto y lo reactiva en segundos si falla un enlace. Se activa **antes** de crear las VLAN | Sin STP (tormenta de *broadcast*); STP clásico (converge en 30-50 s) |
| El enlace DIST1–DIST2 pasa a ser también troncal | Los dos DIST se ven directamente en cada VLAN: VRRP no depende de los cables de un switch de acceso y se evitan dos maestros a la vez si cae uno | Que se vean solo a través de los switches de acceso |
| **VRRP** en IPv4: pasarela virtual `.1`; DIST1 `.2`, DIST2 `.3`. DIST1 maestro en las VLAN 10, 20, 30 y 70; DIST2 en las 40, 50, 60, 80 y 99 | Si cae un DIST, el otro asume la `.1` y los equipos no notan el cambio. El reparto por VLAN pone a trabajar a los dos | Una sola pasarela (punto único de fallo); un único maestro para todo (el otro DIST, ocioso) |
| **DHCPv4 en los dos DIST, con el rango repartido** (DIST1 `.100–.174`, DIST2 `.175–.250`) | Servidor integrado en RouterOS: no añade equipos; si cae un DIST el otro sigue repartiendo; al no solaparse los rangos, nunca dan la misma IP a dos equipos | Servidor DHCP central con *relay* en los DIST (un equipo más que puede fallar y habría que duplicar) |
| **IPv6 con SLAAC**: los dos DIST envían RA con el prefijo /64 de cada VLAN y el DNS (RDNSS) | El equipo se configura solo, sin servidor; recibe dos routers por defecto y, si uno desaparece, usa el otro | DHCPv6 (no aporta nada aquí); VRRP para IPv6 (más complejo en RouterOS) |
| Servidores y AP con direcciones fijas | Deben estar siempre en la misma dirección para poder encontrarlos | DHCP con reserva |
| DNS provisional `8.8.8.8` / `2001:4860:4860::8888` | Aún no hay DNS interno (fase 4); no afecta a las pruebas de esta fase | — |
| Orden: 3.1 RSTP + VLAN → 3.2 direcciones + OSPF pasivo → 3.3 VRRP → 3.4 DHCP/SLAAC → 3.5 PCs. Switches de servidores después | Cada paso se prueba antes de pasar al siguiente; RSTP primero para no crear bucles | — |
| Enlace L16 (DIST1–DIST2) movido a una **VLAN de tránsito 255** (`vlan255-TRANS`), con las mismas IP | Al ser ether3 troncal, entra en el bridge y un puerto del bridge no puede tener IP propia. La plantilla OSPF busca la red `10.1.255.60/30`, así que el vecino sigue solo en la nueva interfaz | Dejar ether3 enrutado (los DIST solo se verían a través de los switches de acceso) |
| Poda de VLAN: cada troncal lleva solo las VLAN que necesita (ACC1: 10, 20, 30, 99; ACC2: 40, 50, 60, 99) | Menos tráfico de *broadcast* inútil y menos superficie de ataque | Pasar todas las VLAN por todos los troncales |
| Troncales con `admit-only-vlan-tagged` | Si se conecta por error un equipo sin etiquetas a un troncal, sus tramas se descartan | Admitir tramas sin etiqueta (VLAN nativa) |
| Puertos de PC como *edge* en RSTP (`rstp-port-admin-edge`) | Un equipo final no crea bucles: el puerto pasa a enviar al instante, sin esperar a RSTP | Puerto normal (el PC tarda segundos en tener red) |
| AP Wi-Fi en la VLAN 60 (invitados) | El plan dice que la Wi-Fi es para invitados, que solo tienen Internet | VLAN propia para la Wi-Fi (no está en el plan) |

**Ficheros:** `HQ-DIST1/04_vlan_rstp.rsc` y `HQ-DIST2/04_vlan_rstp.rsc` (con `push_config.py 04`); `SW-HQ-ACC1/04_vlan_rstp.sh` y `SW-HQ-ACC2/04_vlan_rstp.sh` (se pegan en la consola del switch: el script solo habla con RouterOS).

**Pruebas del paso 3.1 (17/11/2026):**
- HQ-DIST1: `root-bridge: yes` (`bridge-id 0x1000`). Vecino OSPF con DIST2 en `Full` por `vlan255-TRANS` (v2 y v3); ping a `10.1.255.62` 3/3 con TTL 64.
- SW-HQ-ACC1 (`ovs-appctl rstp/show`): reconoce a DIST1 como raíz (prioridad 4096), `root-port eth0`.
- HQ-DIST2 (`/interface bridge port monitor`): ether3 `root-port`; ether4 y ether5 `alternate-port` sin reenviar. **Los dos bucles quedan cortados.**
- **Observación:** el bloqueo está en DIST2 y no en los switches de acceso, como se esperaba al principio. Los costes RSTP por defecto difieren entre fabricantes (OVS 2000 por puerto, MikroTik 20000), así que en el enlace DIST2–ACC el switch de acceso está "más cerca" de la raíz y queda como designado. El resultado sigue sin bucles; en una red real se fijarían los costes a mano.

### Paso 3.2: direcciones de las VLAN y OSPF

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| DIST1 `.2` / `::2` y DIST2 `.3` / `::3` en cada VLAN; tercer octeto IPv4 = número de VLAN | Cada DIST tiene una interfaz en cada departamento para enrutar entre VLAN; el número de VLAN se lee en la dirección | — |
| IPv6 según la VLAN: usuarios (10-50) GUA + ULA; invitados (60) solo GUA; almacenamiento, cómputo y gestión (70, 80, 99) solo ULA | Los invitados solo necesitan Internet; los servicios internos no tienen dirección global, así que no se pueden alcanzar desde Internet aunque falle el firewall (seguridad por diseño) | Las dos familias en todas las VLAN |
| Redes de las VLAN en OSPF como **pasivas** | Se anuncian al resto de HQ, pero no se envían *hello* a los equipos de usuario: un equipo con OSPF no puede hacerse pasar por router e inyectar rutas | Interfaces activas |
| Los dos DIST anuncian las mismas VLAN | El CORE tiene dos caminos de igual coste (ECMP) hacia cada VLAN; si cae un DIST, OSPF retira su ruta | — |
| `advertise=no` en las direcciones IPv6 de este paso | RouterOS envía RA en cuanto una interfaz tiene una /64; se activan en el paso 3.4 para que cada paso haga una sola cosa | — |
| Líneas de configuración de menos de 200 caracteres | La consola del router mide 200 columnas; las líneas más largas se parten y confunden a `push_config.py` | — |

**Ficheros:** `HQ-DIST1/05_vlan_ip.rsc` y `HQ-DIST2/05_vlan_ip.rsc` (con `push_config.py 05`).

**Pruebas del paso 3.2 (17/11/2026):**
- HQ-DIST1 → `10.1.10.3` y `2001:db8:1:40::3` (DIST2): 3/3 con TTL 64. Los dos DIST comparten cada VLAN a través del troncal ether3.
- HQ-CORE1: dos rutas `DAo+` hacia `10.1.10.0/24`, por DIST1 (ether4) y por DIST2 (ether5). Hay ECMP.
- HQ-BORDER1 → `10.1.40.3` y `fdce:f6ae:a8d8:1099::2`: 3/3 con TTL 62 (FW y CORE en medio). Las VLAN, también las internas en ULA, se anuncian por OSPFv2 y OSPFv3.

### Paso 3.3: VRRP (pasarela virtual)

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Una interfaz VRRP por VLAN con la pasarela `.1/32`; VRID = número de VLAN | Los equipos usan siempre la `.1`; el VRID identifica la pareja de DIST en cada VLAN y coincide con la VLAN para leerlo fácil. MikroTik recomienda `/32` para la dirección virtual, porque la red ya está en la interfaz de la VLAN | Dar a los equipos la `.2` o la `.3` (si cae ese DIST, se quedan sin salida) |
| Prioridad 200 para el maestro y 100 para el respaldo: DIST1 maestro en las VLAN 10, 20, 30 y 70; DIST2 en las 40, 50, 60, 80 y 99 | Reparto de carga: cada DIST es la pasarela principal de "su" switch de acceso y respaldo del otro | Un solo maestro para todo (el otro DIST, ocioso) |
| *Preemption* activado (por defecto) | Cuando el DIST caído vuelve, recupera sus VLAN y el reparto de carga se restablece solo | Sin *preemption* (el reparto quedaría descompensado tras un fallo) |
| VRRP solo en IPv4 | En IPv6 la redundancia la dan los RA de los dos DIST (paso 3.4) | VRRP también para IPv6 |

**Cómo funciona:** el maestro envía un anuncio cada segundo (multicast `224.0.0.18`) por la VLAN, que llega al otro DIST por el troncal ether3. Si el respaldo pasa unos 3 s sin oírlo, asume la `.1` con la **misma MAC virtual** `00:00:5E:00:01:<VRID en hexadecimal>`, así que los equipos no tienen que actualizar su ARP.

**Ficheros:** `HQ-DIST1/06_vrrp.rsc` y `HQ-DIST2/06_vrrp.rsc` (con `push_config.py 06`).

**Pruebas del paso 3.3 (18/11/2026):**
- `/interface vrrp print`: DIST1 `RM` (*running master*) en las VLAN 10, 20, 30 y 70 y `B` (*backup*) en el resto; DIST2 al revés. MAC virtual `00:00:5E:00:01:0A` en la VLAN 10 (`0A` = 10).
- HQ-BORDER1 → `10.1.10.1` y `10.1.40.1`: 3/3 (TTL 62). La primera la responde DIST1 y la segunda DIST2.
- Fallo simulado (`/interface vrrp disable vrrp10-INV` en DIST1): DIST2 pasa `vrrp10-INV` de `B` a `RM` y asume la pasarela. Al reactivarlo, DIST1 vuelve a ser maestro (*preemption*).
- Pendiente: prueba de fallo completa (apagar un DIST entero con un equipo haciendo ping) en el paso 3.5, para medir el tiempo de recuperación.

### Paso 3.4: DHCPv4 y SLAAC

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| DHCP y RA solo en las VLAN 10-60 (usuarios e invitados) | Las VLAN 70, 80 y 99 tienen direcciones fijas: un servidor DHCP allí sería un servicio innecesario que puede fallar o ser atacado. *(En el paso 3.6 se activó el RA en las VLAN 70, 80 y 99 para dar la pasarela IPv6 a los servidores; DHCP sigue sin haber)* | DHCP en todas las VLAN |
| DHCPv4 entrega como pasarela la `.1` (VRRP), no la `.2` o `.3` del DIST que responde | El equipo se beneficia de VRRP le haya dado la dirección quien se la haya dado | Entregar la dirección propia de cada DIST |
| Rangos sin solape: DIST1 `.100–.174` y DIST2 `.175–.250` (75 + 75 por VLAN) | Nunca dan la misma IP a dos equipos. Aunque caiga un DIST, quedan 75 direcciones por VLAN, más que los puestos del mayor departamento (Investigación, 60) | Un único servidor con todo el rango |
| `authoritative=no` en los servidores DHCP | Un servidor autoritario responde NAK a las peticiones de IP que no conoce; con dos servidores, al renovar una IP del otro DIST, el equipo la perdería | Autoritario (el valor por defecto) |
| Préstamo (*lease*) de 1 h | Si un equipo desaparece, su dirección vuelve pronto al rango | Préstamos muy cortos (más tráfico de renovación) o muy largos (las direcciones de equipos que ya no están tardan en liberarse) |
| Desactivar la entrada de RA por defecto (`interface=all`) y crear una por VLAN de usuarios | La entrada por defecto anunciaría el router por todas las interfaces, incluidos los enlaces y las interfaces VRRP | Dejar la entrada por defecto |
| RA cada 3-10 s y `ra-lifetime=30s` | Si un DIST cae, sus equipos lo descartan como pasarela en 30 s como máximo. Los valores de fábrica son RA cada 200-600 s y 30 min de vida | Valores por defecto |
| Prefijos GUA y ULA anunciados en las VLAN de usuarios | El equipo obtiene dos direcciones: GUA para Internet y ULA para lo interno | Solo GUA |
| DNS en el RA (`advertise-dns`, RDNSS), tomado de `/ip dns` | El equipo recibe el DNS sin servidor DHCPv6 | DHCPv6 sin estado |

**Ficheros:** `HQ-DIST1/07_dhcp_slaac.rsc` y `HQ-DIST2/07_dhcp_slaac.rsc` (con `push_config.py 07`).

**Pruebas del paso 3.4 (18/11/2026):** `push_config.py 07` sin errores (32 comandos por DIST). En HQ-DIST1: 6 servidores DHCP activos, pools de 75 direcciones `.100–.174`, entrada RA `interface=all` desactivada y 6 entradas por VLAN con `ra-interval=3s-10s` y `ra-lifetime=30s`, prefijos de las VLAN 10-50 con `advertise=yes` y `vlan255-TRANS` con `no`. La prueba real (equipos recibiendo dirección) se hace en el paso 3.5.

### Paso 3.5: equipos de usuario

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Los 6 PCs con el mismo `/etc/network/interfaces` (Edit config de GNS3); solo cambia `hostname` | La VLAN la decide el puerto del switch, no el equipo. El `hostname` viaja en la petición DHCP y aparece en los préstamos del DIST | Configuración estática en cada PC |
| IPv4 `inet dhcp`; IPv6 `inet6 manual` con `disable_ipv6=0`, `accept_ra=1` y `autoconf=1` | Los contenedores Docker traen IPv6 desactivado; así el equipo acepta los RA y forma su dirección por SLAAC | — |

**Ficheros:** `HQ-PCs/08_interfaces` (se pega en *Edit config* de cada PC y se reinicia el PC).

**Pruebas del paso 3.5 (18/11/2026):**
- HQ-PC-INV: DHCP en directo (Discover, Offer, Request, Ack); `10.1.10.250` de DIST2 (`10.1.10.3`), pasarela `10.1.10.1` (VRRP), DNS `8.8.8.8`. IPv6 GUA y ULA por SLAAC (EUI-64 a partir de la MAC) y **dos rutas por defecto `fe80::`**, una por DIST.
- HQ-PC-CUR: `10.1.40.174` de DIST1 (`10.1.40.2`), así que los dos servidores DHCP reparten. GUA y ULA.
- HQ-PC-GUEST: `10.1.60.250` y **solo GUA**, sin ULA, como se diseñó.
- Desde HQ-PC-INV: ping a HQ-PC-CUR en IPv4 y en IPv6 (TTL 63: un router en medio, el DIST); ping a la loopback de HQ-BORDER1 en IPv4 y en IPv6 (TTL 61); traceroute `10.1.10.2` (DIST1) → `10.1.255.49` (CORE1) → `10.1.255.33` (FW2) → `10.1.254.1` (BORDER1).

### Paso 3.6: zona de servidores

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Servidores en parejas repartidas entre los dos switches: STO1 y CPU1 en SW-HQ-SRV1, STO2 y CPU2 en SW-HQ-SRV2 | Si cae un switch o un servidor, su pareja sigue dando servicio | Los dos de cada tipo en el mismo switch (punto único de fallo) |
| Cada switch de servidores con dos troncales (a DIST1 y a DIST2) con las VLAN 70, 80 y 99, RSTP con prioridad 61440 y puertos de servidor como *edge* | Mismo esquema que los switches de acceso: redundancia sin bucles y los switches nunca son raíz | Un solo uplink por switch |
| Primero RSTP en los OVS y después ether6/ether7 en el bridge de los DIST | Un OVS sin RSTP descarta los BPDU: los DIST no se verían a través de él, nadie bloquearía y habría tormenta de broadcast | Otro orden |
| Direcciones fijas: `.10` y `.11` en IPv4 y `::10` y `::11` en ULA; pasarela IPv4 `.1` (VRRP) | La dirección de un servidor no debe cambiar. Rango de fijas `.4–.99` y servicios desde `::10`, según el plan de direcciones | DHCP con reservas |
| Pasarela IPv6 aprendida por RA de los dos DIST, con `accept_ra=1` y `autoconf=0` en el servidor | En IPv6 no hay VRRP: una pasarela fija (la dirección de un DIST) se perdería al caer ese DIST. Con `autoconf=0` el servidor no crea direcciones por SLAAC y conserva solo la fija | Ruta por defecto estática hacia un DIST |
| Prefijo ULA anunciado (`advertise=yes`) en las VLAN 70, 80 y 99 | **Cambio respecto al paso 3.4:** RouterOS no envía RA si la interfaz no tiene ningún prefijo que anunciar (comprobado con `/tool sniffer`: ningún RA con `advertise=no`) | RA sin prefijos (no funciona en RouterOS) |
| HQ-MON, HQ-GRAFANA y HQ-RADIUS sin configurar | Están por decidir en la fase 6; sus puertos ya están en la VLAN 99 | — |

**Ficheros:** `SW-HQ-SRV1/08_vlan_rstp.sh` y `SW-HQ-SRV2/08_vlan_rstp.sh` (se pegan en la consola), `HQ-DIST1/08_servidores.rsc` y `HQ-DIST2/08_servidores.rsc` (con `push_config.py 08`), y `HQ-SRVs/09_<servidor>.interfaces` (en *Edit config*).

**Pruebas del paso 3.6 (08/12/2026):**
- SW-HQ-SRV1 (`ovs-appctl rstp/show`): raíz con prioridad 4096 (`0x1000`) y la MAC de DIST1; puerto raíz `eth0` (a DIST1). En HQ-DIST2, `ether6` (a SW-HQ-SRV1) es `alternate-port` y no reenvía: el bucle se corta en DIST2, como en los switches de acceso.
- HQ-SRV-STO1 → `10.1.70.1` (pasarela VRRP, TTL 64) y → HQ-SRV-CPU2 `10.1.80.11` (otra VLAN y otro switch, TTL 63). HQ-PC-INV → `10.1.70.10` (TTL 63).
- Fallo encontrado: con `advertise=no` el servidor no tenía ruta IPv6 por defecto (solo `fdce:f6ae:a8d8:1070::/64`), así que no respondía a otras VLAN. Tras anunciar el prefijo: dos rutas `default via fe80::` (una por DIST), ninguna dirección SLAAC y ping IPv6 de HQ-PC-INV a `fdce:f6ae:a8d8:1070::10` correcto.

### Paso 3.7: DHCP centralizado con *relay*

Recomendación del profesor tras la presentación de estado. Sustituye al DHCP de los DIST del paso 3.4.

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Servidor DHCP central y los DIST como *relay* | Así se hace en una empresa: concesiones, rangos y reservas en un solo sitio, que podrá servir también a B1 y B2; los routers solo enrutan. El broadcast del equipo no atraviesa routers: el *relay* lo recoge en la VLAN y lo reenvía en unicast al servidor | DHCP en los DIST (paso 3.4) |
| Dos servidores, HQ-DHCP1 (`10.1.70.20`, SW-HQ-SRV1) y HQ-DHCP2 (`10.1.70.21`, SW-HQ-SRV2), con los rangos repartidos (`.100–.174` y `.175–.250`) | Un único servidor sería un punto único de fallo. Rangos sin solape: nunca dan la misma IP, igual que en el paso 3.4 | Un solo servidor; dos servidores con el mismo rango |
| dnsmasq (imagen `4km3/dnsmasq:2.90-r3-alpine-3.21` de Docker Hub) | Imagen pública de ~5 MB basada en Alpine que GNS3 descarga sola (también en el equipo del profesor); configuración corta; atiende peticiones que llegan por *relay*. Versión fija para que el proyecto use siempre la misma | Kea de ISC (alta disponibilidad con concesiones compartidas, pero sin imagen oficial en Docker Hub y configuración JSON larga); un MikroTik CHR como servidor (más memoria); instalar con `apk add` en un Alpine (en GNS3 no persiste) |
| Configuración de dnsmasq en el *Start command* del nodo (son los argumentos del programa) | Se guarda en el proyecto de GNS3 y sobrevive a los reinicios sin depender de ficheros dentro del contenedor | Fichero de configuración en un directorio persistente |
| Servidores DHCP en la VLAN 70 (servidores) | Al renovar (T1, a los 30 min), el equipo habla directamente con el servidor, sin *relay*: los usuarios deben poder llegar a él. A la VLAN 70 ya tienen que llegar; la 99 (gestión) estará cerrada a los usuarios por el firewall | VLAN 99 |
| Cada DIST reenvía a los dos servidores, con `local-address` = su IP real en la VLAN (`.2` o `.3`) | Si cae un servidor responde el otro; si cae un DIST reenvía el otro. `local-address` es el *giaddr*: el servidor elige el rango por él y le devuelve la respuesta. No se usa la `.1` porque cambia de router con VRRP | Reenviar a un solo servidor; `local-address` automático |
| Se borran servidor, redes y rangos DHCP de los DIST | En RouterOS una interfaz no puede ser a la vez servidor DHCP y *relay* | Mantener los dos |
| Opciones: pasarela `.1` (VRRP) por VLAN, DNS `8.8.8.8`, préstamo 1 h; máscara explícita en cada rango | Las mismas del paso 3.4. La máscara es obligatoria porque las redes de usuarios no son locales para el servidor | — |

**Ficheros:** `HQ-DHCP1/` y `HQ-DHCP2/` (`09_interfaces` en *Edit config* y `10_start_command.txt` en *Configure → Start command*), `SW-HQ-SRV1/10_puerto_dhcp.sh` y `SW-HQ-SRV2/10_puerto_dhcp.sh` (en la consola), y `HQ-DIST1/10_dhcp_relay.rsc` y `HQ-DIST2/10_dhcp_relay.rsc` (con `push_config.py 10`). Plantilla de GNS3 `dnsmasq` (Docker, 1 adaptador, consola telnet). Esta vez cambia la topología, así que se sube también `RAC_Red_HA.gns3`.

**Pruebas del paso 3.7 (08/12/2026):**
- HQ-PC-INV: `10.1.10.237` de HQ-DHCP2 (`10.1.70.21`); HQ-PC-CUR: `10.1.40.199` de HQ-DHCP2. El servidor elige el rango de la VLAN correcta gracias al *giaddr*.
- Redundancia: con HQ-DHCP2 parado, HQ-PC-INV recibe `10.1.10.139` de HQ-DHCP1 (`10.1.70.20`), en su rango `.100–.174`. En la consola de HQ-DHCP1 se ve la petición (`tags: v10`) y las opciones enviadas: pasarela `10.1.10.1`, DNS `8.8.8.8`, préstamo 1 h, T1 30 min y T2 52 min 30 s.
- Cada petición aparece dos veces en el servidor porque la reenvían los dos DIST; el servidor responde a las dos y el equipo se queda con la primera respuesta.
- Fallo de manejo: al copiar el *Start command* desde VS Code con ajuste de línea se copió solo el principio, y dnsmasq arrancó sin rangos (no aparecían las líneas `DHCP, IP range`).

## Sede B2 (solo IPv4)

B2-R1 y B2-R2 hacen a la vez de borde (R1 por ISP1, R2 por ISP2) y de distribución. Mismo esquema que HQ a menor escala, con las VLAN 10, 40, 60 y 99.

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Bridge con RSTP en los dos routers: R1 raíz (`0x1000`), R2 raíz de respaldo (`0x2000`), switches 61440 | Igual que en HQ: dos caminos por switch sin bucles y raíz elegida por nosotros | Dejar la elección de raíz al azar de las MAC |
| El enlace R1–R2 (ether2) es troncal y su red `10.3.255.0/30` pasa a la VLAN 255 | El mismo cable lleva las VLAN (y los anuncios VRRP) y el enlace entre routers | Enlace solo enrutado: VRRP dependería únicamente de los switches |
| Todas las VLAN, también la 255, por todos los troncales | Si falla ether2, R1 y R2 se siguen viendo por los switches. Con 10 puestos, el broadcast de más es despreciable | Llevar a cada switch solo sus VLAN, como en HQ |
| VRRP: R1 maestro en la VLAN 10; R2 en la 40, 60 y 99 | Reparte la carga entre los dos routers y, por tanto, entre los dos ISP | Un solo maestro |
| DHCP en los propios routers, con rangos repartidos (R1 `.100–.174`, R2 `.175–.250`) | La sede da direcciones aunque caiga el túnel o HQ | *Relay* hacia HQ-DHCP1/2: sin túnel, la sede se queda sin DHCP |
| Sin OSPF de momento | Los dos routers están conectados directamente a todas las VLAN. Hará falta con los túneles, para aprender las redes de HQ | — |
| Ficheros con prefijo `b2_` | `push_config.py b2_04` solo afecta a B2; con el prefijo `04` se volvería a aplicar también a HQ | Reutilizar los números de HQ |

**Ficheros:** `SW-B2-ACC1/` y `SW-B2-ACC2/b2_04_vlan_rstp.sh` (en la consola, antes que los routers), `B2-R1/` y `B2-R2/` (`b2_04_vlan_rstp.rsc` y `b2_05_ip_vrrp_dhcp.rsc`, con `push_config.py`) y `B2-PCs/b2_06_interfaces` (en *Edit config*).

**Pruebas (17/12/2026):**
- RSTP: en B2-R2, `ether2` es `root-port` y `ether3`/`ether4` son `alternate-port`. Ping entre routers por la VLAN 255, 3/3.
- VRRP: R1 `RM` en la VLAN 10 y `B` en el resto; R2 al revés.
- DHCP: B2-PC-INV `10.3.10.174` de B2-R1 y B2-PC-CUR `10.3.40.174`. B2-PC-GUEST también recibe dirección. Ping de la VLAN 10 a la 40 correcto (TTL 63).
- Fallo de B2-R1 (Stop en GNS3) con ping de la VLAN 10 a la 40: 4 paquetes perdidos, unos 4 s.
- Arranque: B2-R1 y B2-R2 recuperan el enlace y sus papeles VRRP tras Stop/Start.

**Incidencia: B2-R1 aislado aunque RSTP decía `forwarding`.** Ningún PC recibía IP.
- *Síntomas:* `/interface bridge port monitor` mostraba los puertos reenviando, pero `/interface bridge host print where !local` salía vacío, el ping a B2-R2 fallaba y las cuatro VLAN estaban en `RM` en R1 (dos maestros a la vez).
- *Diagnóstico:* los contadores y la tabla de MAC del switch indicaban que las peticiones DHCP salían hacia R1; `/tool sniffer quick interface=ether3` confirmó que llegaban con su etiqueta de VLAN. El fallo estaba dentro del bridge de R1.
- *Solución:* `/interface bridge set br-b2 vlan-filtering=no` y después `vlan-filtering=yes`.
- *Estado:* apareció tras aplicar la configuración y de nuevo en un arranque (Stop/Start). Después de reiniciar el filtrado no se ha repetido, ni con `/system reboot` ni con Stop/Start. **La causa no está identificada**, así que puede volver a aparecer.
- *Comprobación rápida al abrir el proyecto:* en B2-R1, `/ping 10.3.255.2 count=3`. Si no responde, aplicar la solución. Vale también para B1, que tendrá el mismo esquema.

## Sede B1 (IPv4 + IPv6)

Mismo esquema que B2 (dos routers que hacen de borde y de distribución, RSTP, VRRP, enlace entre ellos por la VLAN 255), con los cinco departamentos y doble pila.

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| DHCP en los propios routers, con rangos repartidos | La sede sigue dando direcciones aunque caigan los túneles. Cierra la duda que quedaba abierta | *Relay* hacia HQ-DHCP1/2 (sin túnel, la sede se queda sin DHCP) |
| R1 maestro VRRP en las VLAN 10, 20 y 30; R2 en la 40, 50, 60 y 99 | Reparte la carga entre los dos routers y entre los dos ISP | Un solo maestro |
| IPv6 como en HQ: usuarios GUA + ULA, invitados solo GUA, gestión solo ULA; RA de los dos routers | Mismo criterio en las dos sedes con IPv6 | — |

**Ficheros:** `SW-B1-ACC1/` y `SW-B1-ACC2/` (`b1_04_vlan_rstp.sh`), `B1-R1/` y `B1-R2/` (`b1_04`, `b1_05`) y `B1-PCs/b1_06_interfaces`.

## Fase 4: perímetro y seguridad

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Cada sede sale a Internet por sus propios ISP, con PAT en el router de borde | El tráfico a Internet de una sucursal no gasta el túnel ni depende de HQ | Sacar todo por HQ (más control, pero HQ sería un punto único de fallo) |
| Ruta por defecto con `check-gateway=ping`; en HQ se anuncia por OSPF solo si está activa (`originate-default=if-installed`) | Si un ISP no responde, su ruta se retira y el tráfico va por el otro borde | Ruta estática sin comprobar (seguiría enviando a un ISP caído) |
| **Firewalls activo/pasivo**: los enlaces de HQ-FW2 tienen coste OSPF 100 | Un firewall con estado tiene que ver la ida y la vuelta de cada conexión. Con reparto de carga (ECMP) la vuelta podía ir por el otro y se descartaba | Activo/activo (exige sincronizar todas las conexiones y, aun así, caminos simétricos) |
| DMZ propia (VLAN 90) colgada de los dos firewalls, con VRRP en IPv4 y en IPv6 | Si atacan la web, el servidor no está en la red interna y la DMZ no puede iniciar conexiones hacia dentro | Servidor web en la VLAN de servidores |
| Web publicada con NAT estático `203.0.113.34`, solo puertos 80 y 443; el 80 redirige a HTTPS | Se expone lo mínimo. La dirección pertenece a un bloque de la empresa, así que se alcanza por los dos ISP | Publicar la dirección de un borde (se pierde al caer ese ISP) |
| La web entrante se marca y se le hace también NAT de origen en el borde | La respuesta vuelve por el mismo borde por el que entró | Dejar que OSPF elija la vuelta (puede salir por el otro borde y perderse la traducción) |
| Los filtros entre VLAN se aplican en los DIST | El tráfico entre departamentos se enruta ahí y no pasa por los firewalls | Llevar todo el tráfico interno a los firewalls (más saltos y más carga) |
| Reglas por destino y sin depender del estado en los DIST | Con VRRP repartido, la ida y la vuelta pueden pasar por DIST distintos | Filtro con estado en los DIST |
| Confianza cero: lo que no se permite se deniega y se registra (`log=yes`) | Deja constancia de cada intento en el syslog central | Permitir por defecto |
| SSH y Winbox de los DIST cerrados en el firewall a todo lo que no sea gestión (24/12) | `/ip service address` rechaza la sesión, pero acepta antes la conexión TCP: el puerto se veía abierto desde los departamentos | Solo `/ip service` |

**Ficheros:** `11_perimetro.rsc` (bordes y sucursales), `11_firewall.rsc` (HQ-FW1/2), `11_acl_vlan.rsc` (HQ-DIST1/2), `11_rutas.rsc` (ISP) y `HQ-SRV-WEB/`.

**Incidencias:**
- *VRRP en la DMZ:* sobre la interfaz física del CHR la MAC virtual no recibía tráfico y el servidor web no encontraba su pasarela. Con VRRP sobre un *bridge* (`br-dmz`), como en los DIST, funciona.
- *IPv6 en la DMZ:* con RA de los dos firewalls, la respuesta podía salir por el que no había visto la conexión. Se usa VRRP también en IPv6, con la pasarela fija `::1`.

## Fase 5: túneles y teletrabajo

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| **WireGuard** entre sedes | Cifrado moderno con muy poca configuración (un par de claves por extremo) e integrado en RouterOS 7 | IPsec/IKEv2 (más parámetros que pueden no coincidir); GRE (no cifra) |
| Un túnel por sucursal **y por ISP** (R1 con HQ-BORDER1, R2 con HQ-BORDER2) | Si cae un ISP, un borde o un router de sucursal, queda el otro túnel | Un solo túnel por sucursal |
| OSPF sobre los túneles | Elige el túnel vivo sin intervención y anuncia solo las redes que hacen falta | Rutas estáticas |
| La VLAN 60 de las sucursales no se anuncia a HQ | Los invitados solo salen a Internet | Anunciarla y filtrar después |
| Ruta fija hacia el extremo del túnel por su ISP | Evita que el propio túnel se encamine por dentro del túnel | — |
| Las claves privadas se generan en cada equipo y no salen de él; `wg_pares.py` solo intercambia las públicas | Ninguna clave privada pasa por el repositorio | Generarlas fuera y copiarlas |
| Teletrabajador con WireGuard contra HQ-BORDER2, limitado a almacenamiento y web | Accede a lo que necesita y a nada más | Darle acceso como si estuviera en la oficina |

**Ficheros:** `12_tuneles.rsc`, `wg_pares.py` y `TELETRAB/09_interfaces`.

**Limitación:** el teletrabajador solo tiene un extremo, HQ-BORDER2. Si cae, hay que cambiar el *endpoint* a mano. Con un segundo túnel hacia HQ-BORDER1 se evitaría.

**Incidencia (24/12):** tras reiniciar, el teletrabajador no tenía túnel. La imagen lo arranca como servicio de OpenRC, que dentro de GNS3 no llega a ejecutarse. Ahora se levanta desde `/etc/network/interfaces` (`post-up`).

## Fase 6: gestión y observabilidad

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| **SNMPv3** con autenticación (SHA1) y cifrado (AES), solo lectura y solo desde la VLAN 99 | Las versiones 1 y 2c envían la comunidad en claro | SNMPv2c |
| **Prometheus + Grafana** con un exportador SNMP | Guarda el histórico, evalúa alertas y Grafana lo enseña en un panel. Todo libre | Zabbix (más pesado: servidor, agente y base de datos) |
| Alertas: router sin respuesta (30 s) e interfaz que se cae | Son los dos fallos que comprometen la redundancia sin que un usuario lo note | — |
| **Syslog central** (syslog-ng) con lo denegado por los firewalls, accesos y errores | Los registros sobreviven aunque se pierda el equipo y se consultan en un solo sitio | Registro local de cada router |
| **RADIUS** (FreeRADIUS) para los administradores, con `admin` local de respaldo | Altas y bajas en un solo sitio. Si RADIUS no responde se puede entrar igual | Usuarios locales en los 12 routers |
| SNMP responde con la loopback (`src-address`) | HQ-DIST1 respondía con la dirección de su interfaz en la VLAN 99 y el exportador descartaba la respuesta | — |
| Regla «gestión → routers» en los firewalls | A HQ-FW2, que es el pasivo, se llega atravesando HQ-FW1, y la política lo denegaba | — |
| Sin descubrimiento de vecinos (MNDP/LLDP) en los routers de borde y sucursales | No se anuncia el modelo ni la versión hacia Internet, y el syslog deja de llenarse de esos paquetes | Valor de fábrica |
| La clave de Grafana se lee de un fichero del nodo | En la variable de entorno quedaba escrita en el `.gns3`, que se sube al repositorio | Variable de entorno |

**Ficheros:** `13_gestion.rsc`, `subir_servicios.py` y las carpetas `HQ-MON/`, `HQ-GRAFANA/`, `HQ-SNMP/`, `HQ-SYSLOG/` y `HQ-RADIUS/`.

**Incidencia: Prometheus y Grafana no arrancaban.** La consola decía `This account is not available`. GNS3 termina el arranque con `su` al usuario de la imagen (`nobody`, `grafana`), que no tiene *shell*. Definir `GNS3_USER=root` no servía, porque GNS3 descarta las variables que empiezan por `GNS3_`. Solución: `SHELL=/bin/sh` en el *environment*. A la imagen de Prometheus le faltaba además `/var/run`, que se añadió como volumen.

**Pruebas (24/12/2026):**
- Prometheus: los 12 routers responden (`up`), las dos reglas de alerta están cargadas y Grafana consulta la fuente de datos sin errores.
- RADIUS: `netadmin` entra en HQ-CORE1 y en B2-R1 (este por el túnel); `/user active print` lo muestra con la marca `R`.
- Syslog: llegan mensajes de routers de HQ, B1 y B2.

## Fase 6b: detección de eventos de seguridad y Wi-Fi de empleados

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| **SIEM ligero**: syslog-ng clasifica cada registro (equipo y tipo de evento) y lo envía a Loki; Grafana lo muestra y avisa | El enunciado pide detectar eventos de seguridad en toda la red. Un fichero de texto no se mira. Reutiliza el Grafana que ya había | Wazuh o Elastic (varios GB de RAM); dejar solo el syslog |
| Tres alertas: aviso del IDS, más de 2 accesos fallidos en 5 min y más de 60 bloqueos en 1 min | Cubren ataque a la web, robo de claves y barrido de puertos | — |
| **IDS Suricata en la DMZ**, con una copia del tráfico (puerto espejo de SW-DMZ) | La web es lo único expuesto a Internet. Fuera del camino: si falla, no corta el servicio | IPS en línea (un punto de fallo más); OPNsense en lugar de los CHR |
| Reglas propias (inyección SQL, lectura de ficheros, escáneres, exceso de conexiones, servidor web entrando en la red interna) | Pocas y explicables. En producción se añadiría el conjunto ET Open | Solo ET Open (miles de reglas y falsos positivos) |
| AP con dos redes: empleados (VLAN 50 en HQ, 10 en B1, 40 en B2) e invitados (VLAN 60) | El enunciado pide conexiones adicionales de trabajadores y de invitados. En un AP real, WPA2/3-Enterprise contra RADIUS daría a cada empleado su VLAN | Solo invitados, como al principio |

**Límites:** el IDS no ve dentro de HTTPS; la radio no se simula.

**Pruebas (24/12/2026), `test_seguridad.py`:** cuatro ataques a la web o desde ella dan cuatro avisos del IDS; el barrido de 10 puertos al borde, 10 bloqueos; también llegan los intentos del invitado, del comercial y del servidor web. Las alertas del IDS y de accesos fallidos se activaron solas. Wi-Fi: 9 de 9 pruebas.

## Fase 7: recuperación ante fallos

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| **BFD** en todos los vecinos OSPF, también en los túneles (300 ms × 4) | Un equipo que se apaga no siempre tira el enlace del vecino: sin BFD hay que esperar los 40 s de OSPF | Bajar los temporizadores de OSPF (más carga y mínimo de unos segundos); BFD más rápido (en máquinas virtuales daría falsas caídas) |
| Tarea `vigila-bridge` en los routers con VLAN | Repara sola el fallo de arranque del *bridge* (abajo) | Repararlo a mano |

**Cómo se mide (`test_fallos.py`):** 5 pings por segundo desde varios equipos; se apaga un router de golpe por la API de GNS3 y se cuenta el mayor hueco. Es el caso peor, porque los vecinos no ven caer el enlace. Resultados completos en `docs/resultados/`.

| Equipo | Peor corte sin BFD | Con BFD | Qué manda en el tiempo que queda |
|---|---|---|---|
| HQ-FW1 | 39,0 s | 1,6 s | BFD (1,2 s) y el recálculo de OSPF. Web: 3,8 s, por VRRP en la DMZ |
| HQ-BORDER1 | 34,6 s | 1,6 s | BFD |
| HQ-DIST1 | 29,4 s | 4,0 s (IPv6: 6,4 s) | VRRP y RSTP. En IPv6, el equipo tiene que descartar la pasarela caída |
| B1-R1 | 31,0 s | 5,0 s | VRRP y RSTP |

HQ-CORE1 (2,6 s) y B2-R1 (4,0 s) solo se midieron con BFD. El reparto de la última columna es una interpretación: no se ha medido por protocolo.

**Incidencia: la sucursal se quedaba aislada al volver su router.** Es la misma que apareció en B2 el 17/12. Se reprodujo en B1 en una prueba de fallo.
- *Diagnóstico:* las tramas de VLAN llegaban a `ether2` (`/tool sniffer`), pero el contador de recepción del *bridge* seguía a cero y lo que enviaba no salía por los puertos. RSTP decía `forwarding` y los dos routers se creían maestros VRRP.
- *Causa:* sin confirmar. Es intermitente: 0 de 8 arranques al intentar repetirlo. Apunta a RouterOS al arrancar o a su combinación con las tarjetas virtuales de QEMU.
- *Primera solución (insuficiente):* mirar cada 10 s si el *bridge* había recibido algo. El 24/12, en la copia importada, fallaron solo los puertos de HQ-DIST1 hacia los conmutadores; el enlace DIST1-DIST2 funcionaba y la tarea no lo vio (17/40 pruebas).
- *Solución actual:* cada 10 s se miden las tramas que salen por cada puerto en 5 s. Averiado: 2-5 en 4 s; sano: 13 o más en 3 s. Con menos de 12 en 5 s se reinicia el filtrado de VLAN y se avisa al syslog. Reiniciarlo a mano recuperó los puertos. La tarea nueva actuó al arrancar B1-R1 y B1-R2; no se sabe si era el fallo o un aviso de más. No detecta el retraso del enlace DIST1-DIST2 (pendiente, ver README).

**Seguimiento del retraso DIST1-DIST2 (26/12, equipo de Manu).** `medir_dist.py` para y arranca toda la red y mide el enlace en cada arranque.
- *Resultado:* 0 de 5 arranques con el fallo. La red quedó estable entre 161 y 189 s después de arrancar: 6/6 vecinos OSPF, 6/6 sesiones BFD, sin pérdidas y con medias de 1-18 ms (1-3 ms en reposo). `vigila-bridge` no actuó.
- *Observación:* con la CPU del GNS3 VM al 100 % (primeros 2,5 minutos) hay pérdidas y retardos altos, que desaparecen al bajar la carga. Es una coincidencia medida, no una causa demostrada del fallo del 24/12.
- *Límites:* cinco arranques no descartan un fallo intermitente, y el del 24/12 salió en otro equipo y en una copia importada. En esta tanda, un retraso de más de 100 ms se contaba como pérdida (corregido después en el script).

**Incidencia: MAC repetida.** En el mismo arranque, HQ-PC-SOP y HQ-AP-WIFI tenían la misma MAC y la misma IP (25-60 % de pérdidas); la MAC saltaba de puerto en `ovs-appctl fdb/show br0` de SW-HQ-ACC2. GNS3 no aplicó la del proyecto; causa sin confirmar. *Solución:* `fijar_mac.py` la fija en el `/etc/network/interfaces` de los 34 contenedores.

## Fase 7b: calidad de servicio

| Decisión | Motivo | Alternativas descartadas |
|---|---|---|
| Cola FQ-CoDel en cada interfaz, a 800 kbps (límite del CHR: 1 Mbps). Con 900 la cola se formaba en el limitador de la licencia y un ping tardaba 5,4 s durante una descarga; con 800, 11 ms | Una descarga llenaba el límite y se perdían los paquetes de BFD: se daban por caídos vecinos sanos | Relajar BFD (volvería a tardar en detectar fallos reales); colas por prioridad (obligan a clasificar) |
| Túneles a 350 kbps | La suma de las sucursales tiene que caber en el enlace de HQ con cada proveedor | 750 kbps (saturaba al proveedor: 10 falsas caídas) |

**Prueba (`test_carga.py`, 25 s, misma carga):** sin QoS, 33 falsas caídas, 96 % de pérdidas y 2.359 ms de retardo para otro usuario; con la configuración final (tres medidas), 0 falsas caídas, 24-40 % y 321-612 ms. Con el primer ajuste (900 y 400 kbps) salió 12 % y 38 ms, pero se atascaba con descargas reales.

**Exportación:** se hace con `exportar.py`. La exportación normal de GNS3 no se podía importar en Windows: el perfil de Firefox tiene nombres de más de 260 caracteres con la ruta. Las imágenes Docker van con versión fija, porque `latest` ya había cambiado.

## Pruebas generales y pendientes

- **Persistencia comprobada (17/11/2026):** tras cerrar y reabrir GNS3, HQ-DIST1 conservaba sus direcciones y sus 6 vecinos OSPF. La configuración se guarda en el disco de cada nodo.
- **Pendiente (seguridad):** los puertos libres de los OVS (sin `tag` ni `trunks`) aceptan todas las VLAN. Aquí no tienen cable; en una red real se desactivarían.
- Añadido `*.gns3.backup` al `.gitignore` (copia que crea GNS3 al guardar).
- **Prueba de fallo completa (08/12/2026):** HQ-DIST1 parado en GNS3 (Stop) con tres pings continuos (uno por segundo) a las loopbacks de HQ-BORDER1:

  | Equipo | Pasarela | Destino | Perdidos | Corte |
  |---|---|---|---|---|
  | HQ-PC-INV (VLAN 10) | DIST1 | `10.1.254.1` | 16 de 54 | ~16 s |
  | HQ-PC-COM (VLAN 20) | DIST1 | `fdce:f6ae:a8d8:10fe::1` | 18 seguidos + 2 más tarde (20 de 53) | ~18 s |
  | HQ-PC-CUR (VLAN 40) | DIST2 | `10.1.254.1` | 5 de 53 | ~5 s |

  - La red se recupera sola en los tres casos. Con DIST1 parado: DIST2 en `RM` en las 9 VLAN (prioridad 100, sigue siendo la suya), DIST2 raíz de RSTP (`root-bridge: yes`, 3 puertos designados) y HQ-CORE1 con una sola ruta a `10.1.10.0/24`, por DIST2 (sin `+`).
  - HQ-PC-CUR pierde 5 s aunque su pasarela no cae: RSTP tenía bloqueado el enlace directo SW-HQ-ACC2 → DIST2 (`alternate`), así que su tráfico iba por ACC2 → DIST1 → DIST2. Los ~5 s son lo que tarda RSTP en desbloquearlo (3 BPDUs perdidos de 2 s). Ese coste lo pagan todas las VLAN.
  - VLAN 10: a los ~5 s de RSTP se suman los ~3 s de VRRP; el resto hasta 16 s no se ha medido por protocolo (no se guardaron los registros). No se llegó a los 40 s del *dead-interval* de OSPF: probablemente el reparto ECMP devolvía este ping por DIST2, pero otras conexiones sí podrían esperar 40 s.
  - IPv6: sin VRRP, el equipo tiene que detectar que DIST1 no responde (NUD) antes de usar DIST2; por eso tarda algo más. El corte posterior de 2 s coincide aproximadamente con la caducidad del RA de DIST1 (30 s); es una hipótesis.
  - *(Repetida el 24/12 con BFD: ver Fase 7.)*
  - **Conclusión:** la alta disponibilidad funciona, pero 16–18 s es mejorable. Pendiente: activar BFD (`03_bfd_opcional.rsc`) y repetir la prueba; si el corte baja, el tiempo era de OSPF, y si no, de RSTP. No se midió la vuelta de DIST1 (*preemption*).
- **Pendiente:** las concesiones de dnsmasq se guardan dentro del contenedor y se pierden al reiniciarlo. No es grave (los equipos renuevan y dnsmasq comprueba con ping que una IP está libre antes de darla), pero queda anotado.
- **Limitación:** Alpine (busybox) no procesa la opción RDNSS del RA; el DNS les llega por DHCPv4. Valorar si hace falta.
