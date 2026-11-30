#!/bin/sh
set -eu

# Install or update Colony on macOS from the public release repository.
# Downloads via curl (no browser quarantine attribute), verifies SHA-256
# against SHA256SUMS-macos-dmg.txt, and replaces /Applications/Colony.app.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/tmalaca/colony-releases/main/install-mac.sh | sh
#   curl -fsSL https://raw.githubusercontent.com/tmalaca/colony-releases/main/install-mac.sh | sh -s -- v4.1.1

REPO="${COLONY_RELEASE_REPO:-tmalaca/colony-releases}"
INSTALL_DIR="${COLONY_INSTALL_DIR:-/Applications}"

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This installer is for macOS only." >&2
  exit 1
fi

ARCH="$(uname -m)"
case "$ARCH" in
  arm64) DMG_ARCH="arm64" ;;
  x86_64) DMG_ARCH="x64" ;;
  *)
    echo "Unsupported macOS architecture: $ARCH" >&2
    exit 1
    ;;
esac

TAG="${1:-${COLONY_VERSION:-}}"
if [ -z "$TAG" ]; then
  TAG="$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
    | sed -n 's/.*"tag_name":[[:space:]]*"\([^"]*\)".*/\1/p' \
    | head -n 1)"
fi

if [ -z "$TAG" ]; then
  echo "Could not determine the latest Colony release from $REPO." >&2
  exit 1
fi

VERSION="${TAG#v}"
DMG_NAME="Colony-${VERSION}-${DMG_ARCH}.dmg"
BASE_URL="https://github.com/$REPO/releases/download/$TAG"

TMPDIR_BASE="${TMPDIR:-/tmp}"
TMPDIR_BASE="${TMPDIR_BASE%/}"
TMPDIR_WORK="$(mktemp -d "${TMPDIR_BASE}/colony-install.XXXXXX")"
MOUNT_DIR="$TMPDIR_WORK/mount"
mkdir -p "$MOUNT_DIR"

cleanup() {
  hdiutil detach "$MOUNT_DIR" -force -quiet >/dev/null 2>&1 || true
  rm -rf "$TMPDIR_WORK"
}
trap cleanup EXIT INT TERM

echo "Downloading Colony ${VERSION} (${DMG_ARCH})..."
if ! curl -fL --progress-bar "$BASE_URL/$DMG_NAME" -o "$TMPDIR_WORK/$DMG_NAME"; then
  if [ "$DMG_ARCH" = "x64" ]; then
    echo "No Intel (x64) disk image was published for $TAG. Colony macOS releases target Apple silicon." >&2
  fi
  exit 1
fi

echo "Verifying SHA-256 checksum..."
curl -fsSL "$BASE_URL/SHA256SUMS-macos-dmg.txt" -o "$TMPDIR_WORK/SHA256SUMS-macos-dmg.txt"
EXPECTED="$(awk -v file="$DMG_NAME" '$2 == file { print $1; exit }' "$TMPDIR_WORK/SHA256SUMS-macos-dmg.txt")"
if [ -z "$EXPECTED" ]; then
  echo "Checksum entry for $DMG_NAME not found in SHA256SUMS-macos-dmg.txt." >&2
  exit 1
fi

ACTUAL="$(shasum -a 256 "$TMPDIR_WORK/$DMG_NAME" | awk '{ print $1 }')"
if [ "$ACTUAL" != "$EXPECTED" ]; then
  echo "SHA-256 mismatch for $DMG_NAME!" >&2
  echo "  expected: $EXPECTED" >&2
  echo "  actual:   $ACTUAL" >&2
  exit 1
fi

echo "Installing to ${INSTALL_DIR}/Colony.app..."
hdiutil attach "$TMPDIR_WORK/$DMG_NAME" -nobrowse -readonly -mountpoint "$MOUNT_DIR" -quiet

TARGET="$INSTALL_DIR/Colony.app"
if [ -w "$INSTALL_DIR" ]; then
  rm -rf "$TARGET"
  ditto "$MOUNT_DIR/Colony.app" "$TARGET"
  xattr -cr "$TARGET" 2>/dev/null || true
else
  sudo rm -rf "$TARGET"
  sudo ditto "$MOUNT_DIR/Colony.app" "$TARGET"
  sudo xattr -cr "$TARGET" 2>/dev/null || true
fi

echo "Colony ${VERSION} installed to ${TARGET}."
echo "Open it from Applications or run: open -a Colony"
