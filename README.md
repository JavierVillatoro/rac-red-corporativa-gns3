# RAC - Red corporativa (HQ + B1 + B2) en GNS3

Trabajo final de *Redes de Acceso y Corporativas* (grupo Javi / Pepe / Manu): diseño de una red corporativa de tres sedes, simulada en GNS3 con routers MikroTik CHR, y configurada **mediante scripts** (infraestructura como código).

![Topología](topologia_HA.png)

## Estado del trabajo (17/12/2026)

| Fase | Contenido | Estado |
|---|---|---|
| 1 | Direcciones IPv4/IPv6 de los enlaces, loopbacks, WAN con dos ISP | **Hecha y probada**: 49/49 pruebas de ping (08/11) |
| 2 | OSPFv2/OSPFv3 en HQ (+ BFD opcional) | **Hecha y probada** (15/11). BFD (`03_bfd_opcional.rsc`) sin probar |
| 3 | HQ: VLAN, RSTP, VRRP, DHCP centralizado con *relay*, SLAAC, zona de servidores | **Hecha y probada** (Manu, 17/11-08/12), con prueba de caída de DIST1 y de un servidor DHCP |
| 3b | Sedes: B2 (solo IPv4) y B1 (doble pila) con VLAN, RSTP, VRRP, DHCP local y SLAAC | **Hecha y probada** (B2: Manu, 17/12; B1: 17/12) |
| 4 | Perímetro: PAT con salida por los dos ISP, web pública HTTPS en la DMZ, firewalls activo/pasivo con política entre zonas, filtros entre VLAN en los DIST, firewall en las sedes | **Hecha y probada** (17/12) |
| 5 | Túneles WireGuard HQ-B1 y HQ-B2 (uno por ISP) con OSPF encima; teletrabajador por WireGuard | **Hecha y probada** (17/12): 16/16 pruebas de política correctas |
| 6 | Gestión: SNMPv3, syslog central, login por RADIUS; Prometheus + Grafana | **A medias**: configurado en los 12 routers y en los contenedores; el exportador SNMP responde, pero **Prometheus y Grafana aún no arrancan** (ver Pendiente) |
| 7 | Pruebas completas y de fallo, cálculo de disponibilidad, memoria final | Pendiente |

## Qué es la red

- **HQ** (200 puestos): 2 routers de borde, 2 firewalls (CHR), 2 core, 2 distribución multicapa, 3 switches de acceso y 2 de servidores (Open vSwitch), DMZ con el servidor web.
- **B1** (50 puestos) y **B2** (10 puestos): 2 routers cada una (borde + nivel 3) y 2 switches de acceso.
- **Internet simulado**: ISP1 e ISP2 interconectados; cada sede tiene un enlace por proveedor. ISP1 da salida real por el NAT de GNS3. El teletrabajador (`TELETRAB`) cuelga de ISP2.
- 55 nodos (14 CHR, 9 Open vSwitch y contenedores Docker: PCs, servidores, DHCP, web, Prometheus, Grafana, exportador SNMP, syslog, RADIUS). **Todo duplicado** salvo los equipos finales.
- **Objetivo de disponibilidad 0,999** (≈ 8,76 h/año de caída). Es un objetivo **nuestro**; se contrastará con las pruebas de fallo de la fase 7.

### Direccionamiento

| Elemento | Plan |
|---|---|
| HQ / B1 / B2 | `10.1.0.0/16` / `10.2.0.0/16` / `10.3.0.0/16`. Tercer octeto = VLAN. En cada VLAN: `.1` pasarela virtual (VRRP), `.2` y `.3` los dos routers |
| IPv6 | GUA `2001:db8:1::/48` (HQ) y `2001:db8:2::/48` (B1); ULA `fdce:f6ae:a8d8::/48`. B2 solo IPv4 |
| VLAN | 10 Investigación, 20 Comercial, 30 Ventas, 40 Cursos, 50 Soporte, 60 Invitados, 70 Almacenamiento, 80 Cómputo, 90 DMZ, 99 Gestión, 255 tránsito |
| Loopbacks | `10.1.254.N`, `10.2.254.N`, `10.3.254.N` (ULA `...:10fe::N`, `...:20fe::N`) |
| WAN | `203.0.113.0/24` y `2001:db8:ffff::/48` (rangos de documentación) |
| Web pública | `203.0.113.34` (NAT estático a `10.1.90.10`) y `2001:db8:1:90::10` |
| Túneles | HQ-B1 `10.255.1.0/30` y `.4/30` (IPv6 `fdce:f6ae:a8d8:ff01::/127` y `::2/127`); HQ-B2 `10.255.2.0/30` y `.4/30`; teletrabajo `10.255.100.0/24` |
| Gestión (VLAN 99) | Prometheus `.10`, Grafana `.11`, exportador SNMP `.12`, syslog `.13`, RADIUS `.20` |

