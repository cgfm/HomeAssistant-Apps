#!/bin/bash
set -euo pipefail
umask 077
mkdir -p /data/wireguard
chmod 700 /data/wireguard

# Use the container's own netfilter namespace. Prefer nft over legacy xtables.
for tool in iptables ip6tables; do
    if "$tool-nft" -t nat -S >/dev/null 2>&1; then
        ln -sf "/usr/sbin/$tool-nft" "/usr/local/bin/$tool"
    elif "$tool-legacy" -t nat -S >/dev/null 2>&1; then
        ln -sf "/usr/sbin/$tool-legacy" "/usr/local/bin/$tool"
    else
        echo "No usable $tool NAT backend. Check kernel support and NET_ADMIN." >&2
        exit 1
    fi
done
if [[ $(cat /proc/sys/net/ipv4/ip_forward) != 1 ]]; then
    echo "IPv4 forwarding is disabled in the container." >&2
    exit 1
fi

export HOST=127.0.0.1 PORT=51822 DISABLE_VERSION_CHECK=true
nginx -g 'daemon off;' &
proxy=$!
node /start.mjs &
server=$!
# dumb-init forwards signals to the process group. Stop both if either exits.
status=0
wait -n "$server" "$proxy" || status=$?
kill "$server" "$proxy" 2>/dev/null || true
wait || true
exit "$status"
