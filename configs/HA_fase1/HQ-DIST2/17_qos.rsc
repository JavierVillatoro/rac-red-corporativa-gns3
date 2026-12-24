# HQ-DIST2 - Calidad de servicio: una cola justa (FQ-CoDel) en cada interfaz, algo por debajo de su limite real.
# La licencia gratuita del CHR limita cada interfaz a 1 Mbps: sin esto, una descarga llena la cola del limitador, se pierden los
# paquetes de BFD y OSPF y se da por caido un vecino que esta vivo. FQ-CoDel separa los flujos y da paso a los pequenos.
# 800k y no mas: con 900k la cola se formaba en el limitador de la licencia, que no es justo, y no se vaciaba (5 s de retardo).
# En un equipo real, max-limit seria el 95 % del caudal contratado de cada enlace.
/queue type add name=justa kind=fq-codel fq-codel-target=15ms fq-codel-interval=150ms fq-codel-quantum=300 fq-codel-limit=200
/queue tree add name=qos-ether1 parent=ether1 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether2 parent=ether2 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether3 parent=ether3 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether4 parent=ether4 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether5 parent=ether5 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether6 parent=ether6 packet-mark=no-mark max-limit=800k queue=justa
/queue tree add name=qos-ether7 parent=ether7 packet-mark=no-mark max-limit=800k queue=justa
