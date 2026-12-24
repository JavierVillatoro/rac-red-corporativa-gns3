# SW-HQ-ACC2 - el puerto del AP pasa de la VLAN 60 a troncal: 60 (invitados) y 50 (empleados). Pegar en la consola del nodo.
ovs-vsctl clear port eth5 tag -- set port eth5 trunks=50,60 other_config:rstp-port-admin-edge=true
