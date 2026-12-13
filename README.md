# LKey

A small, fast Vietnamese input method for macOS (Telex).

## Install

1. Download `LKey-x.y.z.dmg` from [Releases](https://github.com/lamlv2305/lkey/releases), open it and drag LKey to Applications.
2. Open it. LKey is not notarized yet, so macOS blocks the first launch: go to System Settings → Privacy & Security and click **Open Anyway**.
3. Allow LKey in System Settings → Privacy & Security → **Accessibility**. Typing starts a few seconds later.

Press **Option+Z** to switch between Telex (`V` in the menu bar) and English (`E`).
The menu bar icon also has Open at Login and Check for Updates.

LKey updates itself (Sparkle). Because releases are ad-hoc signed, macOS treats each update as a new app:
after an update, remove LKey from the Accessibility list and add it again.

## Layout

- `Sources/LKeyEngine` – the typing engine. Pure Swift, no AppKit, fully unit tested.
- `Sources/LKey` – the menu bar app. Reads keys with a `CGEventTap` and sends the engine's output.
- `Tests/LKeyEngineTests` – engine tests.

## Build

```sh
swift test               # run engine tests
scripts/bundle.sh        # build build/LKey.app (universal, release, ad-hoc signed)
swift scripts/make-icon.swift   # redraw Resources/AppIcon.icns after changing the icon
open build/LKey.app
```

With ad-hoc signing, macOS may ask for Accessibility permission again after each rebuild.

## Release

Push a version tag; the `Release` workflow tests, builds, signs the update and publishes a GitHub release
with `LKey-x.y.z.dmg`, `LKey-x.y.z.zip` (for Sparkle) and `appcast.xml`:

```sh
git tag v0.2.0 && git push origin v0.2.0
```

To build without releasing, run the workflow by hand (Actions → Release → Run workflow);
the zip is kept as a workflow artifact for 7 days.

Updates are signed with an EdDSA key. The private key is in the maintainer's login Keychain (account `lkey`)
and in the `SPARKLE_PRIVATE_KEY` repository secret. Keep a backup: without it, existing installs can't be updated.

## Credits

Inspired by NAKL (Huy Phan) and xvnkb (Dao Hai Lam). LKey is a separate, from-scratch
implementation and contains no code from either project.

## License

MIT. See [LICENSE](LICENSE).
