# SW-HQ-SRV2 - Fase 6: puerto de gestion de HQ-IDS (eth7, VLAN 99). Pegar en la consola del nodo.
ovs-vsctl set port eth7 tag=99 other_config:rstp-port-admin-edge=true
