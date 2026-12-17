# B2-R1 - Fase 5: tunel WireGuard con HQ-BORDER1 (por ISP1) y OSPF en la sucursal (area 0, como HQ).
# El otro router de la sede tiene su propio tunel por el otro ISP: si cae uno, OSPF lleva el trafico por el otro.
# La VLAN de invitados (60) NO se anuncia a HQ: los invitados solo salen a Internet por el router de la sede.
/interface wireguard add name=wg-hq listen-port=13231 mtu=1420 comment="tunel con HQ-BORDER1"
/ip address add address=10.255.2.2/30 interface=wg-hq comment="tunel con HQ-BORDER1"
/ip route add dst-address=203.0.113.2/32 gateway=203.0.113.13 comment="extremo del tunel: siempre por ISP1, nunca por el propio tunel"
/ip firewall filter add chain=forward in-interface=wg-hq action=accept place-before=0 comment="trafico de HQ por el tunel (ya filtrado por HQ-FW1/2)"
/routing ospf instance add name=ospf-v2 version=2 router-id=10.3.254.1
/routing ospf area add name=backbone-v2 area-id=0.0.0.0 instance=ospf-v2
/routing ospf interface-template add area=backbone-v2 networks=10.255.2.0/30 type=ptp comment="tunel con HQ-BORDER1"
/routing ospf interface-template add area=backbone-v2 networks=10.3.255.0/30 type=ptp comment="enlace entre los dos routers (VLAN 255)"
/routing ospf interface-template add area=backbone-v2 networks=10.3.254.1/32 passive comment="loopback"
/routing ospf interface-template add area=backbone-v2 networks=10.3.10.0/24 passive comment="VLAN 10"
/routing ospf interface-template add area=backbone-v2 networks=10.3.40.0/24 passive comment="VLAN 40"
/routing ospf interface-template add area=backbone-v2 networks=10.3.99.0/24 passive comment="VLAN 99"
