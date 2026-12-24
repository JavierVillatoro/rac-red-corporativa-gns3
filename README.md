# RAC - Red corporativa (HQ + B1 + B2) en GNS3

Trabajo final de *Redes de Acceso y Corporativas* (grupo Javi / Pepe / Manu): diseño de una red corporativa de tres sedes, simulada en GNS3 con routers MikroTik CHR, y configurada **mediante scripts** (infraestructura como código).

![Topología](topologia_HA.png)

## Estado del trabajo (24/12/2026)

| Fase | Contenido | Estado |
|---|---|---|
| 1 | Direcciones IPv4/IPv6 de los enlaces, loopbacks, WAN con dos ISP | **Hecha y probada**: 49/49 pruebas de ping (08/11) |
| 2 | OSPFv2/OSPFv3 en HQ | **Hecha y probada** (15/11). BFD, en la fase 7 (`14_ha.rsc`) |
| 3 | HQ: VLAN, RSTP, VRRP, DHCP centralizado con *relay*, SLAAC, zona de servidores | **Hecha y probada** (Manu, 17/11-08/12), con prueba de caída de DIST1 y de un servidor DHCP |
| 3b | Sedes: B2 (solo IPv4) y B1 (doble pila) con VLAN, RSTP, VRRP, DHCP local y SLAAC | **Hecha y probada** (B2: Manu, 17/12; B1: 17/12) |
| 4 | Perímetro: PAT con salida por los dos ISP, web pública HTTPS en la DMZ, firewalls activo/pasivo con política entre zonas, filtros entre VLAN en los DIST, firewall en las sedes | **Hecha y probada** (17/12) |
| 5 | Túneles WireGuard HQ-B1 y HQ-B2 (uno por ISP) con OSPF encima; teletrabajador por WireGuard | **Hecha y probada**: 40/40 pruebas de política y servicios (`test_politicas.py`, 24/12) |
| 6 | Gestión: SNMPv3, syslog central, login por RADIUS; Prometheus + Grafana | **Hecha y probada** (24/12): los 12 routers en Prometheus, panel en Grafana, login RADIUS y registros de las tres sedes |
| 6b | SIEM (Loki + panel y alertas en Grafana), IDS (Suricata en la DMZ) y Wi-Fi de empleados | **Hecha y probada** (24/12): los ataques de prueba aparecen en el panel y hacen saltar las alertas |
| 7 | Pruebas completas y de fallo (con y sin BFD) | **Hecha** (24/12): 49/49 de conectividad, 40/40 de política; con BFD los cortes bajan de 29-39 s a menos de 6 s |
| 7b | Calidad de servicio (cola justa por interfaz) y equipo con navegador | **Hecha y probada** (24/12): con la red saturada, 0 falsas caídas de vecinos (33 sin QoS) |
| 8 | Memoria final | **Escrita** (`memoria/memoria.pdf`, 36 páginas); falta revisarla entre todos |

## Qué es la red

