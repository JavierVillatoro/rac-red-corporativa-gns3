# Pruebas de fallo (24/12/2026 01:39) sin BFD (OSPF por defecto: hello 10 s, dead 40 s)

| Equipo apagado | Comprobacion | Al apagarlo | Al volver |
|---|---|---|---|
| HQ-FW1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 38.6 s (195 de 276 perdidos) | corte 0.4 s (2 de 417 perdidos) |
| HQ-FW1 | HQ -> web (DMZ) (`HQ-PC-CUR` a `10.1.90.10`) | corte 39.0 s (34 de 89 perdidos) | corte 2.8 s (2 de 282 perdidos) |
| HQ-FW1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 38.6 s (193 de 276 perdidos) | corte 0.4 s (2 de 417 perdidos) |
| HQ-FW1 | teletrabajo -> almacenamiento (`TELETRAB` a `10.1.70.10`) | corte 38.6 s (193 de 276 perdidos) | corte 0.4 s (2 de 417 perdidos) |
| HQ-DIST1 | VLAN 10 (pasarela en DIST1) -> borde (`HQ-PC-INV` a `10.1.254.1`) | corte 3.8 s (20 de 277 perdidos) | corte 0.0 s (0 de 416 perdidos) |
| HQ-DIST1 | VLAN 40 (pasarela en DIST2) -> almacenamiento (`HQ-PC-CUR` a `10.1.70.10`) | corte 4.0 s (20 de 277 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| HQ-DIST1 | VLAN 20 -> borde por IPv6 (`HQ-PC-COM` a `fdce:f6ae:a8d8:10fe::1`) | corte 6.4 s (61 de 277 perdidos) | corte 0.0 s (0 de 416 perdidos) |
| HQ-DIST1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 29.4 s (147 de 277 perdidos) | corte 0.0 s (0 de 416 perdidos) |
| HQ-BORDER1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 0.0 s (0 de 278 perdidos) | corte 0.6 s (0 de 417 perdidos) |
| HQ-BORDER1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 34.6 s (173 de 278 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| HQ-BORDER1 | B2 -> computo de HQ (`B2-PC-INV` a `10.1.80.10`) | corte 34.6 s (173 de 278 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| B1-R1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 3.8 s (21 de 278 perdidos) | NO SE RECUPERA (sin respuesta los ultimos 73 s) |
| B1-R1 | B1 -> Internet (`B1-PC-CUR` a `8.8.8.8`) | corte 4.4 s (22 de 278 perdidos) | NO SE RECUPERA (sin respuesta los ultimos 73 s) |
| B1-R1 | B1 -> almacenamiento de HQ (`B1-PC-VEN` a `10.1.70.10`) | corte 31.0 s (155 de 278 perdidos) | NO SE RECUPERA (sin respuesta los ultimos 73 s) |
