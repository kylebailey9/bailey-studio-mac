# Bailey Studio for macOS

Native Apple Silicon (arm64) Mac app of Bailey Studio. It is built from the same
source in `bailey-studio/` that the Linux ISO build uses. It does not run the
Linux ISO itself.

## Install with curl

```zsh
curl -fsSL https://github.com/kylebailey9/bailey-studio-mac/releases/latest/download/install.sh | bash
```

The installer downloads the latest release, checks its SHA-256 checksum,
verifies the app signature, and copies `Bailey Studio.app` to `/Applications`
(or `~/Applications` when `/Applications` is not writable).

## Build from source

```zsh
bash ~/BaileyStudioOS/installer/build-mac-app.sh
```

The script builds the app, copies the Qt and audio libraries into the bundle,
fixes all library paths, signs it with a local (ad hoc) signature, runs a
headless start test, and copies `Bailey Studio.app` to `/Applications`.

- Source bundle: `~/BaileyStudioOS/build/mac/Bailey Studio.app`
- App icon: `installer/macos/BaileyStudio.icns` (master image: `icon_master.png`)
- Minimum macOS version: taken from the linked binaries at build time.
  On this Mac it is macOS 27.3.

## Publish a new version

```zsh
bash ~/BaileyStudioOS/installer/publish-mac-app.sh 0.1.0
```

The script packs the app, writes its checksum, creates the public GitHub
release `kylebailey9/bailey-studio-mac` when needed, uploads the files, and
prints the curl install command.

## Notes

- Apple Silicon only. It will not run on an Intel Mac.
- The app has a local signature only. If you copy it to another Mac, Gatekeeper
  may block it. Use right-click > Open the first time. The curl installer does
  not add the Gatekeeper quarantine flag.
- Headless test: `QT_QPA_PLATFORM=offscreen "/Applications/Bailey Studio.app/Contents/MacOS/bailey-studio"`
  starts the app without a window.
