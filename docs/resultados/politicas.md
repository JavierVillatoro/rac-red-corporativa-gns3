# Pruebas de politica (24/12/2026 02:53)

40 de 40 correctas

| Prueba | Orden | Esperado | Resultado | |
|---|---|---|---|---|
| Investigacion (HQ) -> computo | `ping 10.1.80.10` | funciona | funciona | OK |
| Soporte (HQ) -> computo | `ping 10.1.80.10` | funciona | funciona | OK |
| Comercial (HQ) -> computo | `ping 10.1.80.10` | bloqueado | bloqueado | OK |
| Comercial (HQ) -> computo por IPv6 | `ping fdce:f6ae:a8d8:1080::10` | bloqueado | bloqueado | OK |
| Investigacion (HQ) -> computo por IPv6 | `ping fdce:f6ae:a8d8:1080::10` | funciona | funciona | OK |
| Comercial (HQ) -> almacenamiento | `ping 10.1.70.10` | funciona | funciona | OK |
| Ventas (HQ) -> gestion | `ping 10.1.99.10` | bloqueado | bloqueado | OK |
| Ventas (HQ) -> SSH del router | `ssh 10.1.10.1` | bloqueado | bloqueado | OK |
| Cursos (HQ) -> Internet | `ping 8.8.8.8` | funciona | funciona | OK |
| Cursos (HQ) -> web de la empresa | `web https://10.1.90.10` | funciona | funciona | OK |
| Invitado (HQ) -> Internet | `ping 8.8.8.8` | funciona | funciona | OK |
| Invitado (HQ) -> almacenamiento | `ping 10.1.70.10` | bloqueado | bloqueado | OK |
| Invitado (HQ) -> router interno | `ping 10.1.254.11` | bloqueado | bloqueado | OK |
| Invitado (HQ) -> web de la empresa | `web https://10.1.90.10` | funciona | funciona | OK |
| Investigacion (B1) -> computo de HQ por el tunel | `ping 10.1.80.10` | funciona | funciona | OK |
| Investigacion (B1) -> almacenamiento de HQ por IPv6 | `ping fdce:f6ae:a8d8:1070::10` | funciona | funciona | OK |
| Comercial (B1) -> computo de HQ | `ping 10.1.80.10` | bloqueado | bloqueado | OK |
| Ventas (B1) -> almacenamiento de HQ | `ping 10.1.70.10` | funciona | funciona | OK |
| Invitado (B1) -> almacenamiento de HQ | `ping 10.1.70.10` | bloqueado | bloqueado | OK |
| Invitado (B1) -> Internet | `ping 8.8.8.8` | funciona | funciona | OK |
| Investigacion (B2) -> computo de HQ por el tunel | `ping 10.1.80.10` | funciona | funciona | OK |
| Cursos (B2) -> computo de HQ | `ping 10.1.80.10` | bloqueado | bloqueado | OK |
| Cursos (B2) -> almacenamiento de HQ | `ping 10.1.70.10` | funciona | funciona | OK |
| Invitado (B2) -> almacenamiento de HQ | `ping 10.1.70.10` | bloqueado | bloqueado | OK |
| Invitado (B2) -> Internet | `ping 8.8.8.8` | funciona | funciona | OK |
| Internet -> web publica (HTTPS) | `web https://203.0.113.34` | funciona | funciona | OK |
| Internet -> web publica (HTTP redirige a HTTPS) | `web http://203.0.113.34` | funciona | funciona | OK |
| Internet -> SSH por la IP publica | `ssh 203.0.113.34` | bloqueado | bloqueado | OK |
| Teletrabajador -> almacenamiento por WireGuard | `ping 10.1.70.10` | funciona | funciona | OK |
| Teletrabajador -> computo | `ping 10.1.80.10` | bloqueado | bloqueado | OK |
| DMZ -> red interna | `ping 10.1.70.10` | bloqueado | bloqueado | OK |
| Wi-Fi de empleados (HQ) -> almacenamiento | `ping -I emp 10.1.70.10` | funciona | funciona | OK |
| Wi-Fi de invitados (HQ) -> Internet | `ping -I inv 8.8.8.8` | funciona | funciona | OK |
| Wi-Fi de invitados (HQ) -> almacenamiento | `ping -I inv 10.1.70.10` | bloqueado | bloqueado | OK |
| Wi-Fi de empleados (B1) -> almacenamiento | `ping -I emp 10.1.70.10` | funciona | funciona | OK |
| Wi-Fi de invitados (B1) -> Internet | `ping -I inv 8.8.8.8` | funciona | funciona | OK |
| Wi-Fi de invitados (B1) -> almacenamiento | `ping -I inv 10.1.70.10` | bloqueado | bloqueado | OK |
| Wi-Fi de empleados (B2) -> almacenamiento | `ping -I emp 10.1.70.10` | funciona | funciona | OK |
| Wi-Fi de invitados (B2) -> Internet | `ping -I inv 8.8.8.8` | funciona | funciona | OK |
| Wi-Fi de invitados (B2) -> almacenamiento | `ping -I inv 10.1.70.10` | bloqueado | bloqueado | OK |