- **HQ** (200 puestos): 2 routers de borde, 2 firewalls (CHR), 2 core, 2 distribución multicapa, 3 switches de acceso y 2 de servidores (Open vSwitch), DMZ con el servidor web.
- **B1** (50 puestos) y **B2** (10 puestos): 2 routers cada una (borde + nivel 3) y 2 switches de acceso.
- **Internet simulado**: ISP1 e ISP2 interconectados; cada sede tiene un enlace por proveedor. ISP1 da salida real por el NAT de GNS3. El teletrabajador (`TELETRAB`) cuelga de ISP2.
- 58 nodos (14 CHR, 9 Open vSwitch y contenedores Docker: PCs, servidores, DHCP, web, Prometheus, Grafana, exportador SNMP, syslog, Loki, IDS, RADIUS). **Todo duplicado** salvo los equipos finales.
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
| Gestión (VLAN 99) | Prometheus `.10`, Grafana `.11`, exportador SNMP `.12`, syslog `.13`, Loki `.14`, IDS `.15`, RADIUS `.20` |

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
- Imágenes Docker (las descarga el GNS3 VM al crear o arrancar el nodo): `alpine`, `gns3/openvswitch`, `nginx:alpine`, `4km3/dnsmasq:2.90-r3-alpine-3.21`, `prom/prometheus:v3.16.0`, `prom/snmp-exporter:v0.31.0`, `grafana/grafana:13.3.0`, `freeradius/freeradius-server:3.2.10`, `balabit/syslog-ng:4.13.1`, `grafana/loki:3.5.0`, `jasonish/suricata:7.0.10`, `procustodibus/wireguard`.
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
   | 14 | BFD en los vecinos OSPF (sustituye a `03_bfd_opcional.rsc`) y vigilancia del *bridge* tras arrancar | `python push_config.py 14` |
   | 15 | Puertos de Loki y del IDS, espejo de la DMZ y Wi-Fi de empleados | `15_*.sh` en la consola de SW-HQ-SRV1, SW-HQ-SRV2, SW-DMZ, SW-HQ-ACC2, SW-B1-ACC1 y SW-B2-ACC2; `*-AP/15_interfaces` en cada AP y `HQ-AP/dhcp.sh` en su `/data` |
   | 16 | Equipo con Firefox (HQ-NAVEGADOR) | `SW-HQ-ACC1/16_puerto_navegador.sh` y `HQ-PCs/16_navegador_interfaces` |
   | 17 | Calidad de servicio en los 14 routers | `python push_config.py 17` |
   | servicios | Prometheus, Grafana, SNMP, RADIUS, syslog, Loki, IDS | `python subir_servicios.py` (sube la configuración por la API de GNS3) |

   Revisad que no salga ningún `[ERROR]` en la salida (o en `logs/push_*.txt`). Que un comando se acepte no prueba que funcione: se valida con ping, traceroute y las pruebas.
4. Paneles: `subir_servicios.py` escribe la dirección de cada uno al terminar (`http://<IP del GNS3 VM>:<puerto>`; el puerto es el de la consola del nodo y puede cambiar). También se abren con doble clic en HQ-GRAFANA o HQ-MON. Usuario de Grafana: `admin`, con la clave `GRAFANA_ADMIN_PASS` de `.env`. En el laboratorio, los usuarios que teclea una persona (`admin` en routers y Grafana, `netadmin` por RADIUS) usan la misma clave sencilla; en una red real serían distintas y robustas.
5. Pruebas: `python test_fase1.py` (49 pings entre routers), `python test_politicas.py` (40 pruebas de política desde los equipos), `python test_carga.py` (satura la red y cuenta falsas caídas), `python test_seguridad.py` (ataques inofensivos dentro de la maqueta; comprueba que el SIEM los recoge) y `python test_fallos.py HQ-FW1` (apaga el equipo, mide el corte y lo vuelve a encender). Los informes quedan en `logs/`.
6. Web pública desde `TELETRAB`: `wget --no-check-certificate -O - https://203.0.113.34` (certificado autofirmado).
7. Para apagar: `Control → Stop all nodes`, esperar a que todos estén en rojo, `File → Save project` y entonces salir.

## Estructura

```
RAC_Red_HA/RAC_Red_HA.gns3      proyecto de GNS3 (topología)
configs/HA_fase1/
  <router>/NN_*.rsc             configuración de cada router por fases (01 ... 17, b1_*, b2_*)
  SW-*/*.sh                     configuración de los Open vSwitch (se pega en su consola)
  HQ-*/, B1-PCs/, B2-PCs/, TELETRAB/   red y servicios de los contenedores (plantillas con ${VARIABLE})
  push_config.py                envía un .rsc a los routers por su consola telnet
  wg_pares.py                   empareja los túneles WireGuard (fase 5)
  subir_servicios.py            configura los contenedores de gestión por la API de GNS3 (fase 6)
  test_fase1.py, tests_fase1.json   pruebas automáticas de la fase 1
  test_politicas.py, tests_politicas.json   política de seguridad y servicios, desde los equipos finales
  test_seguridad.py             provoca eventos de seguridad y comprueba que llegan al SIEM
  test_carga.py                 satura la red y cuenta falsas caídas de vecinos
  fijar_mac.py                  fija la MAC de cada contenedor en su fichero de red
  exportar.py                   genera el .gns3project para la entrega
  test_fallos.py                pruebas de fallo: apaga un equipo y mide el corte
  env.ejemplo                   variables de claves (copiar como .env)
docs/capturas/, docs/resultados/   capturas de Grafana y resultados de las pruebas (para la memoria)
docs/decisiones_diseno.md       decisiones, alternativas, pruebas e incidencias (base de la memoria)
memoria/                        memoria final en LaTeX (memoria.tex, cap/, img/)
informe/                        informe antiguo (8/11), sustituido por memoria/
```

