# ISP2 - Fase 4 (Internet simulado): el proveedor encamina los bloques publicos de sus clientes.
# Bloque de la web de HQ (203.0.113.32/29) y GUA de HQ (2001:db8:1::/48) y B1 (2001:db8:2::/48) hacia el router del cliente.
# check-gateway: si el router del cliente no responde, la ruta se retira y se usa la de respaldo por el otro ISP.
/ip route add dst-address=203.0.113.32/29 gateway=203.0.113.6 check-gateway=ping comment="web HQ: cliente directo"
/ip route add dst-address=203.0.113.32/29 gateway=203.0.113.29 distance=2 comment="web HQ: respaldo por el otro ISP"
/ipv6 route add dst-address=2001:db8:1::/48 gateway=2001:db8:ffff:2::2 check-gateway=ping comment="GUA HQ: cliente directo"
/ipv6 route add dst-address=2001:db8:1::/48 gateway=2001:db8:ffff:6::1 distance=2 comment="GUA HQ: respaldo por el otro ISP"
/ipv6 route add dst-address=2001:db8:2::/48 gateway=2001:db8:ffff:4::2 check-gateway=ping comment="GUA B1: cliente directo"
/ipv6 route add dst-address=2001:db8:2::/48 gateway=2001:db8:ffff:6::1 distance=2 comment="GUA B1: respaldo por el otro ISP"
