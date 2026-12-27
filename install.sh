#!/bin/bash
set -euo pipefail

REPO="kylebailey9/bailey-studio-mac"
BASE_URL="https://github.com/${REPO}/releases/latest/download"
ZIP_NAME="BaileyStudio-macOS-arm64.zip"
APP_NAME="Bailey Studio"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

if [ "$(uname -s)" != "Darwin" ]; then
  fail "This installer is for macOS only."
fi
if [ "$(uname -m)" != "arm64" ]; then
  fail "Bailey Studio needs an Apple Silicon Mac (M1 or newer)."
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/bailey-install.XXXXXX")"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

echo "Downloading Bailey Studio for macOS..."
curl -fL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$TMP_DIR/$ZIP_NAME" "$BASE_URL/$ZIP_NAME" \
  || fail "Download failed. Check your internet connection and try again."
curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 -o "$TMP_DIR/$ZIP_NAME.sha256" "$BASE_URL/$ZIP_NAME.sha256" \
  || fail "Could not download the checksum file."

echo "Checking the download..."
( cd "$TMP_DIR" && shasum -a 256 -c "$ZIP_NAME.sha256" >/dev/null ) \
  || fail "Checksum mismatch. The download is broken. Try again."

mkdir -p "$TMP_DIR/unpacked"
ditto -x -k "$TMP_DIR/$ZIP_NAME" "$TMP_DIR/unpacked" || fail "Could not unpack the app."
APP_SRC="$TMP_DIR/unpacked/$APP_NAME.app"
[ -d "$APP_SRC" ] || fail "The download did not contain $APP_NAME.app."

PLIST="$APP_SRC/Contents/Info.plist"
if [ -f "$PLIST" ]; then
  REQUIRED="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$PLIST" 2>/dev/null || true)"
  if [ -n "$REQUIRED" ]; then
    CURRENT="$(sw_vers -productVersion)"
    IFS=. read -r cur_major cur_minor _ <<< "$CURRENT"
    IFS=. read -r req_major req_minor _ <<< "$REQUIRED"
    cur_major="${cur_major:-0}"
    cur_minor="${cur_minor:-0}"
    req_major="${req_major:-0}"
    req_minor="${req_minor:-0}"
    if [ "$cur_major" -lt "$req_major" ] || { [ "$cur_major" -eq "$req_major" ] && [ "$cur_minor" -lt "$req_minor" ]; }; then
      fail "Bailey Studio needs macOS $REQUIRED or newer. This Mac has macOS $CURRENT."
    fi
  fi
fi

codesign --verify --deep --strict "$APP_SRC" >/dev/null 2>&1 \
  || fail "The downloaded app failed its signature check."
xattr -dr com.apple.quarantine "$APP_SRC" >/dev/null 2>&1 || true

if [ -w /Applications ]; then
  INSTALL_DIR="/Applications"
else
  INSTALL_DIR="$HOME/Applications"
  mkdir -p "$INSTALL_DIR"
fi
DEST="$INSTALL_DIR/$APP_NAME.app"
rm -rf "$DEST"
ditto "$APP_SRC" "$DEST"
codesign --verify --deep --strict "$DEST" >/dev/null 2>&1 \
  || fail "The installed app failed its signature check."

echo "$APP_NAME is installed at: $DEST"
echo "Open it from Applications or Launchpad."
echo "MAC_APP_INSTALL_OK"
