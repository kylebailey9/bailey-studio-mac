# Bailey Studio for macOS

Native Apple Silicon (arm64) Mac app of Bailey Studio. It is built from the same
source in `bailey-studio/` that the Linux ISO build uses. It does not run the
Linux ISO itself.

## Install with curl

```zsh
curl -fsSL https://github.com/kylebailey9/bailey-studio-mac/releases/latest/download/install.sh | bash
```

The installer downloads the latest release, checks its SHA-256 checksum,
checks the macOS version and the app signature, and copies
`Bailey Studio.app` to `/Applications` (or `~/Applications` when
`/Applications` is not writable). If an older copy exists, it is replaced only
after the new copy passes its checks.

## Notes

- Apple Silicon only. It will not run on an Intel Mac.
- Needs macOS 27.3 or newer.
- The app has a local (ad hoc) signature only, not an Apple Developer ID. If
  you download the app with a browser, Gatekeeper may block it: use
  right-click > Open the first time. The curl installer is not blocked.
- Headless start test:
  `QT_QPA_PLATFORM=offscreen "/Applications/Bailey Studio.app/Contents/MacOS/bailey-studio"`
  starts the app without a window.