## Por dónde vamos (24/12/2026, 04:00)

**La red está completa y exportada, pero queda un problema por investigar antes de entregarla: el retraso entre HQ-DIST1 y HQ-DIST2 (abajo).**

Al importar el `.gns3project` para comprobarlo salieron dos fallos de arranque (17 de 40 pruebas). Los dos arreglos ya están en el proyecto original `RAC_Red_HA` y en el `.gns3project`:

| Fallo | Arreglo | Dónde está |
|---|---|---|
| Algunos puertos del *bridge* de HQ-DIST1 no reenviaban las VLAN. `vigila-bridge` no lo veía porque solo miraba el *bridge* entero | Nueva versión, que mira puerto a puerto | `14_ha.rsc` de los DIST y de los routers de B1 y B2 |
| HQ-PC-SOP y HQ-AP-WIFI arrancaron con la misma MAC (y la misma IP): 25-60 % de pérdidas | Fijar la MAC de los 34 contenedores en su fichero de red | `fijar_mac.py` |

**Comprobación del archivo de entrega** (importado y arrancado de cero): a los 90 s, 30 de 40; a los dos minutos y medio, 40 de 40; después, otra vez 40 de 40 y Prometheus 14 de 14. Hay que esperar unos 5 minutos antes de probar nada. Además, tres rondas apagando de golpe los 6 routers con *bridge*: 40 de 40 en todas.

**Pendiente de investigar: retraso en el enlace DIST1-DIST2 (VLAN 255).**
- *Síntoma:* en ese mismo arranque, los pings entre los dos DIST tardaban 0,5-1 s con el enlace casi vacío. La vecindad OSPFv3 se caía y volvía, y faltaban sesiones BFD. Las 40 pruebas pasan igualmente.
- *Qué lo quitó:* reiniciar a mano el filtrado de VLAN en HQ-DIST1 (ping de 1 ms). `vigila-bridge` no lo detecta: el puerto sí transmite.
- *Causa:* sin confirmar. No se sabe si pasa en todos los arranques ni si ya estaba antes.
- *Cómo verlo:* `/ping 10.1.255.62 count=5 interval=1s` en HQ-DIST1 y `/routing ospf neighbor print` (tienen que salir 6 vecinos en `Full`).

**Dónde está cada cosa**

| Qué | Dónde |
|---|---|
| Memoria (PDF para entregar) | `memoria/memoria.pdf` |
| Memoria (fuente LaTeX) | `memoria/memoria.tex`, capítulos en `memoria/cap/`, imágenes en `memoria/img/` |
| Configuración, scripts y pruebas | `configs/HA_fase1/` |
| Decisiones, resultados y capturas | `docs/` |
| Proyecto para el profesor (`.gns3project`) | Carpeta `Entrega_final`, fuera del repositorio. Lleva las claves dentro: **no subirlo a GitHub**. No entregarlo hasta resolver el retraso DIST1-DIST2 |

| Equipo que se apaga | Peor corte sin BFD | Peor corte, configuración final |
|---|---|---|
| HQ-FW1 | 39,0 s | 2,0 s |
| HQ-BORDER1 | 34,6 s | 1,6 s |
| HQ-DIST1 | 29,4 s | 4,6 s |
| HQ-CORE1 | no medido | 2,6 s |
| B1-R1 | 31,0 s, y la sede quedó aislada al volver | 5,6 s |
| B2-R1 | no medido | 5,0 s |

**Siguiente paso, por orden:**

