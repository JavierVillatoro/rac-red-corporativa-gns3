# HQ-DIST2 - Fase 7: recuperacion rapida ante fallos. Sustituye a 03_bfd_opcional.rsc.
# BFD en todos los vecinos OSPF (enlaces y tuneles): un paquete cada 300 ms; si faltan 4 seguidos (1,2 s) el vecino se da
# por caido, sin esperar los 40 s de OSPF.
/routing bfd configuration add interfaces=all min-tx=300ms min-rx=300ms multiplier=4 comment="BFD para OSPF"
/routing ospf interface-template set [find where !passive] use-bfd=yes
# A veces, tras arrancar, el bridge no reenvia ninguna trama de VLAN (RX = 0) y deja aislada la sede, aunque RSTP diga
# "forwarding". Se comprueba cada 10 s: si no ha recibido nada, se reinicia el filtrado de VLAN y se avisa al syslog.
/system script add name=vigila-bridge source=":if ([/interface get br-hq rx-packet]=0) do={/interface bridge {set br-hq vlan-filtering=no;set br-hq vlan-filtering=yes};:log warning vigila-bridge}"
/system scheduler add name=vigila-bridge start-time=startup interval=10s on-event="/system script run vigila-bridge"
