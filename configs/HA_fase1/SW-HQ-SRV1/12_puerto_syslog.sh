# SW-HQ-SRV1 - Fase 6. Pegar en la consola del nodo. eth7 -> HQ-SYSLOG (VLAN 99, acceso)
ovs-vsctl set port eth7 tag=99 other_config:rstp-port-admin-edge=true