### Política de seguridad (aplicada)

- **Invitados**: solo Internet (ni red interna ni otras sedes).
- **Cómputo (VLAN 80)**: solo Investigación y Soporte (de las tres sedes) y gestión.
- **Gestión (VLAN 99)**: solo desde la propia VLAN y desde los routers (SNMP, syslog, RADIUS).
- **Almacenamiento (VLAN 70)**: empleados, gestión y teletrabajadores.
- **Internet → HQ**: solo la web (80, que redirige a 443). **DMZ → interno**: denegado.
- **Teletrabajo**: solo almacenamiento y web. Todo lo denegado se registra (`log=yes`) y se envía al syslog central.
- Routers: SNMPv3 con autenticación y cifrado, SSH/Winbox solo desde la VLAN 99, Telnet/FTP/web desactivados, login de administradores contra RADIUS (con `admin` local de respaldo).

## Requisitos

- **GNS3 2.2.x** (GUI) y **GNS3 VM** en VMware, con virtualización anidada/KVM. Recomendado: **8 GB de RAM y 4 vCPU**.
- **Imagen de MikroTik CHR 7.22.1** (`chr-7.22.1.img`): **no está en el repositorio**. Se descarga de <https://mikrotik.com/download> y se importa con `File → Import appliance → mikrotik-chr.gns3a`.
- Imágenes Docker (las descarga el GNS3 VM al crear o arrancar el nodo): `alpine`, `gns3/openvswitch`, `nginx:alpine`, `4km3/dnsmasq:2.90-r3-alpine-3.21`, `prom/prometheus`, `prom/snmp-exporter`, `grafana/grafana`, `freeradius/freeradius-server`, `balabit/syslog-ng`, `procustodibus/wireguard`.
- **Python 3.8+** (solo biblioteca estándar) y **git**.
- Licencia gratuita del CHR: **1 Mbps por interfaz**. Sirve para conectividad y recuperación, **no** para medir rendimiento.

## Puesta en marcha

1. Clona el repositorio, abre GNS3 y `File → Open project` → `RAC_Red_HA/RAC_Red_HA.gns3`. Arranca todos los nodos y espera 2-3 minutos.
2. Copia `configs/HA_fase1/env.ejemplo` como `configs/HA_fase1/.env` y pon claves propias (SNMPv3, RADIUS, Grafana). `.env` **no se sube** (`.gitignore`); `push_config.py` sustituye `${VARIABLE}` en los `.rsc` y no escribe las claves en los logs.
3. En `configs/HA_fase1`, por orden (contraseña de `admin` por teclado o `RAC_PASS`; IP del GNS3 VM con `--host` o `GNS3_HOST`):

   | Paso | Qué | Cómo |
   |---|---|---|
   | 01-02 | Direcciones y OSPF de HQ | `python push_config.py 01`, `python push_config.py 02` |
   | 04-10 | HQ: VLAN, RSTP, VRRP, DHCP/SLAAC, servidores, *relay* | scripts `.sh` de los OVS en su consola **antes**; luego `push_config.py 04`, `05`, `06`, `07`, `08`, `10` |
   | b2 / b1 | Sedes | OVS (`b2_04` / `b1_04` `.sh`), luego `push_config.py b2_04`, `b2_05`, `b1_04`, `b1_05` |
   | interfaces | Red de los contenedores | `*_interfaces` de cada carpeta en *Edit config* del nodo |
   | 11 | Perímetro (NAT, firewalls, DMZ, ACL, sedes) | `python push_config.py 11` |
   | 12 | Túneles WireGuard | `python push_config.py 12` y después `python wg_pares.py` (empareja las claves públicas; las privadas no salen de cada equipo) |
   | 13 | Gestión (SNMPv3, syslog, RADIUS) | `python push_config.py 13` |
   | servicios | Prometheus, Grafana, SNMP, RADIUS, syslog | `python subir_servicios.py` (sube la configuración por la API de GNS3) |

   Revisad que no salga ningún `[ERROR]` en la salida (o en `logs/push_*.txt`). Que un comando se acepte no prueba que funcione: se valida con ping, traceroute y las pruebas.
