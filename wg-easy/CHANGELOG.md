# Changelog

## 0.3.1

- Apply the Home Assistant `wg_port` option on restart to both the WireGuard listener and exported client endpoints.
- Check this option before upgrading. It overrides ports previously set in WG-Easy. Update router forwarding and existing client profiles if the public port changes.
- Test port changes, returning to 51820 and tunnel connectivity with existing keys.

## 0.3.0

- Pin wg-easy 15.5.0 by digest for amd64 and aarch64.
- Use an isolated container network, NET_ADMIN and nftables with a legacy fallback.
- Publish UDP only. Access the web UI through Home Assistant Ingress.
- Validate first-run options, mask the password and preserve existing v15 settings.
- Add container tests for login, persistence, setup and WireGuard traffic.

Before updating, back up the app and check the UDP forwarding and HTTPS settings in DOCS.md.

## 0.2.4

- Fixed nftables backend registration for Home Assistant OS.
- Registered `iptables-nft` and `ip6tables-nft` before selecting them.
- Fixed build failure caused by unregistered update-alternatives entries.

## 0.2.3

- Switched iptables backend from legacy to nftables for compatibility with current Home Assistant OS kernels.
- Fixed WireGuard startup failure caused by missing "ip_tables" kernel modules.
- Added "iptables-nft" and "ip6tables-nft" alternatives.
- Improved compatibility with HAOS 6.18 and newer.

## 0.2.2

- Switched WG-Easy base image to version 15.
- Added dynamic Home Assistant ingress port handling.
- Added support for automatically assigned frontend ports.
- Added required `curl` dependency for Supervisor API access.
- Enabled insecure HTTP mode for Home Assistant ingress.

## 0.2.1

- Switched WG-Easy base image from `latest` to version 15.
- Fixed startup failure caused by missing `/app/server/index.mjs`.

## 0.2.0

- Initial WG-Easy Home Assistant app release.
