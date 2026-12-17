# SW-B1-ACC1 (Open vSwitch) - B1 paso 1. Pegar en la consola del nodo ANTES de b1_04 en los routers.
# eth0 -> B1-R1, eth1 -> B1-R2 (troncales) | eth2 INV, eth3 COM, eth4 VEN, eth5 AP-WIFI (acceso)
ovs-vsctl set bridge br0 rstp_enable=true other_config:rstp-priority=61440
ovs-vsctl set port eth0 trunks=10,20,30,40,50,60,99,255
ovs-vsctl set port eth1 trunks=10,20,30,40,50,60,99,255
ovs-vsctl set port eth2 tag=10 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth3 tag=20 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth4 tag=30 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth5 tag=60 other_config:rstp-port-admin-edge=true
