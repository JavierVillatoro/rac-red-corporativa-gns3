#!/bin/sh
# Puntos de acceso (los tres): una tabla de rutas por red Wi-Fi, para que cada una salga por su propia pasarela.
[ "$1" = bound ] || [ "$1" = renew ] || exit 0
case $interface in emp) t=101;; *) t=102;; esac
ip addr flush dev $interface
ip addr add $ip/$mask dev $interface
ip route replace default via $router dev $interface table $t
while ip rule del table $t 2>/dev/null; do :; done
ip rule add from $ip table $t
ip route del default dev $interface 2>/dev/null
ip route add default via $router dev $interface metric $t
