#!/bin/sh

echo 'if [ -x "/usr/libexec/lxc/lxc-net" ]; then /usr/lib/libexec/lxc/lxc-net start; fi' >> /etc/rc.local
echo 'if [ -x "/usr/libexec/lxc/lxc-net" ]; then /usr/lib/libexec/lxc/lxc-net stop; fi' >> /etc/rc.shutdown
