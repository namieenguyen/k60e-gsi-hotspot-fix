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

## Commit naming

Follow [qoomon's Conventional Commits cheatsheet](https://gist.github.com/qoomon/5dfcdf8eec66a051ecd85625518cfd13).
Write the subject as `<type>: <description>` or `<type>(<scope>): <description>`.

- Use `feat` for feature changes, `fix` for bugs, `refactor` for restructuring,
  `perf` for performance improvements and `style` for formatting.
- Use `test` for tests, `docs` for documentation, `build` for packaging or
  version changes, `ops` for CI or deployment and `chore` for housekeeping.
- An optional scope names the affected area, such as `service` or `installer`.
  Put issue references in the footer, never in the scope.
- Start the description with a lowercase imperative verb and omit the final
  period. Keep Git's default subjects for merges and reverts.
- Separate the subject, optional body and footer with blank lines. Use the
  body to explain why the previous behavior needed to change.
- For breaking changes, add `!` before the colon (as in `feat(action)!:`)
  and include a `BREAKING CHANGE:` footer explaining the impact.

Examples for this module include

- `fix(service): restore DNS rules after Android resets the NAT table`
- `test(hotspot): cover cleanup when ap0 loses its IPv4 address`
- `docs: explain how to verify the release checksum`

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

GitHub Actions tests and builds pull requests targeting `main` and pushes to
`main`. To release, increase `version` (using `vMAJOR.MINOR.PATCH`) and
`versionCode` in `module/module.prop`, then merge the change into `main`.
After the tests pass, the workflow tags that commit and publishes the module
ZIP and its `.zip.sha256` checksum on GitHub. Every successful build also
uploads these files as workflow artifacts.

Keep `dist/` out of Git. GitHub's automatic source archives cannot be installed
in SukiSU.
