# HQ-BORDER2 - Fase 5: tuneles WireGuard hacia las sucursales (uno por sucursal y por ISP) y OSPF por encima.
# Las claves las genera el router al crear la interfaz. Los pares (clave publica del otro extremo) los anade wg_pares.py.
/interface wireguard add name=wg-b1 listen-port=13231 mtu=1420 comment="tunel con B1-R2"
/ip address add address=10.255.1.5/30 interface=wg-b1 comment="tunel con B1-R2"
/ipv6 address add address=fdce:f6ae:a8d8:ff01::2/127 interface=wg-b1 advertise=no comment="tunel con B1-R2"
/routing ospf interface-template add area=backbone-v2 networks=10.255.1.4/30 type=ptp comment="tunel con B1-R2"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:ff01::2/127 type=ptp comment="tunel con B1-R2"
/interface wireguard add name=wg-b2 listen-port=13232 mtu=1420 comment="tunel con B2-R2"
/ip address add address=10.255.2.5/30 interface=wg-b2 comment="tunel con B2-R2"
/routing ospf interface-template add area=backbone-v2 networks=10.255.2.4/30 type=ptp comment="tunel con B2-R2"
# Teletrabajo: los empleados en casa se conectan aqui (TELETRAB sale por ISP2). Solo llegan a lo que permite HQ-FW1/2.
/interface wireguard add name=wg-tele listen-port=13240 mtu=1420 comment="teletrabajadores"
/ip address add address=10.255.100.1/24 interface=wg-tele comment="teletrabajadores"
/ipv6 address add address=fdce:f6ae:a8d8:ff64::1/64 interface=wg-tele advertise=no comment="teletrabajadores"
/routing ospf interface-template add area=backbone-v2 networks=10.255.100.0/24 passive comment="teletrabajadores"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:ff64::/64 passive comment="teletrabajadores"
