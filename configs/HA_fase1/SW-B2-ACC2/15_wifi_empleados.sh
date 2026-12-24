# SW-B2-ACC2 - el puerto del AP pasa de la VLAN 60 a troncal: 60 (invitados) y 40 (empleados). Pegar en la consola del nodo.
ovs-vsctl clear port eth3 tag -- set port eth3 trunks=40,60 other_config:rstp-port-admin-edge=true
