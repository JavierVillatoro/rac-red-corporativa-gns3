# SW-HQ-ACC1 - puerto del equipo con navegador (eth5, VLAN 10 Investigacion). Pegar en la consola del nodo.
ovs-vsctl set port eth5 tag=10 other_config:rstp-port-admin-edge=true
