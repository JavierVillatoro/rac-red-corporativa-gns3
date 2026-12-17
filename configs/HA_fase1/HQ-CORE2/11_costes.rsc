# HQ-CORE2 - Fase 4: firewall activo/pasivo. Los enlaces hacia HQ-FW2 cuestan 100: el trafico va por HQ-FW1 y vuelve por el mismo.
/routing ospf interface-template set [find networks="10.1.255.32/30"] cost=100
/routing ospf interface-template set [find networks="10.1.255.36/30"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::10/127"] cost=100
/routing ospf interface-template set [find networks="fdce:f6ae:a8d8:10ff::12/127"] cost=100
