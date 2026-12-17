# B2-R2 - B2 paso 1: bridge con RSTP y VLAN (nivel 2). Aplicar DESPUES de activar RSTP en SW-B2-ACC1/2.
# ether1 = WAN (fuera del bridge). ether2 pasa a troncal hacia B2-R1 y su IP se mueve a la VLAN 255.
# Todas las VLAN van por todos los troncales: si falla ether2, R1 y R2 se siguen viendo por los switches.
/interface bridge add name=br-b2 protocol-mode=rstp priority=0x2000 vlan-filtering=no comment="bridge de B2, raiz de respaldo RSTP"
/interface bridge port add bridge=br-b2 interface=ether2 frame-types=admit-only-vlan-tagged comment="troncal a B2-R1"
/interface bridge port add bridge=br-b2 interface=ether3 frame-types=admit-only-vlan-tagged comment="troncal a SW-B2-ACC1"
/interface bridge port add bridge=br-b2 interface=ether4 frame-types=admit-only-vlan-tagged comment="troncal a SW-B2-ACC2"
/interface bridge vlan add bridge=br-b2 vlan-ids=10,40,60,99,255 tagged=br-b2,ether2,ether3,ether4 comment="todas las VLAN de B2"
/interface vlan add name=vlan10-INV interface=br-b2 vlan-id=10
/interface vlan add name=vlan40-CUR interface=br-b2 vlan-id=40
/interface vlan add name=vlan60-GUEST interface=br-b2 vlan-id=60
/interface vlan add name=vlan99-MGMT interface=br-b2 vlan-id=99
/interface vlan add name=vlan255-TRANS interface=br-b2 vlan-id=255
/ip address remove [find interface=ether2]
/ip address add address=10.3.255.2/30 interface=vlan255-TRANS comment="enlace B2-R1-B2-R2 (VLAN 255)"
/interface bridge set br-b2 vlan-filtering=yes