1. **Investigar el retraso DIST1-DIST2**: arrancar varias veces, medir el ping entre los dos y ver si sale siempre. Si hay que cambiar algo, hacerlo en `RAC_Red_HA`.
2. **Volver a exportar** con `python exportar.py <destino>` (nodos parados), **no** con el menú de GNS3. Importarlo, arrancarlo de cero, esperar 5 minutos y repetir las 40 pruebas y el ping entre los DIST.
3. **Repetir las pruebas de fallo** (`test_fallos.py`): los tiempos de la tabla son de antes de la nueva `vigila-bridge` y del QoS a 800/350 kbps. Repetir también conectividad (`test_fase1.py`), SIEM (`test_seguridad.py`) y carga (`test_carga.py`).
4. **Revisar la memoria entre todos** (`memoria/memoria.pdf`), abrir los enlaces de los precios del presupuesto y decidir si se pone la participación de cada miembro, que la pide el enunciado. Se compila con pdfLaTeX (tres pasadas).
5. **Entrega (8 de enero)**: `memoria.pdf` y `RAC_Red_HA.gns3project`. Cómo abrirlo está en el anexo A de la memoria.
6. Con calma: afinar el QoS de los túneles. Con la red inundada aguanta sin falsas caídas, pero con 321-612 ms de retardo entre sedes.

**Límites conocidos (para justificarlos en la memoria):** GNS3 no simula la radio, así que cada AP es un contenedor que hace de cliente en sus dos redes; el IDS no ve lo que va dentro de HTTPS y solo vigila la DMZ (el resto lo cubren los registros de los firewalls y de los DIST); la licencia del CHR no permite medir rendimiento.

**Aviso para el compañero:** la configuración nueva vive en los discos de los nodos del GNS3 VM de Javi. Para tenerla en otro equipo hay que aplicar los scripts (tabla de *Puesta en marcha*) o importar el proyecto portable. El fichero `.env` tampoco está en el repositorio: hay que pedírselo o crear uno propio.

**La clave anterior de Grafana quedó publicada** en un commit antiguo (dentro del `.gns3`). Ya está cambiada y no se usa en ningún otro sitio.

## Incidencias resueltas (17/12 y 24/12)

- **VRRP sobre una interfaz física del CHR**: la MAC virtual no recibía tráfico (el servidor web no conseguía la pasarela por ARP). Solución: VRRP sobre un *bridge* (`br-dmz`), como en los DIST.
- **HQ-SRV-STO1 no arrancaba**: tenía por error, en su *Start command*, los argumentos de dnsmasq. Borrado.
- **GNS3 vuelve a copiar los ficheros de la imagen en los volúmenes al arrancar** (machacaba `default.conf` de nginx): la configuración de la web va en una carpeta propia (`/etc/nginx/empresa`).
- **Prometheus y Grafana no arrancaban** (`This account is not available`): GNS3 arranca el servicio con `su` a un usuario sin *shell*. Solución: `SHELL=/bin/sh` en el *environment* (GNS3 ignora las variables `GNS3_*`).
- **El túnel del teletrabajador no volvía tras un reinicio**: ahora se levanta desde `/etc/network/interfaces`.
- **HQ-FW2 y HQ-DIST1 no salían en Prometheus**: faltaba permitir «gestión → routers» en los firewalls y fijar la loopback como origen de SNMP.
- **Una sucursal se quedaba aislada al arrancar su router** (B2 el 17/12, B1 el 24/12): el *bridge* no reenviaba tramas de VLAN aunque RSTP dijera `forwarding`. Es intermitente (0 de 8 arranques al intentar repetirlo) y la causa interna no se conoce. `14_ha.rsc` instala una tarea (`vigila-bridge`) que lo busca cada 10 s, reinicia el filtrado de VLAN y lo apunta en el syslog. El 24/12 le pasó también a HQ-DIST1, pero solo en algunos puertos, y la tarea se cambió para mirarlos uno a uno.
- **Dos equipos con la misma MAC** (24/12, en la copia importada): GNS3 no aplicó la suya a HQ-PC-SOP ni a HQ-AP-WIFI; no se sabe por qué. Solución: `fijar_mac.py`.
- **Una descarga tumbaba la red**: llenaba el límite de 1 Mbps del CHR, se perdían los paquetes de BFD y se daban por caídos vecinos sanos. Solución: `17_qos.rsc`.
- **Los invitados de HQ no abrían la web de la empresa**: la regla que los aísla incluía la DMZ. Permitida en `11_acl_vlan.rsc`, ida y vuelta.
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
