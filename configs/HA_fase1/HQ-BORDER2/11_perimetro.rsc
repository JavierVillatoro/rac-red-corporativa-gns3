# HQ-BORDER2 - Fase 4: salida a Internet (PAT), web publicada (NAT estatico), ruta por defecto en OSPF y proteccion del router.
# Ruta por defecto con check-gateway: si ISP2 no responde se retira y OSPF deja de anunciarla (originate-default=if-installed).
/ip route set [find comment="ruta por defecto provisional"] check-gateway=ping comment="por defecto hacia ISP2"
/ipv6 route add dst-address=::/0 gateway=2001:db8:ffff:2::1 check-gateway=ping comment="por defecto IPv6 hacia ISP2"
/routing ospf instance set [find name=ospf-v2] originate-default=if-installed
/routing ospf instance set [find name=ospf-v3] originate-default=if-installed
# Firewall activo/pasivo: el camino por HQ-FW2 cuesta 100, asi todo el trafico pasa por HQ-FW1 (rutas simetricas para el firewall con estado).
/routing ospf interface-template set [find networks="10.1.255.12/30"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::6/127"] cost=100
/ip firewall address-list add list=redes-internas address=10.0.0.0/8 comment="todas las sedes, tuneles y teletrabajo"
/ip firewall nat add chain=srcnat out-interface=ether1 src-address-list=redes-internas action=masquerade comment="PAT: salida a Internet"
/ip firewall mangle add chain=prerouting in-interface=ether1 dst-address=203.0.113.34 protocol=tcp dst-port=80,443 action=mark-connection new-connection-mark=web-entrante comment="web: marcar"
/ip firewall nat add chain=dstnat in-interface=ether1 dst-address=203.0.113.34 protocol=tcp dst-port=80,443 action=dst-nat to-addresses=10.1.90.10 comment="web publica -> DMZ"
/ip firewall nat add chain=srcnat connection-mark=web-entrante action=src-nat to-addresses=10.1.254.2 comment="web: la respuesta vuelve por este borde"
/ip firewall filter add chain=input connection-state=established,related,untracked action=accept comment="router: conexiones ya abiertas"
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=input protocol=icmp action=accept
/ip firewall filter add chain=input in-interface=ether1 protocol=udp dst-port=13231-13240 action=accept comment="WireGuard (sedes y teletrabajo)"
/ip firewall filter add chain=input in-interface=ether1 action=drop log=yes log-prefix="BORDE-IN" comment="Internet -> router: denegado"
/ip firewall filter add chain=forward in-interface=ether1 src-address-list=redes-internas action=drop log=yes log-prefix="SPOOF" comment="antispoofing"
/ipv6 firewall filter add chain=input connection-state=established,related,untracked action=accept comment="router: conexiones ya abiertas"
/ipv6 firewall filter add chain=input connection-state=invalid action=drop
/ipv6 firewall filter add chain=input protocol=icmpv6 action=accept
/ipv6 firewall filter add chain=input in-interface=ether1 protocol=udp dst-port=13231-13240 action=accept comment="WireGuard"
/ipv6 firewall filter add chain=input in-interface=ether1 action=drop log=yes log-prefix="BORDE-IN6" comment="Internet -> router: denegado"
