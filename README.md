# Colony releases

Public installers and checksums for [Colony](https://github.com/tmalaca) — no application source
code lives in this repository. Colony's own in-app updater reads the "Releases" of this repo to
check for and install new versions.

## macOS (Apple silicon)

Install or update with one command (verifies `SHA256SUMS-macos-dmg.txt` and avoids browser quarantine):

```sh
curl -fsSL https://raw.githubusercontent.com/tmalaca/colony-releases/main/install-mac.sh | sh
```

Or download `Colony-<version>-arm64.dmg` from [Releases](https://github.com/tmalaca/colony-releases/releases/latest).
Disk images are ad-hoc signed without an Apple Developer ID or notarization, so a browser download
prompts once on first launch: open **System Settings → Privacy & Security → Open Anyway**, or run
`xattr -cr /Applications/Colony.app`.

## Assets per release

- `Colony Setup <version>.exe` + `SHA256SUMS.txt` — Windows installer and checksum
- `Colony-<version>-arm64.dmg` + `SHA256SUMS-macos-dmg.txt` — macOS Apple silicon disk image and checksum
- `Colony-<version>.apk` + `SHA256SUMS-android.txt` — Android companion APK and checksum (when attached)
