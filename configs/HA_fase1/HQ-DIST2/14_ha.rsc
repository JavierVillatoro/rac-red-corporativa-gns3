# HQ-DIST2 - Fase 7: recuperacion rapida ante fallos. Sustituye a 03_bfd_opcional.rsc.
# BFD en todos los vecinos OSPF (enlaces y tuneles): un paquete cada 300 ms; si faltan 4 seguidos (1,2 s) el vecino se da
# por caido, sin esperar los 40 s de OSPF.
/routing bfd configuration add interfaces=all min-tx=300ms min-rx=300ms multiplier=4 comment="BFD para OSPF"
/routing ospf interface-template set [find where !passive] use-bfd=yes
# A veces, tras arrancar, uno o varios puertos del bridge no reenvian las VLAN aunque RSTP diga "forwarding", y dejan
# aislados a los equipos de detras. Cada 10 s se mide lo que sale por cada puerto en 5 s: un puerto sano pasa de 20 tramas
# (solo VRRP ya da varias por segundo) y uno averiado envia 2-7 (BPDU). Con menos de 12 se reinicia el filtrado y se avisa.
/system script add name=vigila-bridge source={:local b [/interface bridge port find where forwarding];:local a ({});:local i 0;:local m false;:foreach p in=$b do={:set a ($a,[/interface get [/interface bridge port get $p interface] tx-packet])};:delay 5s;:foreach p in=$b do={:if ([/interface bridge port get $p forwarding] && ([/interface get [/interface bridge port get $p interface] tx-packet]-($a->$i))<12) do={:set m true};:set i ($i+1)};:if ($m) do={/interface bridge set br-hq vlan-filtering=no;/interface bridge set br-hq vlan-filtering=yes;:log warning vigila-bridge}}
/system scheduler add name=vigila-bridge start-time=startup interval=10s on-event="/system script run vigila-bridge"
