#!/bin/sh
# HQ-IDS: arranca Suricata sobre la copia del trafico de la DMZ y envia cada aviso al syslog central (UDP 514).
mkdir -p /var/log/suricata; : > /var/log/suricata/fast.log
/gns3/bin/busybox tail -n 0 -F /var/log/suricata/fast.log |
  logger -n 10.1.99.13 -P 514 -d --rfc3164 -p local5.warning -t suricata &
# -k none: las tarjetas virtuales dejan las sumas de comprobacion sin calcular
exec suricata -i eth0 -k none -S /data/empresa.rules -l /var/log/suricata
