# K60E Hotspot DNS Fix

A SukiSU module for the Redmi K60E (`rembrandt`) running a GSI that advertises
its hotspot gateway as DNS but has no listener on port 53. Designed for
LineageOS 23.2 GSI on the Xiaomi Android 14 vendor base with hotspot interface
`ap0`. The installer checks the vendor device name.

**Privacy** — All clients on this hotspot that send ordinary IPv4 DNS to
the hotspot gateway will have those requests sent to Cloudflare
(`1.1.1.1`) in plaintext. This includes bootstrap queries for some encrypted
DNS providers. The module does not intercept traffic sent directly to other
DNS servers, DNS over TLS, DNS over HTTPS, IPv6, or the phone's own lookups.
It does not follow the host's Private DNS settings. It cannot resolve private
names that require your carrier's or network's DNS.

## Install on the K60E

1. Download `k60e_hotspot_dns-v1.0.0.zip` from the
   [GitHub release](https://github.com/namieenguyen/k60e-hotspot-dns/releases/tag/v1.0.0)
   and copy it to the K60E. Keep the ZIP intact. The **Source code** archives
   cannot be installed in SukiSU.
2. In SukiSU Manager, open **Modules**, use the install or **+** button and
   choose the ZIP. Check that the module is enabled.
3. Reboot the K60E. This also clears the earlier temporary per-client rules.
   No system image, recovery install, SELinux change or ADB root grant is needed.
4. Turn on the hotspot and wait a few seconds. Connect a client using DHCP,
   switch off the client's mobile data and open <https://example.com>.
   If the client cached a DNS failure, reconnect it to Wi-Fi.
5. Use **Action** on the module in SukiSU to see the current address, rule
   status and counters. A zero TCP counter is normal if clients only use UDP.
   The counters reflect new NAT flows. Confirm internet access with a browser.

You can revoke the temporary **Shell (UID 2000)** grant in SukiSU. The
module runs independently of ADB.

## Behavior and removal

- The service checks for an active `ap0` IPv4 address every three seconds
  while awake. It rechecks rules roughly every 30 seconds while active.
- A single IPv4 NAT PREROUTING hook for packets arriving on `ap0` leads to
  the module's own `K60E_HOTSPOT_DNS` chain. Only UDP and TCP port 53 to
  the current gateway address match. The two rules are prepared before the
  hook is attached. No per-client IP or MAC address is stored.
- The service detaches its hook and deletes its own chain when the hotspot
  loses its address or goes down. It leaves Android's forwarding, DHCP,
  tethering offload, APN and Private DNS settings untouched.
- Disable or remove the module in SukiSU and reboot to fully revert it.
  This is also the recovery procedure if a future ROM restores its DNS proxy.
  A reboot clears in-memory NAT state. No system files are overlaid.

## Build and test

Run from the repository root with Python 3 and a POSIX shell. Git Bash works
on Windows. No external Python packages are required.

```sh
sh tests/test.sh
python build.py
```

The builder validates LF endings, writes a ZIP with `module.prop` at its root
and executable Unix modes for scripts, verifies every entry, and writes a
SHA-256 checksum alongside it in `dist/`. Build outputs are ignored by Git.

The shell tests substitute a fake firewall and network interface. They do
not touch a phone or the host firewall. The underlying UDP and TCP redirect
was verified with one OPPO client on the K60E. The packaged boot service
still requires on-device verification after install.

## Background

The [GSI tethering patch](https://github.com/kkhunter2/lineage_gsi/blob/af6010f/undefined)
sets `usingLegacyDnsProxy` to false. With no legacy DHCP ranges,
[Android netd](https://android.googlesource.com/platform/system/netd/+/refs/tags/android-cts-16.0_r1/server/TetherController.cpp#209)
skips starting dnsmasq. On the affected build no replacement responded at
the hotspot address. This module works around that specific failure. It
requires functioning IPv4 forwarding and access to 1.1.1.1 on port 53.
