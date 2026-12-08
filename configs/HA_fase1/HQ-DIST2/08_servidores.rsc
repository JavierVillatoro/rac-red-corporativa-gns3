# HQ-DIST2 - Fase 3.6: zona de servidores. Aplicar DESPUES de activar RSTP en SW-HQ-SRV1/2.
# ether6 -> SW-HQ-SRV1, ether7 -> SW-HQ-SRV2 (troncales). Las VLAN 70, 80 y 99 ya tienen IP y VRRP (05 y 06).
/interface bridge port add bridge=br-hq interface=ether6 frame-types=admit-only-vlan-tagged comment="troncal a SW-HQ-SRV1"
/interface bridge port add bridge=br-hq interface=ether7 frame-types=admit-only-vlan-tagged comment="troncal a SW-HQ-SRV2"
/interface bridge vlan set [find comment~"servidores"] tagged=br-hq,ether3,ether6,ether7 comment="servidores en SW-HQ-SRV1/2"
/interface bridge vlan set [find comment="gestion"] tagged=br-hq,ether3,ether4,ether5,ether6,ether7
# RA para que los servidores aprendan la pasarela IPv6 (los dos DIST). RouterOS no envia RA si no hay prefijo
# que anunciar, asi que se anuncia el ULA; los servidores tienen autoconf=0 y mantienen solo su direccion fija.
/ipv6 nd add interface=vlan70-STO ra-interval=3s-10s ra-lifetime=30s comment="pasarela para IPv6 fijas"
/ipv6 nd add interface=vlan80-CPU ra-interval=3s-10s ra-lifetime=30s comment="pasarela para IPv6 fijas"
/ipv6 nd add interface=vlan99-MGMT ra-interval=3s-10s ra-lifetime=30s comment="pasarela para IPv6 fijas"
/ipv6 address set [find interface=vlan70-STO dynamic=no] advertise=yes
/ipv6 address set [find interface=vlan80-CPU dynamic=no] advertise=yes
/ipv6 address set [find interface=vlan99-MGMT dynamic=no] advertise=yes
