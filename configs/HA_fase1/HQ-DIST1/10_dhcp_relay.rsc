# HQ-DIST1 - Fase 3.7: DHCP centralizado. El DIST deja de ser servidor DHCP y pasa a ser relay.
# Aplicar cuando HQ-DHCP1 (10.1.70.20) y HQ-DHCP2 (10.1.70.21) esten arrancados.
# local-address = IP real del DIST en cada VLAN (giaddr): el servidor elige el rango por ella y responde a ella.
/ip dhcp-server remove [find]
/ip dhcp-server network remove [find]
/ip pool remove [find]
/ip dhcp-relay add name=relay10 interface=vlan10-INV dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.10.2 disabled=no
/ip dhcp-relay add name=relay20 interface=vlan20-COM dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.20.2 disabled=no
/ip dhcp-relay add name=relay30 interface=vlan30-VEN dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.30.2 disabled=no
/ip dhcp-relay add name=relay40 interface=vlan40-CUR dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.40.2 disabled=no
/ip dhcp-relay add name=relay50 interface=vlan50-SOP dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.50.2 disabled=no
/ip dhcp-relay add name=relay60 interface=vlan60-GUEST dhcp-server=10.1.70.20,10.1.70.21 local-address=10.1.60.2 disabled=no
