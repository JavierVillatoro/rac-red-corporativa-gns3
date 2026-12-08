# SW-HQ-SRV1 (Open vSwitch) - Fase 3.6. Pegar en la consola del nodo (bash) ANTES del 08 de los DIST.
# eth0 -> HQ-DIST1 ether6, eth1 -> HQ-DIST2 ether6 (troncales) | eth2 STO1, eth3 CPU1, eth4 MON, eth5 GRAFANA (acceso)
ovs-vsctl set bridge br0 rstp_enable=true other_config:rstp-priority=61440
ovs-vsctl set port eth0 trunks=70,80,99
ovs-vsctl set port eth1 trunks=70,80,99
ovs-vsctl set port eth2 tag=70 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth3 tag=80 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth4 tag=99 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth5 tag=99 other_config:rstp-port-admin-edge=true
