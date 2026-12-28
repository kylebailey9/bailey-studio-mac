#!/bin/bash
set -euo pipefail

REPO="kylebailey9/bailey-studio-mac"
BASE_URL="https://github.com/${REPO}/releases/latest/download"
ZIP_NAME="BaileyStudio-macOS-arm64.zip"
APP_NAME="Bailey Studio"
CURL_OPTS=(--retry 3 --retry-delay 2 --connect-timeout 20 --speed-limit 1024 --speed-time 60)

TMP_DIR=""
STAGE=""
OLD=""
DEST=""

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

cleanup() {
  if [ -n "$OLD" ] && [ -n "$DEST" ] && [ ! -e "$DEST" ] && [ -e "$OLD" ]; then
    mv "$OLD" "$DEST" 2>/dev/null || true
  fi
  if [ -n "$TMP_DIR" ]; then rm -rf "$TMP_DIR" || true; fi
  if [ -n "$STAGE" ]; then rm -rf "$STAGE" || true; fi
  if [ -n "$OLD" ]; then rm -rf "$OLD" || true; fi
  return 0
}
trap cleanup EXIT

if [ "$(uname -s)" != "Darwin" ]; then
  fail "This installer is for macOS only."
fi
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" != "1" ]; then
  fail "Bailey Studio needs an Apple Silicon Mac (M1 or newer)."
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/bailey-install.XXXXXX")"

echo "Downloading Bailey Studio for macOS..."
curl -fL "${CURL_OPTS[@]}" -o "$TMP_DIR/$ZIP_NAME" "$BASE_URL/$ZIP_NAME" \
  || fail "Download failed. Check your internet connection and try again."
curl -fsSL "${CURL_OPTS[@]}" -o "$TMP_DIR/$ZIP_NAME.sha256" "$BASE_URL/$ZIP_NAME.sha256" \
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
STAGE="$INSTALL_DIR/.$APP_NAME.app.new.$$"
OLD="$INSTALL_DIR/.$APP_NAME.app.old.$$"

rm -rf "$STAGE" "$OLD"
if ! ditto "$APP_SRC" "$STAGE"; then
  rm -rf "$STAGE"
  STAGE=""
  fail "Could not copy the app to $INSTALL_DIR."
fi
if ! codesign --verify --deep --strict "$STAGE" >/dev/null 2>&1; then
  rm -rf "$STAGE"
  STAGE=""
  fail "The copied app failed its signature check. The old app was not touched."
fi

if [ -e "$DEST" ]; then
  mv "$DEST" "$OLD"
fi
if ! mv "$STAGE" "$DEST"; then
  if [ -e "$OLD" ] && [ ! -e "$DEST" ]; then
    mv "$OLD" "$DEST" 2>/dev/null || true
  fi
  OLD=""
  fail "Could not put the app at $DEST. The old app was kept."
fi
STAGE=""
rm -rf "$OLD" || true
OLD=""

echo "$APP_NAME is installed at: $DEST"
if [ "$INSTALL_DIR" = "/Applications" ]; then
  echo "Open it from Applications or Launchpad."
else
  echo "Open it from $INSTALL_DIR."
fi
echo "MAC_APP_INSTALL_OK"
