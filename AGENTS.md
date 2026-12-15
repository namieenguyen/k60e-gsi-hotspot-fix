# K60E Hotspot DNS Fix

This SukiSU module works around a missing hotspot DNS proxy on the Redmi
K60E (`rembrandt`). Read [README.md](README.md) for the affected GSI, privacy
implications, installation steps and recovery procedure.

## Working on the module

- `module/customize.sh` checks the vendor device and required Android tools.
  Keep the device check in both the installer and `module/service.sh`.
- `module/hotspot.sh` contains the shared gateway and NAT functions. Sourcing
  it must leave the firewall unchanged. The service manages the rules,
  `action.sh` reports status and `uninstall.sh` calls cleanup.
- Scope forwarding to IPv4 UDP and TCP port 53 sent to the current gateway
  on `ap0`. The upstream is Cloudflare `1.1.1.1` over plaintext DNS. Keep the
  README, installer, module description and tests in sync with that behavior.
- Install both rules in `K60E_HOTSPOT_DNS` before attaching the PREROUTING
  hook. Detach the hook before deleting the chain. Repeated setup and cleanup
  must preserve unrelated rules. Never flush a shared chain.
- Use Android-compatible shell with `#!/system/bin/sh`. Save module files as
  UTF-8 without a BOM, with LF endings and a final newline.

## Verification

Run from the repository root with a POSIX shell (Git Bash on Windows) and
Python 3. No third-party packages are needed.

```sh
sh tests/test.sh
python build.py
```

The tests use a temporary copy with fake networking commands and a simulated
clock. Extend these mocks when adding network calls or changing the service
lifecycle. Keep host tests isolated from the real firewall. Report on-device
verification separately. For a device check, follow the README and verify
client browsing and Action counters after reboot and a hotspot restart.

## Packaging and releases

Use `module/module.prop` for the module ID, release tag (`version`) and
numeric `versionCode`. Increment both version fields for a new version.
Update `FILES` in `build.py` when changing the packaged file list. The builder
puts `module.prop` at the ZIP root and sets executable modes on the scripts.

Build from the commit being released. Attach the generated `dist/*.zip` and
matching `.zip.sha256` to the GitHub release for that tag. Keep `dist/` out
of Git. GitHub's automatic source archives cannot be installed in SukiSU.
