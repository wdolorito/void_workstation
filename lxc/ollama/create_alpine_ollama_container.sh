#!/bin/sh
LXCCREATE="$(which lxc-create 2>/dev/null)"

if [ -z "$LXCCREATE" ]
then
	echo "lxc-create command not available."
	exit 127
fi

CNAME="alpine-ollama-local-ai"
DISTRO="alpine"
RELEASE="edge"
ARCH="$(uname -m)"

case "$ARCH" in
	"x86_64" )
		ARCH="amd64"
		;;
	"aarch64" )
		ARCH="arm64"
		;;
	* )
		ARCH=""
		;;
esac

if [ -z "$ARCH" ]
then
	echo "unsupported host architecture."
	echo "will not create container" "$CNAME"
	exit 1
fi

$LXCCREATE -t download -n "$CNAME" -- -d "$DISTRO" -r "$RELEASE" -a "$ARCH"

if [ -d "container" ]
then
	CPATH="$(lxc-info -c lxc.rootfs.path $CNAME | awk -F = '{print $2}' | awk '{print $1}')"
	echo "copying helper scripts to container" "$CNAME"
	cp -r container/* "$CPATH/tmp"
fi

LXCEXECUTE="$(which lxc-execute 2>/dev/null)"

if [ -z "$LXCEXECUTE" ]
then
	echo "lxc-execute command not available."
	exit 127
fi

echo "updating networking in container" "$CNAME"
$LXCEXECUTE -n "$CNAME" -- /tmp/update-networking.sh

LXCSTART="$(which lxc-unpriv-start 2>/dev/null)"

if [ -z "$LXCSTART" ]
then
	LXCSTART="$(which lxc-start 2>/dev/null)"
fi

if [ -z "$LXCSTART" ]
then
	echo "lxc-start command not available."
	exit 127
fi

echo "starting container" "$CNAME"
$LXCSTART -n "$CNAME"

LXCATTACH="$(which lxc-unpriv-attach 2>/dev/null)"

if [ -z "$LXCATTACH" ]
then
	LXCATTACH="$(which lxc-attach 2>/dev/null)"
fi

if [ -z "$LXCATTACH" ]
then
	echo "lxc-attach command not available."
	exit 127
fi

echo "installing ollama"
$LXCATTACH -n "$CNAME" -- /tmp/install_ollama.sh

echo "starting ollama"
LXCSTOP="$(which lxc-stop 2>/dev/null)"

if [ -z "$LXCSTOP" ]
then
	echo "lxc-stop command not available."
	exit 127
fi

#$LXCSTOP "$CNAME"
#$LXCEXECUTE -d -n "$CNAME" -- /root/start_ollama.sh
