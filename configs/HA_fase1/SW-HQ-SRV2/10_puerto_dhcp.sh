# SW-HQ-SRV2 - Fase 3.7. Pegar en la consola del nodo. eth5 -> HQ-DHCP2 (VLAN 70, acceso)
ovs-vsctl set port eth5 tag=70 other_config:rstp-port-admin-edge=true
