#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
image=codex-wg-easy:0.3.1
name="wg-test-$$"
docker build -q -t "$image" .
docker network create --internal "$name" >/dev/null
cleanup() {
    docker rm -f "$name" >/dev/null 2>&1 || true
    docker network rm "$name" >/dev/null
}
trap cleanup EXIT
options='{"username":"admin","password":"Test-Password-123","wg_host":"vpn.example.org","wg_port":52525,"allowed_ips":"0.0.0.0/0, ::/0","default_dns":"1.1.1.1","allow_http":true}'
docker run -d --name "$name" --network "$name" --cap-add NET_ADMIN \
    "$image" bash -ec 'mkdir -p /data; if ! test -f /data/options.json; then echo "$1" >/data/options.json; fi; exec /run.sh' _ "$options" >/dev/null
ready() {
    for attempt in {1..40}; do
        if docker exec "$name" wg show wg0 listen-port 2>/dev/null | grep -qx "$1"; then return; fi
        sleep 0.25
    done
    docker exec "$name" wg show wg0 listen-port || true
    echo "Expected port $1" >&2
    exit 1
}
ready 52525
check_profile() {
    docker exec "$name" ip addr replace 172.30.32.2/32 dev lo
    docker exec -i -e CREATE_CLIENT="${2:-}" -e EXPECTED_PORT="$1" "$name" node --input-type=module <<'JS'
import assert from 'node:assert/strict';
import http from 'node:http';
const prefix = '/api/hassio_ingress/test123';
let cookie = '';
function request(path, data, localAddress = '172.30.32.2') {
  return new Promise((resolve, reject) => {
    const req = http.request({
      hostname:'127.0.0.1', port:51821, path, localAddress, method:data?'POST':'GET',
      headers:{'X-Ingress-Path':prefix, 'Content-Type':'application/json', cookie}
    }, res => {
      let body = '';
      res.on('data', chunk => body += chunk);
      res.on('end', () => resolve({status:res.statusCode, headers:res.headers, body}));
    });
    req.on('error', reject);
    req.end(JSON.stringify(data));
  });
}
assert.equal((await request('/', null, '127.0.0.1')).status, 403);
assert.equal((await request("/health")).status, 200);
assert.equal((await request('/')).headers.location, prefix + '/login');
assert.ok((await request('/login')).body.includes(prefix + '/_nuxt/'));
const login = await request('/api/auth/password', {username:'admin',password:'Test-Password-123',remember:false});
assert.equal(login.status, 200);
cookie = login.headers['set-cookie'].map(s=>s.split(';')[0]).join('; ');
if (process.env.CREATE_CLIENT) {
  assert.equal((await request('/api/client', {name:'test',expiresAt:null})).status,200);
}
const config = await request('/api/client/1/configuration');
assert.equal(config.status,200);
assert.ok(config.body.includes('vpn.example.org:' + process.env.EXPECTED_PORT));
console.log('Ingress ACL, login, client and endpoint OK');
JS
}
check_profile 52525 create
key=$(docker exec "$name" wg show wg0 public-key)
change_port() {
    docker exec "$name" sh -ec 'echo "$1" >/data/options.json' _ "$1"
    docker restart "$name" >/dev/null
    ready "$2"
    check_profile "$2"
    echo "Listener and client endpoint verified on UDP $2"
}
change_port '{"wg_port":53456,"allow_http":true}' 53456
change_port '{"allow_http":true}' 53456
change_port '{"wg_port":51820,"allow_http":true}' 51820
change_port '{"wg_port":53456,"allow_http":true}' 53456
test "$(docker exec "$name" wg show wg0 public-key)" = "$key"
test -n "$(docker exec "$name" wg show wg0 peers)"
echo 'Restart, key and client persistence OK'

# Use an ephemeral peer. Send to the same fixed UDP port that Supervisor maps.
peer=$(docker run --rm --network "$name" --cap-add NET_ADMIN -d "$image" sleep 60)
trap 'docker stop "$peer" >/dev/null || true; cleanup' EXIT
public=$(docker exec "$peer" sh -ec 'umask 077; wg genkey >/tmp/key; wg pubkey </tmp/key')
docker exec "$name" wg set wg0 peer "$public" allowed-ips 10.8.0.77/32
ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$name")
docker exec "$peer" sh -ec '
    ip link add test0 type wireguard
    ip addr add 10.8.0.77/24 dev test0
    wg set test0 private-key /tmp/key peer "$1" endpoint "$2:51820" allowed-ips 10.8.0.1/32
    ip link set test0 up
    ping -c 2 -W 3 10.8.0.1
' _ "$key" "$ip"

# Missing password must start the wizard, never a passwordless admin session.
docker run --rm --network none --cap-add NET_ADMIN "$image" bash -ec '
    mkdir -p /data
    echo "$1" >/data/options.json
    /run.sh &
    for attempt in {1..30}; do
        if wg show wg0 listen-port 2>/dev/null | grep -qx 51820; then break; fi
        sleep 0.25
    done
    wget -S -O /dev/null http://127.0.0.1:51822/ 2>&1 | grep -i "location: /setup/1"
' _ "${options/Test-Password-123/}"

for invalid in "${options/52525/65536}" "${options/Test-Password-123/short}" \
               "${options/1.1.1.1/bad}" "${options/0.0.0.0/invalid}"; do
    if output=$(docker run --rm --network none "$image" bash -ec '
        mkdir -p /data; echo "$1" >/data/options.json; node /start.mjs
    ' _ "$invalid" 2>&1); then exit 1; fi
    grep -Eq '^\[WG-Easy\] (Invalid|Use at least)' <<<"$output"
done
echo 'Wizard and invalid options OK'
