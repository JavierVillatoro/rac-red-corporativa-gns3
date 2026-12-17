# B1-R1 - Fase 4: salida a Internet local (PAT por ISP1), salida de respaldo por el otro router y firewall de la sede.
/ip route set [find comment="ruta por defecto provisional"] check-gateway=ping comment="por defecto hacia ISP1"
/ip route add dst-address=0.0.0.0/0 gateway=10.2.255.2 distance=2 comment="respaldo: salida por B1-R2"
/ip firewall nat add chain=srcnat out-interface=ether1 src-address=10.2.0.0/16 action=masquerade comment="PAT: salida a Internet"
/ip firewall filter add chain=forward connection-state=established,related,untracked action=accept
/ip firewall filter add chain=forward connection-state=invalid action=drop
/ip firewall filter add chain=forward src-address=10.2.60.0/24 dst-address=10.0.0.0/8 action=drop log=yes log-prefix="B1-GUEST" comment="invitados -> red interna: denegado"
/ip firewall filter add chain=forward dst-address=10.2.99.0/24 src-address=!10.1.99.0/24 action=drop log=yes log-prefix="B1-MGMT" comment="gestion de la sede: solo desde la VLAN 99 de HQ"
/ip firewall filter add chain=forward in-interface=ether1 action=drop log=yes log-prefix="B1-IN" comment="Internet -> sede: denegado"
/ip firewall filter add chain=input connection-state=established,related,untracked action=accept
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=input protocol=icmp action=accept
/ip firewall filter add chain=input in-interface=ether1 protocol=udp dst-port=13231-13240 action=accept comment="WireGuard"
/ip firewall filter add chain=input in-interface=ether1 action=drop log=yes log-prefix="B1-RIN" comment="Internet -> router: denegado"
/ipv6 route add dst-address=::/0 gateway=2001:db8:ffff:3::1 check-gateway=ping comment="por defecto IPv6 hacia ISP1"
/ipv6 route add dst-address=::/0 gateway=fdce:f6ae:a8d8:20ff::1 distance=2 comment="respaldo IPv6 por B1-R2"
/ipv6 firewall address-list add list=internas address=fdce:f6ae:a8d8::/48
/ipv6 firewall address-list add list=internas address=2001:db8:1::/48
/ipv6 firewall address-list add list=internas address=2001:db8:2::/48
/ipv6 firewall filter add chain=forward connection-state=established,related,untracked action=accept
/ipv6 firewall filter add chain=forward protocol=icmpv6 action=accept
/ipv6 firewall filter add chain=forward src-address=2001:db8:2:60::/64 dst-address-list=internas action=drop log=yes log-prefix="B1-GUEST6" comment="invitados -> red interna"
/ipv6 firewall filter add chain=forward in-interface=ether1 connection-state=new action=drop log=yes log-prefix="B1-IN6" comment="Internet -> sede (IPv6): denegado"
/ipv6 firewall filter add chain=input connection-state=established,related,untracked action=accept
/ipv6 firewall filter add chain=input protocol=icmpv6 action=accept
/ipv6 firewall filter add chain=input in-interface=ether1 protocol=udp dst-port=13231-13240 action=accept comment="WireGuard"
/ipv6 firewall filter add chain=input in-interface=ether1 connection-state=new action=drop log=yes log-prefix="B1-RIN6" comment="Internet -> router: denegado"
