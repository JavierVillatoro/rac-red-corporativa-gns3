# HQ-BORDER1 - Fase 5: tuneles WireGuard hacia las sucursales (uno por sucursal y por ISP) y OSPF por encima.
# Las claves las genera el router al crear la interfaz. Los pares (clave publica del otro extremo) los anade wg_pares.py.
/interface wireguard add name=wg-b1 listen-port=13231 mtu=1420 comment="tunel con B1-R1"
/ip address add address=10.255.1.1/30 interface=wg-b1 comment="tunel con B1-R1"
/ipv6 address add address=fdce:f6ae:a8d8:ff01::0/127 interface=wg-b1 advertise=no comment="tunel con B1-R1"
/routing ospf interface-template add area=backbone-v2 networks=10.255.1.0/30 type=ptp comment="tunel con B1-R1"
/routing ospf interface-template add area=backbone-v3 networks=fdce:f6ae:a8d8:ff01::/127 type=ptp comment="tunel con B1-R1"
/interface wireguard add name=wg-b2 listen-port=13232 mtu=1420 comment="tunel con B2-R1"
/ip address add address=10.255.2.1/30 interface=wg-b2 comment="tunel con B2-R1"
/routing ospf interface-template add area=backbone-v2 networks=10.255.2.0/30 type=ptp comment="tunel con B2-R1"
