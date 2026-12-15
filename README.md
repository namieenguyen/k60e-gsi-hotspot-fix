# K60E Hotspot DNS Fix

## About

This SukiSU module fixes DNS lookups for devices connected to a Redmi K60E
(`rembrandt`) hotspot. On the affected LineageOS 23.2 GSI with Xiaomi's Android
14 vendor base, the phone tells clients to use the hotspot gateway for DNS,
but nothing answers on port 53.

The module forwards IPv4 DNS queries sent to the current `ap0` gateway on UDP
or TCP port 53 to Cloudflare (`1.1.1.1`). It removes its rules when the hotspot
stops or loses its IPv4 address. IPv4 forwarding must already work, and the
network must allow access to `1.1.1.1` on port 53.

**Privacy** — Cloudflare receives these queries in plaintext, including any
lookups clients send to the gateway to find an encrypted DNS provider. The
module ignores the phone's Private DNS setting. It leaves IPv6, DNS over TLS,
DNS over HTTPS, queries sent directly to other DNS servers and the phone's
own lookups untouched. Private names that require your carrier's or local
network's DNS may fail to resolve.

## Installation

1. Download `k60e_hotspot_dns-v1.0.0.zip` from the
   [v1.0.0 release](https://github.com/namieenguyen/k60e-hotspot-dns/releases/tag/v1.0.0)
   and save it to the K60E without extracting it. SukiSU cannot install
   GitHub's **Source code** archives.
2. In SukiSU Manager, open **Modules**, tap **+** or **Install**, and select
   the ZIP. Make sure the module is enabled, then reboot the phone.
3. Turn on the hotspot and wait a few seconds. Connect a client using DHCP,
   turn off its mobile data and open <https://example.com>. If the client
   cached a DNS failure, reconnect it to Wi-Fi.
4. Tap **Action** on the module in SukiSU Manager to check the gateway
   address, rule status and connection counters. The TCP counter can stay
   at zero if clients use only UDP. Restart the hotspot and repeat the
   browsing and status checks.

To undo the fix, disable or remove the module in SukiSU Manager and reboot.
Do the same if a ROM update restores the hotspot DNS proxy.
