# SW-HQ-SRV1 - Fase 3.7. Pegar en la consola del nodo. eth6 -> HQ-DHCP1 (VLAN 70, acceso)
ovs-vsctl set port eth6 tag=70 other_config:rstp-port-admin-edge=true
