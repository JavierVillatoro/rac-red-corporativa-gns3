# SW-B1-ACC1 - el puerto del AP pasa de la VLAN 60 a troncal: 60 (invitados) y 10 (empleados). Pegar en la consola del nodo.
ovs-vsctl clear port eth5 tag -- set port eth5 trunks=10,60 other_config:rstp-port-admin-edge=true
