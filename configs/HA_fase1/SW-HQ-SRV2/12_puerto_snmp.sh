# SW-HQ-SRV2 - Fase 6. Pegar en la consola del nodo. eth6 -> HQ-SNMP (VLAN 99, acceso)
ovs-vsctl set port eth6 tag=99 other_config:rstp-port-admin-edge=true
