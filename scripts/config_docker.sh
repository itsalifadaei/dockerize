printf "\nConfiguring docker and sysctl...\n"

#Disabling IPv6 on the system
grep -qxF 'net.ipv6.conf.all.disable_ipv6=1' /etc/sysctl.conf || echo 'net.ipv6.conf.all.disable_ipv6=1' >> /etc/sysctl.conf
grep -qxF 'net.ipv6.conf.default.disable_ipv6=1' /etc/sysctl.conf || echo 'net.ipv6.conf.default.disable_ipv6=1' >> /etc/sysctl.conf
grep -qxF 'net.ipv6.conf.lo.disable_ipv6=1' /etc/sysctl.conf || echo 'net.ipv6.conf.lo.disable_ipv6=1' >> /etc/sysctl.conf

# Reloading sysctl
sysctl -p

if [ ! -f /etc/docker/daemon.json ]; then
    # Updating docker's default address pool
    echo "{\"default-address-pools\":[{\"base\":\"192.168.0.0/24\",\"size\":28}]}" > /etc/docker/daemon.json

    # Restarting services
    service docker stop
    service docker start
fi