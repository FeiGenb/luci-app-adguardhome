#!/bin/sh

PATH="/usr/sbin:/usr/bin:/sbin:/bin"
configpath=$(uci get adguardhome.config.config_file)
while :
do
	sleep 10
	if [ -f "$configpath" ]; then
		/etc/init.d/adguardhome do_redirect 1
		break
	fi
done
