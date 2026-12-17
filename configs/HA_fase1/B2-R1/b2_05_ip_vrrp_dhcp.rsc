# B2-R1 - B2 paso 2: IP de las VLAN (.2), VRRP (.1 virtual) y DHCP local (.100-.174). Solo IPv4. Aplicar despues de b2_04.
# Maestro VRRP (200): R1 en la VLAN 10; R2 en la 40, 60 y 99. El otro, respaldo (100).
/ip address add address=10.3.10.2/24 interface=vlan10-INV comment="VLAN 10 INV"
/ip address add address=10.3.40.2/24 interface=vlan40-CUR comment="VLAN 40 CUR"
/ip address add address=10.3.60.2/24 interface=vlan60-GUEST comment="VLAN 60 GUEST"
/ip address add address=10.3.99.2/24 interface=vlan99-MGMT comment="VLAN 99 MGMT"
/interface vrrp add name=vrrp10-INV interface=vlan10-INV vrid=10 priority=200 comment="VLAN 10: maestro"
/ip address add address=10.3.10.1/32 interface=vrrp10-INV comment="pasarela virtual VLAN 10"
/interface vrrp add name=vrrp40-CUR interface=vlan40-CUR vrid=40 priority=100 comment="VLAN 40: respaldo"
/ip address add address=10.3.40.1/32 interface=vrrp40-CUR comment="pasarela virtual VLAN 40"
/interface vrrp add name=vrrp60-GUEST interface=vlan60-GUEST vrid=60 priority=100 comment="VLAN 60: respaldo"
/ip address add address=10.3.60.1/32 interface=vrrp60-GUEST comment="pasarela virtual VLAN 60"
/interface vrrp add name=vrrp99-MGMT interface=vlan99-MGMT vrid=99 priority=100 comment="VLAN 99: respaldo"
/ip address add address=10.3.99.1/32 interface=vrrp99-MGMT comment="pasarela virtual VLAN 99"
/ip dns set servers=8.8.8.8
/ip pool add name=pool10 ranges=10.3.10.100-10.3.10.174 comment="VLAN 10 INV"
/ip dhcp-server network add address=10.3.10.0/24 gateway=10.3.10.1 dns-server=8.8.8.8 comment="VLAN 10 INV"
/ip dhcp-server add name=dhcp10 interface=vlan10-INV address-pool=pool10 lease-time=1h authoritative=no
/ip pool add name=pool40 ranges=10.3.40.100-10.3.40.174 comment="VLAN 40 CUR"
/ip dhcp-server network add address=10.3.40.0/24 gateway=10.3.40.1 dns-server=8.8.8.8 comment="VLAN 40 CUR"
/ip dhcp-server add name=dhcp40 interface=vlan40-CUR address-pool=pool40 lease-time=1h authoritative=no
/ip pool add name=pool60 ranges=10.3.60.100-10.3.60.174 comment="VLAN 60 GUEST"
/ip dhcp-server network add address=10.3.60.0/24 gateway=10.3.60.1 dns-server=8.8.8.8 comment="VLAN 60 GUEST"
/ip dhcp-server add name=dhcp60 interface=vlan60-GUEST address-pool=pool60 lease-time=1h authoritative=no
