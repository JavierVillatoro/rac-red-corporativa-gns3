# B1-R2 - Fase 5: tunel WireGuard con HQ-BORDER2 (por ISP2) y OSPF en la sucursal (area 0, como HQ).
# El otro router de la sede tiene su propio tunel por el otro ISP: si cae uno, OSPF lleva el trafico por el otro.
# La VLAN de invitados (60) NO se anuncia a HQ: los invitados solo salen a Internet por el router de la sede.
/interface wireguard add name=wg-hq listen-port=13231 mtu=1420 comment="tunel con HQ-BORDER2"
/ip address add address=10.255.1.6/30 interface=wg-hq comment="tunel con HQ-BORDER2"
/ip route add dst-address=203.0.113.6/32 gateway=203.0.113.17 comment="extremo del tunel: siempre por ISP2, nunca por el propio tunel"
/ipv6 address add address=fdce:f6ae:a8d8:ff01::3/127 interface=wg-hq advertise=no comment="tunel con HQ-BORDER2"
/ip firewall filter add chain=forward in-interface=wg-hq action=accept place-before=0 comment="trafico de HQ por el tunel (ya filtrado por HQ-FW1/2)"
/ipv6 firewall filter add chain=forward in-interface=wg-hq action=accept place-before=0 comment="trafico de HQ por el tunel"
/routing ospf instance add name=ospf-v2 version=2 router-id=10.2.254.2
/routing ospf area add name=backbone-v2 area-id=0.0.0.0 instance=ospf-v2
/routing ospf interface-template add area=backbone-v2 networks=10.255.1.4/30 type=ptp comment="tunel con HQ-BORDER2"
/routing ospf interface-template add area=backbone-v2 networks=10.2.255.0/30 type=ptp comment="enlace entre los dos routers (VLAN 255)"
/routing ospf interface-template add area=backbone-v2 networks=10.2.254.2/32 passive comment="loopback"
/routing ospf interface-template add area=backbone-v2 networks=10.2.10.0/24 passive comment="VLAN 10"
/routing ospf interface-template add area=backbone-v2 networks=10.2.20.0/24 passive comment="VLAN 20"
/routing ospf interface-template add area=backbone-v2 networks=10.2.30.0/24 passive comment="VLAN 30"
/routing ospf interface-template add area=backbone-v2 networks=10.2.40.0/24 passive comment="VLAN 40"
/routing ospf interface-template add area=backbone-v2 networks=10.2.50.0/24 passive comment="VLAN 50"
/routing ospf interface-template add area=backbone-v2 networks=10.2.99.0/24 passive comment="VLAN 99"
/routing ospf instance add name=ospf-v3 version=3 router-id=10.2.254.2
/routing ospf area add name=backbone-v3 area-id=0.0.0.0 instance=ospf-v3
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:ff01::2/127 type=ptp comment="tunel con HQ-BORDER2"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:20ff::/127 type=ptp comment="enlace entre los dos routers (VLAN 255)"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:20fe::2/128 passive comment="loopback"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:2:10::/64 passive comment="VLAN 10 GUA"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:2:20::/64 passive comment="VLAN 20 GUA"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:2:30::/64 passive comment="VLAN 30 GUA"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:2:40::/64 passive comment="VLAN 40 GUA"
/routing ospf interface-template add area=backbone-v3 networks=2001:db8:2:50::/64 passive comment="VLAN 50 GUA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2010::/64 passive comment="VLAN 10 ULA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2020::/64 passive comment="VLAN 20 ULA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2030::/64 passive comment="VLAN 30 ULA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2040::/64 passive comment="VLAN 40 ULA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2050::/64 passive comment="VLAN 50 ULA"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:2099::/64 passive comment="VLAN 99 ULA"
