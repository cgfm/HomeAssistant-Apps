import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { isIP } from 'node:net';
import { DatabaseSync } from 'node:sqlite';

function fail(message) {
  console.error('[WG-Easy]', message);
  process.exit(1);
}

function list(value, validate, key) {
  if (typeof value !== 'string') fail('Missing ' + key);
  const entries = value.split(',').map(s => s.trim());
  if (!entries.every(validate)) fail('Invalid ' + key);
  return entries.join(',');
}

function cidr(value) {
  const [address, bits, ...extra] = value.split('/');
  const family = isIP(address);
  return family && !extra.length && /^\d{1,3}$/.test(bits) && +bits <= (family === 4 ? 32 : 128);
}

let options;
try {
  options = JSON.parse(readFileSync('/data/options.json', 'utf8'));
} catch {
  fail('Missing or invalid /data/options.json');
}
process.env.INSECURE = String(options.allow_http === true);

const path = '/data/wireguard/wg-easy.db';
let port = 51820;
let setup = true;
function validatePort(value) {
  if (!Number.isInteger(value) || value < 1 || value > 65535) fail('Invalid wg_port');
}

if (options.wg_port !== undefined) validatePort(options.wg_port);

// wg-easy 15.5 stores the listener and advertised endpoint separately.
// Synchronize both before the server starts, without rerunning initial setup.
if (existsSync(path)) {
  const db = new DatabaseSync(path);
  try {
    const { setup_step } = db.prepare('SELECT setup_step FROM general_table').get();
    setup = setup_step === 1;
    const current = db.prepare(`
      SELECT i.port AS listener, u.port AS endpoint
      FROM interfaces_table i JOIN user_configs_table u ON u.id = i.name
      WHERE i.name = 'wg0'
    `).get();
    port = current.listener;
    if (setup_step === 0 && options.wg_port !== undefined &&
        (port !== options.wg_port || current.endpoint !== options.wg_port)) {
      port = options.wg_port;
      db.exec('BEGIN IMMEDIATE');
      try {
        db.prepare("UPDATE interfaces_table SET port = ? WHERE name = 'wg0'").run(port);
        db.prepare("UPDATE user_configs_table SET port = ? WHERE id = 'wg0'").run(port);
        db.exec('COMMIT');
      } catch (error) {
        db.exec('ROLLBACK');
        throw error;
      }
      console.log('[WG-Easy] Updated listener and client endpoint to UDP', port);
    }
  } finally {
    db.close();
  }
}

if (setup) {
  const { wg_host: host, password, username, wg_port, allowed_ips, default_dns } = options;
  process.env.INIT_ENABLED = 'true';
  process.env.INIT_DNS = list(default_dns, isIP, 'default_dns');
  process.env.INIT_ALLOWED_IPS = list(allowed_ips, cidr, 'allowed_ips');
  if (password) {
    if (typeof password !== 'string' || password.length < 12 ||
        typeof username !== 'string' || username.trim().length < 2)
      fail('Use at least 12 characters for password and 2 for username.');
    if (typeof host !== 'string' || !host || /[\s\x00-\x1f/]/.test(host) || (!isIP(host) && !/^[a-zA-Z0-9._-]+$/.test(host)))
      fail('Set wg_host to a hostname or IP address without scheme or port.');
    port = wg_port;
    Object.assign(process.env, {
      INIT_HOST: host, INIT_USERNAME: username, INIT_PASSWORD: password, INIT_PORT: String(port)
    });
  } else {
    console.log('[WG-Easy] Complete setup through Home Assistant Ingress.');
  }
}

// Supervisor publishes a fixed container port. The router can forward a
// different public port to 51820, while wg-easy advertises that public port.
validatePort(port);
if (port !== 51820) {
  for (const tool of ['iptables', 'ip6tables']) {
    execFileSync(tool, ['-t', 'nat', '-A', 'PREROUTING', '-i', 'eth0',
      '-p', 'udp', '--dport', '51820', '-j', 'REDIRECT', '--to-ports', String(port)]);
  }
}
await import('/app/server/index.mjs');