4. Web pública desde `TELETRAB`: `wget --no-check-certificate -O - https://203.0.113.34` (certificado autofirmado).
5. Para apagar: `Control → Stop all nodes`, esperar a que todos estén en rojo, `File → Save project` y entonces salir.

## Estructura

```
RAC_Red_HA/RAC_Red_HA.gns3      proyecto de GNS3 (topología)
configs/HA_fase1/
  <router>/NN_*.rsc             configuración de cada router por fases (01 ... 13, b1_*, b2_*)
  SW-*/*.sh                     configuración de los Open vSwitch (se pega en su consola)
  HQ-*/, B1-PCs/, B2-PCs/, TELETRAB/   red y servicios de los contenedores (plantillas con ${VARIABLE})
  push_config.py                envía un .rsc a los routers por su consola telnet
  wg_pares.py                   empareja los túneles WireGuard (fase 5)
  subir_servicios.py            configura los contenedores de gestión por la API de GNS3 (fase 6)
  test_fase1.py, tests_fase1.json   pruebas automáticas de la fase 1
  env.ejemplo                   variables de claves (copiar como .env)
docs/decisiones_diseno.md       decisiones, alternativas, pruebas e incidencias (base de la memoria)
informe/                        fuentes LaTeX del informe
```

## Pendiente

1. **Prometheus (HQ-MON) y Grafana (HQ-GRAFANA) no arrancan todavía.** Corregido ya: a la imagen de Prometheus le faltaba `/var/run` (GNS3 no podía configurar su red) y el arranque de GNS3 cambiaba a usuarios sin shell (`GNS3_USER=root` en el *environment*). Aun así las consolas web (`http://<IP del GNS3 VM>:5005` y `:5006`) no responden: hay que depurarlo. El exportador SNMP (`10.1.99.12:9116`) sí responde.
2. Comprobar RADIUS (login con `netadmin`) y la llegada de logs al syslog (`/var/log/messages` de HQ-SYSLOG).
3. Pruebas completas y de fallo: activar BFD y medir la recuperación parando HQ-FW1, HQ-BORDER1, HQ-DIST1 y B1-R1; cálculo de disponibilidad.
4. Retoques visuales del proyecto GNS3 (etiquetas de los enlaces, separar los recuadros de las sedes).
5. Actualizar `docs/decisiones_diseno.md` con las decisiones e incidencias de las fases 4-6 y redactar la memoria final.

## Incidencias resueltas el 17/12

- **VRRP sobre una interfaz física del CHR**: la MAC virtual no recibía tráfico (el servidor web no conseguía la pasarela por ARP). Solución: VRRP sobre un *bridge* (`br-dmz`), como en los DIST.
- **HQ-SRV-STO1 no arrancaba**: tenía por error, en su *Start command*, los argumentos de dnsmasq. Borrado.
- **GNS3 vuelve a copiar los ficheros de la imagen en los volúmenes al arrancar** (machacaba `default.conf` de nginx): la configuración de la web va en una carpeta propia (`/etc/nginx/empresa`).
- **IPv6 en la DMZ**: con RA de los dos firewalls, la respuesta podía salir por el que no había visto la conexión. Solución: VRRP también en IPv6 (pasarela fija `::1`).

## Reglas para trabajar en equipo

- `git pull` antes de empezar y `git push` al terminar. Mensajes de commit que digan **qué** se hizo.
- **Una sola persona edita el `.gns3`** a la vez: GNS3 lo reescribe entero. Quien lo cambie, lo avisa por el grupo.
- Los cambios de configuración van en los ficheros del repositorio, **no** solo dentro del equipo: los discos de los nodos viven en el GNS3 VM de cada uno y **no** están en el repositorio.
- **Nunca** subir contraseñas, ni `.env`, ni claves privadas, ni el enunciado, ni trabajos de otros grupos (el `.gitignore` ya excluye lo conocido).

## Referencias

- Gill, Jain, Nagappan. *Understanding Network Failures in Data Centers*. SIGCOMM 2011: <https://people.cs.umass.edu/~phillipa/papers/comm235-gill.pdf>
- Turner, Levchenko, Snoeren, Savage. *California Fault Lines*. SIGCOMM 2010: <https://people.cs.umass.edu/~phillipa/CSE390/calfault.pdf>
- Manual de MikroTik RouterOS (firewall, VRRP, WireGuard, SNMP): <https://help.mikrotik.com/docs/>
- Temario *Diseño de Redes* (DDR), Tema 2: topología, redundancia, disponibilidad.
