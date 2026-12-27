#!/bin/sh
APK="$(su - -c 'which apk' 2>/dev/null)"

TOPLEVEL="$(cd -- "$(dirname "$0")" >/dev/null 2>&1 || exit 1; pwd -P)"
OSVC="$TOPLEVEL/service/ollama"

$APK update
$APK upgrade --available
$APK add ollama

su - -c "addgroup ollama"
su - -c "adduser -h /usr/share/ollama -G ollama -D -s /bin/false ollama"
cp "$OSVC" /etc/init.d
su - -c "rc-update add ollama default"
su - -c "rc-service ollama start"
