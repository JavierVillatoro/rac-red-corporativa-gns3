# B2-R1 - Fase 4: salida a Internet local (PAT por ISP1), salida de respaldo por el otro router y firewall de la sede.
/ip route set [find comment="ruta por defecto provisional"] check-gateway=ping comment="por defecto hacia ISP1"
/ip route add dst-address=0.0.0.0/0 gateway=10.3.255.2 distance=2 comment="respaldo: salida por B2-R2"
/ip firewall nat add chain=srcnat out-interface=ether1 src-address=10.3.0.0/16 action=masquerade comment="PAT: salida a Internet"
/ip firewall filter add chain=forward connection-state=established,related,untracked action=accept
/ip firewall filter add chain=forward connection-state=invalid action=drop
/ip firewall filter add chain=forward src-address=10.3.60.0/24 dst-address=10.0.0.0/8 action=drop log=yes log-prefix="B2-GUEST" comment="invitados -> red interna: denegado"
/ip firewall filter add chain=forward dst-address=10.3.99.0/24 src-address=!10.1.99.0/24 action=drop log=yes log-prefix="B2-MGMT" comment="gestion de la sede: solo desde la VLAN 99 de HQ"
/ip firewall filter add chain=forward in-interface=ether1 action=drop log=yes log-prefix="B2-IN" comment="Internet -> sede: denegado"
/ip firewall filter add chain=input connection-state=established,related,untracked action=accept
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=input protocol=icmp action=accept
/ip firewall filter add chain=input in-interface=ether1 protocol=udp dst-port=13231-13240 action=accept comment="WireGuard"
/ip firewall filter add chain=input in-interface=ether1 action=drop log=yes log-prefix="B2-RIN" comment="Internet -> router: denegado"
