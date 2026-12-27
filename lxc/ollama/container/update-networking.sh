#!/bin/sh

TOPLEVEL="$(cd -- "$(dirname "$0")" >/dev/null 2>&1 || exit 1; pwd -P)"
IFACEFILE="$TOPLEVEL/conf/interfaces"
RESOLVFILE="$TOPLEVEL/conf/resolv.conf"

if [ -f "$IFACEFILE" ]
then
	cp "$IFACEFILE" "/etc/network"
fi

if [ -f "$RESOLVFILE" ]
then
	cp "$RESOLVFILE" "/etc"
fi
