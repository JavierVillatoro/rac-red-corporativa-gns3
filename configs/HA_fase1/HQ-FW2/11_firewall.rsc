# HQ-FW2 - Fase 4: DMZ (ether6) con VRRP y politica entre zonas (confianza cero: lo que no se permite, se deniega).
# El trafico entre VLAN de HQ no pasa por aqui: lo filtran HQ-DIST1/2 (11_acl_vlan.rsc). Aqui: Internet, DMZ, sedes y teletrabajo.
# VRRP sobre un bridge (como en los DIST): sobre ether6 directamente la MAC virtual no recibia trafico en el CHR.
/interface bridge add name=br-dmz protocol-mode=none comment="DMZ"
/interface bridge port add bridge=br-dmz interface=ether6
/ip address add address=10.1.90.3/24 interface=br-dmz comment="DMZ"
/ipv6 address add address=2001:db8:1:90::3/64 interface=br-dmz advertise=no comment="DMZ"
/interface vrrp add name=vrrp90-DMZ interface=br-dmz vrid=90 priority=100 sync-connection-tracking=yes comment="DMZ: respaldo (sincroniza conexiones)"
/ip address add address=10.1.90.1/32 interface=vrrp90-DMZ comment="pasarela virtual DMZ"
# IPv6: tambien VRRP (v3) con la pasarela fija ::1, para que la respuesta del servidor salga siempre por el firewall activo.
/interface vrrp add name=vrrp91-DMZ6 interface=br-dmz vrid=91 v3-protocol=ipv6 priority=100 comment="DMZ IPv6"
/ipv6 address add address=2001:db8:1:90::1/128 interface=vrrp91-DMZ6 advertise=no comment="pasarela virtual IPv6 DMZ"
/ipv6 nd set [find default=yes] disabled=yes
/routing ospf interface-template add area=backbone-v2 networks=10.1.90.0/24 passive comment="DMZ"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:1:90::/64 passive comment="DMZ"
# Firewall de respaldo: sus enlaces cuestan 100 (solo se usa si cae HQ-FW1).
/routing ospf interface-template set [find networks="10.1.255.4/30"] cost=100
/routing ospf interface-template set [find networks="10.1.255.12/30"] cost=100
/routing ospf interface-template set [find networks="10.1.255.32/30"] cost=100
/routing ospf interface-template set [find networks="10.1.255.36/30"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::2/127"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::6/127"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::10/127"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::12/127"] cost=100
/interface list add name=EXTERIOR comment="hacia los bordes"
/interface list add name=INTERIOR comment="hacia el CORE"
/interface list member add list=EXTERIOR interface=ether1
/interface list member add list=EXTERIOR interface=ether2
/interface list member add list=INTERIOR interface=ether4
/interface list member add list=INTERIOR interface=ether5
/ip firewall address-list add list=internas address=10.1.0.0/16
/ip firewall address-list add list=internas address=10.2.0.0/16
/ip firewall address-list add list=internas address=10.3.0.0/16
/ip firewall address-list add list=internas address=10.255.0.0/16
/ip firewall address-list add list=sedes address=10.2.0.0/16
/ip firewall address-list add list=sedes address=10.3.0.0/16
/ip firewall address-list add list=invitados address=10.1.60.0/24
/ip firewall address-list add list=invitados address=10.2.60.0/24
/ip firewall address-list add list=invitados address=10.3.60.0/24
/ip firewall address-list add list=teletrabajo address=10.255.100.0/24
/ip firewall address-list add list=dmz address=10.1.90.0/24
/ip firewall address-list add list=infra address=10.1.254.0/24
/ip firewall address-list add list=infra address=10.1.255.0/24
/ip firewall address-list add list=infra address=10.2.254.0/24
/ip firewall address-list add list=infra address=10.2.255.0/24
/ip firewall address-list add list=infra address=10.3.254.0/24
/ip firewall address-list add list=infra address=10.3.255.0/24
/ip firewall address-list add list=infra address=10.255.1.0/24
/ip firewall address-list add list=infra address=10.255.2.0/24
/ipv6 firewall address-list add list=internas address=fdce:f6ae:a8d8::/48
/ipv6 firewall address-list add list=internas address=2001:db8:1::/48
/ipv6 firewall address-list add list=internas address=2001:db8:2::/48
/ipv6 firewall address-list add list=sedes address=2001:db8:2::/48
/ipv6 firewall address-list add list=sedes address=fdce:f6ae:a8d8:2000::/52
/ipv6 firewall address-list add list=invitados address=2001:db8:1:60::/64
/ipv6 firewall address-list add list=invitados address=2001:db8:2:60::/64
/ipv6 firewall address-list add list=teletrabajo address=fdce:f6ae:a8d8:ff64::/64
/ipv6 firewall address-list add list=dmz address=2001:db8:1:90::/64
/ip firewall filter add chain=forward connection-state=established,related,untracked action=accept comment="conexiones ya abiertas"
/ip firewall filter add chain=forward connection-state=invalid action=drop
/ip firewall filter add chain=forward dst-address=10.1.90.10 protocol=tcp dst-port=80,443 action=accept comment="web publica (desde Internet y desde dentro)"
/ip firewall filter add chain=forward src-address-list=dmz dst-address-list=internas action=drop log=yes log-prefix="FW-DMZ" comment="DMZ -> red interna: denegado"
/ip firewall filter add chain=forward src-address-list=dmz out-interface-list=EXTERIOR action=accept comment="DMZ -> Internet (actualizaciones)"
/ip firewall filter add chain=forward src-address-list=invitados dst-address-list=internas action=drop log=yes log-prefix="FW-GUEST" comment="invitados de las sedes -> red interna: denegado"
/ip firewall filter add chain=forward in-interface-list=INTERIOR out-interface-list=EXTERIOR action=accept comment="HQ -> Internet y sedes"
/ip firewall filter add chain=forward src-address-list=sedes in-interface-list=EXTERIOR action=accept comment="sedes -> HQ por los tuneles (las VLAN filtran en los DIST)"
/ip firewall filter add chain=forward src-address-list=teletrabajo dst-address=10.1.70.0/24 action=accept comment="teletrabajo -> almacenamiento"
/ip firewall filter add chain=forward src-address-list=infra dst-address=10.1.99.0/24 protocol=udp dst-port=514,1812,1813 action=accept comment="routers -> syslog y RADIUS"
/ip firewall filter add chain=forward src-address=10.1.99.0/24 dst-address-list=dmz action=accept comment="gestion -> DMZ"
/ip firewall filter add chain=forward src-address=10.1.99.0/24 dst-address-list=infra action=accept comment="gestion -> routers (al firewall pasivo se llega por el activo)"
/ip firewall filter add chain=forward action=drop log=yes log-prefix="FW-DROP" comment="todo lo demas: denegado y registrado"
/ip firewall filter add chain=input connection-state=established,related,untracked action=accept comment="router: conexiones ya abiertas"
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=input protocol=icmp action=accept
/ip firewall filter add chain=input protocol=ospf action=accept
/ip firewall filter add chain=input protocol=vrrp action=accept
/ip firewall filter add chain=input protocol=udp dst-port=3784,3785 action=accept comment="BFD"
/ip firewall filter add chain=input src-address=10.1.99.0/24 action=accept comment="gestion (SSH, SNMP, Winbox)"
/ip firewall filter add chain=input in-interface-list=EXTERIOR action=drop log=yes log-prefix="FW-IN" comment="exterior -> firewall: denegado"
/ipv6 firewall filter add chain=forward connection-state=established,related,untracked action=accept comment="conexiones ya abiertas"
/ipv6 firewall filter add chain=forward connection-state=invalid action=drop
/ipv6 firewall filter add chain=forward protocol=icmpv6 icmp-options=1:0-255 action=accept comment="ICMPv6 de error (PMTU)"
/ipv6 firewall filter add chain=forward protocol=icmpv6 icmp-options=2:0-255 action=accept comment="ICMPv6 de error (PMTU)"
/ipv6 firewall filter add chain=forward protocol=icmpv6 icmp-options=3:0-255 action=accept comment="ICMPv6 de error (PMTU)"
/ipv6 firewall filter add chain=forward protocol=icmpv6 icmp-options=4:0-255 action=accept comment="ICMPv6 de error (PMTU)"
/ipv6 firewall filter add chain=forward dst-address=2001:db8:1:90::10/128 protocol=tcp dst-port=80,443 action=accept comment="web publica"
/ipv6 firewall filter add chain=forward src-address-list=dmz dst-address-list=internas action=drop log=yes log-prefix="FW6-DMZ" comment="DMZ -> red interna: denegado"
/ipv6 firewall filter add chain=forward src-address-list=dmz out-interface-list=EXTERIOR action=accept comment="DMZ -> Internet"
/ipv6 firewall filter add chain=forward src-address-list=invitados dst-address-list=internas action=drop log=yes log-prefix="FW6-GUEST" comment="invitados -> red interna: denegado"
/ipv6 firewall filter add chain=forward in-interface-list=INTERIOR out-interface-list=EXTERIOR action=accept comment="HQ -> Internet y sedes"
/ipv6 firewall filter add chain=forward src-address-list=sedes in-interface-list=EXTERIOR action=accept comment="sedes -> HQ por los tuneles"
/ipv6 firewall filter add chain=forward src-address-list=teletrabajo dst-address=fdce:f6ae:a8d8:1070::/64 action=accept comment="teletrabajo -> almacenamiento"
/ipv6 firewall filter add chain=forward src-address=fdce:f6ae:a8d8:1099::/64 dst-address-list=dmz action=accept comment="gestion -> DMZ"
/ipv6 firewall filter add chain=forward action=drop log=yes log-prefix="FW6-DROP" comment="todo lo demas: denegado y registrado"
/ipv6 firewall filter add chain=input connection-state=established,related,untracked action=accept
/ipv6 firewall filter add chain=input connection-state=invalid action=drop
/ipv6 firewall filter add chain=input protocol=icmpv6 action=accept
/ipv6 firewall filter add chain=input protocol=ospf action=accept
/ipv6 firewall filter add chain=input protocol=udp dst-port=3784,3785 action=accept comment="BFD"
/ipv6 firewall filter add chain=input src-address=fdce:f6ae:a8d8:1099::/64 action=accept comment="gestion"
/ipv6 firewall filter add chain=input in-interface-list=EXTERIOR action=drop log=yes log-prefix="FW6-IN" comment="exterior -> firewall: denegado"
