# HQ-BORDER2 - Fase 7: recuperacion rapida ante fallos. Sustituye a 03_bfd_opcional.rsc.
# BFD en todos los vecinos OSPF (enlaces y tuneles): un paquete cada 300 ms; si faltan 4 seguidos (1,2 s) el vecino se da
# por caido, sin esperar los 40 s de OSPF.
/routing bfd configuration add interfaces=all min-tx=300ms min-rx=300ms multiplier=4 comment="BFD para OSPF"
/routing ospf interface-template set [find where !passive] use-bfd=yes
