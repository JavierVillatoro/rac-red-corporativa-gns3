# SW-B2-ACC2 (Open vSwitch) - B2 paso 1. Pegar en la consola del nodo ANTES de b2_04 en los routers.
# eth0 -> B2-R1, eth1 -> B2-R2 (troncales) | eth2 GUEST, eth3 AP-WIFI (acceso)
ovs-vsctl set bridge br0 rstp_enable=true other_config:rstp-priority=61440
ovs-vsctl set port eth0 trunks=10,40,60,99,255
ovs-vsctl set port eth1 trunks=10,40,60,99,255
ovs-vsctl set port eth2 tag=60 other_config:rstp-port-admin-edge=true
ovs-vsctl set port eth3 tag=60 other_config:rstp-port-admin-edge=true
