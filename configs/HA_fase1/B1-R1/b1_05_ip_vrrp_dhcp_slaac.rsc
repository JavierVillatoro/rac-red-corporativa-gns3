# B1-R1 - B1 paso 2: IP de las VLAN (.2), VRRP (.1 virtual), DHCPv4 local (.100-.174) y RA para SLAAC.
# Doble pila como HQ: usuarios (10-50) GUA + ULA; invitados (60) solo GUA; gestion (99) solo ULA.
# Maestro VRRP (200): R1 en las VLAN 10, 20 y 30; R2 en la 40, 50, 60 y 99. El otro, respaldo (100).
/ip address add address=10.2.10.2/24 interface=vlan10-INV comment="VLAN 10 INV"
/ipv6 address add address=2001:db8:2:10::2/64 interface=vlan10-INV advertise=no comment="VLAN 10 GUA"
/ipv6 address add address=fdce:f6ae:a8d8:2010::2/64 interface=vlan10-INV advertise=no comment="VLAN 10 ULA"
/ip address add address=10.2.20.2/24 interface=vlan20-COM comment="VLAN 20 COM"
/ipv6 address add address=2001:db8:2:20::2/64 interface=vlan20-COM advertise=no comment="VLAN 20 GUA"
/ipv6 address add address=fdce:f6ae:a8d8:2020::2/64 interface=vlan20-COM advertise=no comment="VLAN 20 ULA"
/ip address add address=10.2.30.2/24 interface=vlan30-VEN comment="VLAN 30 VEN"
/ipv6 address add address=2001:db8:2:30::2/64 interface=vlan30-VEN advertise=no comment="VLAN 30 GUA"
/ipv6 address add address=fdce:f6ae:a8d8:2030::2/64 interface=vlan30-VEN advertise=no comment="VLAN 30 ULA"
/ip address add address=10.2.40.2/24 interface=vlan40-CUR comment="VLAN 40 CUR"
/ipv6 address add address=2001:db8:2:40::2/64 interface=vlan40-CUR advertise=no comment="VLAN 40 GUA"
/ipv6 address add address=fdce:f6ae:a8d8:2040::2/64 interface=vlan40-CUR advertise=no comment="VLAN 40 ULA"
/ip address add address=10.2.50.2/24 interface=vlan50-SOP comment="VLAN 50 SOP"
/ipv6 address add address=2001:db8:2:50::2/64 interface=vlan50-SOP advertise=no comment="VLAN 50 GUA"
/ipv6 address add address=fdce:f6ae:a8d8:2050::2/64 interface=vlan50-SOP advertise=no comment="VLAN 50 ULA"
/ip address add address=10.2.60.2/24 interface=vlan60-GUEST comment="VLAN 60 GUEST"
/ipv6 address add address=2001:db8:2:60::2/64 interface=vlan60-GUEST advertise=no comment="VLAN 60 GUA"
/ip address add address=10.2.99.2/24 interface=vlan99-MGMT comment="VLAN 99 MGMT"
/ipv6 address add address=fdce:f6ae:a8d8:2099::2/64 interface=vlan99-MGMT advertise=no comment="VLAN 99 ULA"
/interface vrrp add name=vrrp10-INV interface=vlan10-INV vrid=10 priority=200 comment="VLAN 10: maestro"
/ip address add address=10.2.10.1/32 interface=vrrp10-INV comment="pasarela virtual VLAN 10"
/interface vrrp add name=vrrp20-COM interface=vlan20-COM vrid=20 priority=200 comment="VLAN 20: maestro"
/ip address add address=10.2.20.1/32 interface=vrrp20-COM comment="pasarela virtual VLAN 20"
/interface vrrp add name=vrrp30-VEN interface=vlan30-VEN vrid=30 priority=200 comment="VLAN 30: maestro"
/ip address add address=10.2.30.1/32 interface=vrrp30-VEN comment="pasarela virtual VLAN 30"
/interface vrrp add name=vrrp40-CUR interface=vlan40-CUR vrid=40 priority=100 comment="VLAN 40: respaldo"
/ip address add address=10.2.40.1/32 interface=vrrp40-CUR comment="pasarela virtual VLAN 40"
/interface vrrp add name=vrrp50-SOP interface=vlan50-SOP vrid=50 priority=100 comment="VLAN 50: respaldo"
/ip address add address=10.2.50.1/32 interface=vrrp50-SOP comment="pasarela virtual VLAN 50"
/interface vrrp add name=vrrp60-GUEST interface=vlan60-GUEST vrid=60 priority=100 comment="VLAN 60: respaldo"
/ip address add address=10.2.60.1/32 interface=vrrp60-GUEST comment="pasarela virtual VLAN 60"
/interface vrrp add name=vrrp99-MGMT interface=vlan99-MGMT vrid=99 priority=100 comment="VLAN 99: respaldo"
/ip address add address=10.2.99.1/32 interface=vrrp99-MGMT comment="pasarela virtual VLAN 99"
/ip dns set servers=8.8.8.8,2001:4860:4860::8888
/ip pool add name=pool10 ranges=10.2.10.100-10.2.10.174 comment="VLAN 10 INV"
/ip dhcp-server network add address=10.2.10.0/24 gateway=10.2.10.1 dns-server=8.8.8.8 comment="VLAN 10 INV"
/ip dhcp-server add name=dhcp10 interface=vlan10-INV address-pool=pool10 lease-time=1h authoritative=no
/ip pool add name=pool20 ranges=10.2.20.100-10.2.20.174 comment="VLAN 20 COM"
/ip dhcp-server network add address=10.2.20.0/24 gateway=10.2.20.1 dns-server=8.8.8.8 comment="VLAN 20 COM"
/ip dhcp-server add name=dhcp20 interface=vlan20-COM address-pool=pool20 lease-time=1h authoritative=no
/ip pool add name=pool30 ranges=10.2.30.100-10.2.30.174 comment="VLAN 30 VEN"
/ip dhcp-server network add address=10.2.30.0/24 gateway=10.2.30.1 dns-server=8.8.8.8 comment="VLAN 30 VEN"
/ip dhcp-server add name=dhcp30 interface=vlan30-VEN address-pool=pool30 lease-time=1h authoritative=no
/ip pool add name=pool40 ranges=10.2.40.100-10.2.40.174 comment="VLAN 40 CUR"
/ip dhcp-server network add address=10.2.40.0/24 gateway=10.2.40.1 dns-server=8.8.8.8 comment="VLAN 40 CUR"
/ip dhcp-server add name=dhcp40 interface=vlan40-CUR address-pool=pool40 lease-time=1h authoritative=no
/ip pool add name=pool50 ranges=10.2.50.100-10.2.50.174 comment="VLAN 50 SOP"
/ip dhcp-server network add address=10.2.50.0/24 gateway=10.2.50.1 dns-server=8.8.8.8 comment="VLAN 50 SOP"
/ip dhcp-server add name=dhcp50 interface=vlan50-SOP address-pool=pool50 lease-time=1h authoritative=no
/ip pool add name=pool60 ranges=10.2.60.100-10.2.60.174 comment="VLAN 60 GUEST"
/ip dhcp-server network add address=10.2.60.0/24 gateway=10.2.60.1 dns-server=8.8.8.8 comment="VLAN 60 GUEST"
/ip dhcp-server add name=dhcp60 interface=vlan60-GUEST address-pool=pool60 lease-time=1h authoritative=no
/ipv6 nd set [find default=yes] disabled=yes
/ipv6 nd add interface=vlan10-INV ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan10-INV dynamic=no] advertise=yes
/ipv6 nd add interface=vlan20-COM ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan20-COM dynamic=no] advertise=yes
/ipv6 nd add interface=vlan30-VEN ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan30-VEN dynamic=no] advertise=yes
/ipv6 nd add interface=vlan40-CUR ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan40-CUR dynamic=no] advertise=yes
/ipv6 nd add interface=vlan50-SOP ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan50-SOP dynamic=no] advertise=yes
/ipv6 nd add interface=vlan60-GUEST ra-interval=3s-10s ra-lifetime=30s advertise-dns=yes
/ipv6 address set [find interface=vlan60-GUEST dynamic=no] advertise=yes
