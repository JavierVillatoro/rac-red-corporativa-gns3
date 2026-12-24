# HQ-DIST1 - Fase 4: filtros entre VLAN (el trafico entre departamentos se enruta aqui y no pasa por los firewalls).
# Reglas por DESTINO y sin depender del estado: con VRRP repartido, ida y vuelta pueden pasar por DIST distintos.
# Invitados: solo Internet. Computo (VLAN 80): solo Investigacion y Soporte (de todas las sedes) y gestion.
# Gestion (VLAN 99): solo la propia VLAN y la infraestructura (routers). Almacenamiento (70): empleados, gestion y teletrabajo.
/ip firewall address-list add list=internas address=10.1.0.0/16
/ip firewall address-list add list=internas address=10.2.0.0/16
/ip firewall address-list add list=internas address=10.3.0.0/16
/ip firewall address-list add list=internas address=10.255.0.0/16
/ip firewall address-list add list=invitados address=10.1.60.0/24
/ip firewall address-list add list=invitados address=10.2.60.0/24
/ip firewall address-list add list=invitados address=10.3.60.0/24
/ip firewall address-list add list=computo-ok address=10.1.10.0/24
/ip firewall address-list add list=computo-ok address=10.1.50.0/24
/ip firewall address-list add list=computo-ok address=10.2.10.0/24
/ip firewall address-list add list=computo-ok address=10.2.50.0/24
/ip firewall address-list add list=computo-ok address=10.3.10.0/24
/ip firewall address-list add list=computo-ok address=10.1.99.0/24
/ip firewall address-list add list=gestion-ok address=10.1.99.0/24
/ip firewall address-list add list=gestion-ok address=10.1.254.0/24
/ip firewall address-list add list=gestion-ok address=10.1.255.0/24
/ip firewall address-list add list=gestion-ok address=10.2.254.0/24
/ip firewall address-list add list=gestion-ok address=10.2.255.0/24
/ip firewall address-list add list=gestion-ok address=10.3.254.0/24
/ip firewall address-list add list=gestion-ok address=10.3.255.0/24
/ip firewall address-list add list=gestion-ok address=10.255.1.0/24
/ip firewall address-list add list=gestion-ok address=10.255.2.0/24
/ip firewall address-list add list=almacen-ok address=10.1.10.0/24
/ip firewall address-list add list=almacen-ok address=10.1.20.0/24
/ip firewall address-list add list=almacen-ok address=10.1.30.0/24
/ip firewall address-list add list=almacen-ok address=10.1.40.0/24
/ip firewall address-list add list=almacen-ok address=10.1.50.0/24
/ip firewall address-list add list=almacen-ok address=10.2.10.0/24
/ip firewall address-list add list=almacen-ok address=10.2.20.0/24
/ip firewall address-list add list=almacen-ok address=10.2.30.0/24
/ip firewall address-list add list=almacen-ok address=10.2.40.0/24
/ip firewall address-list add list=almacen-ok address=10.2.50.0/24
/ip firewall address-list add list=almacen-ok address=10.3.10.0/24
/ip firewall address-list add list=almacen-ok address=10.3.40.0/24
/ip firewall address-list add list=almacen-ok address=10.1.99.0/24
/ip firewall address-list add list=almacen-ok address=10.255.100.0/24
/ip firewall address-list add list=dhcp-srv address=10.1.70.20
/ip firewall address-list add list=dhcp-srv address=10.1.70.21
/ipv6 firewall address-list add list=internas address=fdce:f6ae:a8d8::/48
/ipv6 firewall address-list add list=internas address=2001:db8:1::/48
/ipv6 firewall address-list add list=internas address=2001:db8:2::/48
/ipv6 firewall address-list add list=invitados address=2001:db8:1:60::/64
/ipv6 firewall address-list add list=invitados address=2001:db8:2:60::/64
/ipv6 firewall address-list add list=computo-ok address=fdce:f6ae:a8d8:1010::/64
/ipv6 firewall address-list add list=computo-ok address=fdce:f6ae:a8d8:1050::/64
/ipv6 firewall address-list add list=computo-ok address=fdce:f6ae:a8d8:2010::/64
/ipv6 firewall address-list add list=computo-ok address=fdce:f6ae:a8d8:2050::/64
/ipv6 firewall address-list add list=computo-ok address=fdce:f6ae:a8d8:1099::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:1099::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:10fe::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:10ff::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:20fe::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:20ff::/64
/ipv6 firewall address-list add list=gestion-ok address=fdce:f6ae:a8d8:ff01::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1010::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1020::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1030::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1040::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1050::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:2010::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:2020::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:2030::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:2040::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:2050::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:1099::/64
/ipv6 firewall address-list add list=almacen-ok address=fdce:f6ae:a8d8:ff64::/64
/ip firewall filter add chain=forward connection-state=established,related,untracked action=accept comment="conexiones ya abiertas"
/ip firewall filter add chain=forward protocol=udp dst-address-list=dhcp-srv dst-port=67 action=accept comment="renovaciones DHCP al servidor (todas las VLAN)"
/ip firewall filter add chain=forward protocol=udp src-address-list=dhcp-srv src-port=67 action=accept comment="respuestas DHCP"
/ip firewall filter add chain=forward dst-address=10.1.90.10 protocol=tcp dst-port=80,443 action=accept comment="web de la empresa: todos, tambien los invitados"
/ip firewall filter add chain=forward src-address=10.1.90.10 protocol=tcp src-port=80,443 action=accept comment="respuestas de la web (pueden volver por el otro DIST)"
/ip firewall filter add chain=forward src-address-list=invitados dst-address-list=internas action=drop log=yes log-prefix="VLAN-GUEST" comment="invitados -> red interna: denegado"
/ip firewall filter add chain=forward src-address-list=internas dst-address-list=invitados action=drop comment="nadie inicia conexiones hacia los invitados"
/ip firewall filter add chain=forward dst-address=10.1.80.0/24 src-address-list=computo-ok action=accept comment="computo: Investigacion, Soporte y gestion"
/ip firewall filter add chain=forward dst-address=10.1.80.0/24 action=drop log=yes log-prefix="VLAN-CPU" comment="computo: resto denegado"
/ip firewall filter add chain=forward dst-address=10.1.99.0/24 src-address-list=gestion-ok action=accept comment="gestion: VLAN 99 y routers"
/ip firewall filter add chain=forward dst-address=10.1.99.0/24 action=drop log=yes log-prefix="VLAN-MGMT" comment="gestion: resto denegado"
/ip firewall filter add chain=forward dst-address=10.1.70.0/24 src-address-list=almacen-ok action=accept comment="almacenamiento: empleados, gestion y teletrabajo"
/ip firewall filter add chain=forward dst-address=10.1.70.0/24 action=drop log=yes log-prefix="VLAN-STO" comment="almacenamiento: resto denegado"
/ipv6 firewall filter add chain=forward connection-state=established,related,untracked action=accept
/ipv6 firewall filter add chain=forward dst-address=2001:db8:1:90::10/128 protocol=tcp dst-port=80,443 action=accept comment="web de la empresa: todos"
/ipv6 firewall filter add chain=forward src-address=2001:db8:1:90::10/128 protocol=tcp src-port=80,443 action=accept comment="respuestas de la web (pueden volver por el otro DIST)"
/ipv6 firewall filter add chain=forward src-address-list=invitados dst-address-list=internas action=drop log=yes log-prefix="VLAN6-GUEST" comment="invitados -> red interna"
/ipv6 firewall filter add chain=forward src-address-list=internas dst-address-list=invitados action=drop
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1080::/64 src-address-list=computo-ok action=accept comment="computo"
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1080::/64 action=drop log=yes log-prefix="VLAN6-CPU"
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1099::/64 src-address-list=gestion-ok action=accept comment="gestion"
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1099::/64 action=drop log=yes log-prefix="VLAN6-MGMT"
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1070::/64 src-address-list=almacen-ok action=accept comment="almacenamiento"
/ipv6 firewall filter add chain=forward dst-address=fdce:f6ae:a8d8:1070::/64 action=drop log=yes log-prefix="VLAN6-STO"
# Administracion del propio DIST (SSH, Winbox): solo desde la VLAN 99 y los routers.
/ip firewall filter add chain=input protocol=tcp dst-port=22,8291 src-address-list=!gestion-ok action=drop log=yes log-prefix="VLAN-ADM" comment="administrar el router: solo gestion"
/ipv6 firewall filter add chain=input protocol=tcp dst-port=22,8291 src-address-list=!gestion-ok action=drop log=yes log-prefix="VLAN6-ADM" comment="administrar el router: solo gestion"
