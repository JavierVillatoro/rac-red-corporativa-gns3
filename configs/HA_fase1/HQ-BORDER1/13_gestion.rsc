# HQ-BORDER1 - Fase 6: gestion segura. SNMPv3 (solo lectura, autenticado y cifrado, solo desde la VLAN 99 de HQ),
# registro de eventos en el syslog central y login de administradores contra RADIUS (admin local de respaldo).
# Las claves van como ${VARIABLE}: push_config.py las toma de .env (no se sube al repositorio).
/snmp community set [find default=yes] disabled=yes
/snmp community add name=monitor security=private addresses=10.1.99.0/24 read-access=yes write-access=no
/snmp community set [find name=monitor] authentication-protocol=SHA1 authentication-password="${SNMP_AUTH}"
/snmp community set [find name=monitor] encryption-protocol=AES encryption-password="${SNMP_PRIV}"
/snmp set enabled=yes contact="NOC Empresa RAC" location="HQ" src-address=10.1.254.1
/system logging action add name=sysloghq target=remote remote=10.1.99.13 remote-port=514 src-address=10.1.254.1
/system logging add topics=firewall action=sysloghq comment="reglas con log=yes (denegaciones)"
/system logging add topics=account action=sysloghq comment="entradas y salidas de administradores"
/system logging add topics=critical action=sysloghq
/system logging add topics=error action=sysloghq
/system logging add topics=warning action=sysloghq
/radius add service=login address=10.1.99.20 secret="${RADIUS_SECRET}" src-address=10.1.254.1 timeout=2s comment="FreeRADIUS de HQ"
/user aaa set use-radius=yes default-group=read
# Servicios de gestion: sin Telnet, FTP ni web; SSH y Winbox solo desde la VLAN 99.
/ip service disable telnet,ftp,www,api,api-ssl
/ip service set ssh address=10.1.99.0/24
/ip service set winbox address=10.1.99.0/24
# Sin descubrimiento de vecinos (MNDP/LLDP): no se anuncia el equipo hacia Internet ni se llena el registro.
/ip neighbor discovery-settings set discover-interface-list=none
