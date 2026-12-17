# B1-R2 - B1 paso 1: bridge con RSTP y VLAN (nivel 2). Aplicar DESPUES de activar RSTP en SW-B1-ACC1/2.
# ether1 = WAN (fuera del bridge). ether2 pasa a troncal hacia B1-R1 y su IP se mueve a la VLAN 255.
# Mismo esquema que B2: todas las VLAN por todos los troncales.
/interface bridge add name=br-b1 protocol-mode=rstp priority=0x2000 vlan-filtering=no comment="bridge de B1, raiz de respaldo"
/interface bridge port add bridge=br-b1 interface=ether2 frame-types=admit-only-vlan-tagged comment="troncal a B1-R1"
/interface bridge port add bridge=br-b1 interface=ether3 frame-types=admit-only-vlan-tagged comment="troncal a SW-B1-ACC1"
/interface bridge port add bridge=br-b1 interface=ether4 frame-types=admit-only-vlan-tagged comment="troncal a SW-B1-ACC2"
/interface bridge vlan add bridge=br-b1 vlan-ids=10,20,30,40,50,60,99,255 tagged=br-b1,ether2,ether3,ether4 comment="todas las VLAN de B1"
/interface vlan add name=vlan10-INV interface=br-b1 vlan-id=10
/interface vlan add name=vlan20-COM interface=br-b1 vlan-id=20
/interface vlan add name=vlan30-VEN interface=br-b1 vlan-id=30
/interface vlan add name=vlan40-CUR interface=br-b1 vlan-id=40
/interface vlan add name=vlan50-SOP interface=br-b1 vlan-id=50
/interface vlan add name=vlan60-GUEST interface=br-b1 vlan-id=60
/interface vlan add name=vlan99-MGMT interface=br-b1 vlan-id=99
/interface vlan add name=vlan255-TRANS interface=br-b1 vlan-id=255
/ip address remove [find interface=ether2]
/ipv6 address remove [find interface=ether2 dynamic=no]
/ip address add address=10.2.255.2/30 interface=vlan255-TRANS comment="enlace B1-R1-B1-R2 (VLAN 255)"
/ipv6 address add address=fdce:f6ae:a8d8:20ff::1/127 interface=vlan255-TRANS advertise=no comment="enlace B1-R1-B1-R2 (VLAN 255)"
/interface bridge set br-b1 vlan-filtering=yes
