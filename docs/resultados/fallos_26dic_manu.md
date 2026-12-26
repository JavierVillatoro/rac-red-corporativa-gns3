# Pruebas de fallo (26/12/2026, 19:16-19:30), repetidas en el equipo de Manu

Red reconstruida desde los scripts del repositorio, con la configuracion final: BFD (300 ms x 4), QoS a 800/350 kbps y `vigila-bridge` por puerto. Una sola medida por equipo.

| Equipo apagado | Comprobacion | Al apagarlo | Al volver |
|---|---|---|---|
| HQ-FW1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 1.4 s (8 de 144 perdidos) | corte 0.8 s (4 de 417 perdidos) |
| HQ-FW1 | HQ -> web (DMZ) (`HQ-PC-CUR` a `10.1.90.10`) | corte 3.8 s (3 de 91 perdidos) | corte 13.4 s (11 de 259 perdidos) |
| HQ-FW1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 1.4 s (7 de 144 perdidos) | corte 1.0 s (5 de 417 perdidos) |
| HQ-FW1 | teletrabajo -> almacenamiento (`TELETRAB` a `10.1.70.10`) | corte 1.4 s (7 de 144 perdidos) | corte 1.0 s (5 de 417 perdidos) |
| HQ-BORDER1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 0.0 s (0 de 143 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| HQ-BORDER1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 1.4 s (7 de 143 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| HQ-BORDER1 | B2 -> computo de HQ (`B2-PC-INV` a `10.1.80.10`) | corte 1.4 s (7 de 143 perdidos) | corte 0.0 s (0 de 417 perdidos) |
| HQ-DIST1 | VLAN 10 (pasarela en DIST1) -> borde (`HQ-PC-INV` a `10.1.254.1`) | corte 5.0 s (30 de 142 perdidos) | corte 0.4 s (18 de 418 perdidos) |
| HQ-DIST1 | VLAN 40 (pasarela en DIST2) -> almacenamiento (`HQ-PC-CUR` a `10.1.70.10`) | corte 5.2 s (26 de 142 perdidos) | corte 0.0 s (1 de 418 perdidos) |
| HQ-DIST1 | VLAN 20 -> borde por IPv6 (`HQ-PC-COM` a `fdce:f6ae:a8d8:10fe::1`) | corte 5.0 s (43 de 142 perdidos) | corte 0.2 s (13 de 417 perdidos) |
| HQ-DIST1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 5.2 s (35 de 142 perdidos) | corte 0.6 s (16 de 417 perdidos) |
| HQ-CORE1 | HQ -> Internet (`HQ-PC-INV` a `8.8.8.8`) | corte 0.0 s (0 de 143 perdidos) | corte 0.0 s (0 de 416 perdidos) |
| HQ-CORE1 | HQ -> web (`HQ-PC-CUR` a `10.1.90.10`) | corte 2.6 s (2 de 87 perdidos) | corte 0.2 s (0 de 291 perdidos) |
| HQ-CORE1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 1.6 s (9 de 143 perdidos) | corte 0.8 s (4 de 416 perdidos) |
| B1-R1 | B1 -> computo de HQ (`B1-PC-INV` a `10.1.80.10`) | corte 3.6 s (18 de 144 perdidos) | corte 8.8 s (44 de 416 perdidos) |
| B1-R1 | B1 -> Internet (`B1-PC-CUR` a `8.8.8.8`) | corte 3.8 s (20 de 144 perdidos) | corte 0.0 s (1 de 417 perdidos) |
| B1-R1 | B1 -> almacenamiento de HQ (`B1-PC-VEN` a `10.1.70.10`) | corte 3.6 s (18 de 144 perdidos) | corte 8.2 s (42 de 417 perdidos) |
| B2-R1 | B2 -> computo de HQ (`B2-PC-INV` a `10.1.80.10`) | corte 4.6 s (23 de 144 perdidos) | corte 3.8 s (19 de 418 perdidos) |
| B2-R1 | B2 -> Internet (`B2-PC-CUR` a `8.8.8.8`) | corte 4.6 s (24 de 144 perdidos) | corte 0.0 s (0 de 418 perdidos) |

**Lectura:**
- Al apagar un equipo, el peor corte es de 5,2 s (HQ-DIST1). El 24/12 fue de 5,6 s (B1-R1).
- Al volver, tres casos cortan varios segundos: la web con HQ-FW1 (13,4 s; 9,8 s el 24/12), B1-R1 (8,8 s) y B2-R1 (3,8 s). El 24/12, B1-R1 y B2-R1 no pasaban de 0,2 s.
- Hipotesis, sin comprobar: el router que vuelve recupera el papel de maestro VRRP antes de tener listas sus rutas OSPF.
