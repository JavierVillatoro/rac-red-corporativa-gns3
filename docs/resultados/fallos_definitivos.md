# Pruebas de fallo (24/12/2026 02:41) con BFD (300 ms x 4) y QoS: configuracion definitiva

| Equipo apagado | Comprobacion | Al apagarlo | Al volver |
|---|---|---|---|
| HQ-FW1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 1.8 s (19 de 118 perdidos) | corte 0.2 s (1 de 377 perdidos) |
| HQ-FW1 | HQ -> web (DMZ) (`HQ-PC-CUR` a `10.1.90.10`) | corte 0.4 s (6 de 59 perdidos) | corte 9.8 s (8 de 229 perdidos) |
| HQ-FW1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 2.0 s (27 de 118 perdidos) | corte 0.4 s (15 de 378 perdidos) |
| HQ-FW1 | teletrabajo -> almacenamiento (`TELETRAB` a `10.1.70.10`) | corte 1.8 s (27 de 118 perdidos) | corte 0.2 s (2 de 377 perdidos) |
| HQ-BORDER1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 1.6 s (9 de 117 perdidos) | corte 3.0 s (18 de 377 perdidos) |
| HQ-BORDER1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 1.6 s (8 de 117 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-BORDER1 | B2 -> computo de HQ (`B2-PC-INV` a `10.1.80.10`) | corte 1.6 s (8 de 117 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-DIST1 | VLAN 10 (pasarela en DIST1) -> borde (`HQ-PC-INV` a `10.1.254.1`) | corte 4.2 s (21 de 118 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-DIST1 | VLAN 40 (pasarela en DIST2) -> almacenamiento (`HQ-PC-CUR` a `10.1.70.10`) | corte 4.4 s (22 de 118 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-DIST1 | VLAN 20 -> borde por IPv6 (`HQ-PC-COM` a `fdce:f6ae:a8d8:10fe::1`) | corte 4.6 s (44 de 118 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-DIST1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 4.0 s (20 de 118 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| HQ-CORE1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 1.4 s (8 de 117 perdidos) | corte 0.2 s (5 de 377 perdidos) |
| HQ-CORE1 | HQ -> web (`HQ-PC-CUR` a `10.1.90.10`) | corte 2.6 s (2 de 69 perdidos) | corte 0.4 s (0 de 234 perdidos) |
| HQ-CORE1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 0.0 s (0 de 117 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| B1-R1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 5.6 s (29 de 118 perdidos) | corte 0.2 s (1 de 377 perdidos) |
| B1-R1 | B1 -> Internet (`B1-PC-CUR` a `8.8.8.8`) | corte 5.2 s (29 de 118 perdidos) | corte 0.2 s (2 de 377 perdidos) |
| B1-R1 | B1 -> almacenamiento de HQ (`B1-PC-VEN` a `10.1.70.10`) | corte 5.0 s (28 de 118 perdidos) | corte 0.2 s (1 de 377 perdidos) |
| B2-R1 | B2 -> computo de HQ (`B2-PC-INV` a `10.1.80.10`) | corte 5.0 s (30 de 119 perdidos) | corte 0.0 s (0 de 377 perdidos) |
| B2-R1 | B2 -> Internet (`B2-PC-CUR` a `8.8.8.8`) | corte 5.0 s (25 de 119 perdidos) | corte 0.2 s (1 de 377 perdidos) |
