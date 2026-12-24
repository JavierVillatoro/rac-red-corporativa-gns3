# SW-HQ-SRV1 - Fase 6: puerto de HQ-LOKI (eth8, VLAN 99). Pegar en la consola del nodo.
ovs-vsctl set port eth8 tag=99 other_config:rstp-port-admin-edge=true
