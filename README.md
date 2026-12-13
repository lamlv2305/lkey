# LKey

A small, fast Vietnamese input method for macOS (Telex and VNI).

## Layout

- `Sources/LKeyEngine` – the typing engine. Pure Swift, no AppKit, fully unit tested.
- `Sources/LKey` – the menu bar app. Reads keys with a `CGEventTap` and sends the engine's output.
- `Tests/LKeyEngineTests` – engine tests.

## Build

```sh
swift test               # run engine tests
scripts/bundle.sh        # build build/LKey.app (release, ad-hoc signed)
open build/LKey.app
```

LKey needs Accessibility permission (System Settings → Privacy & Security → Accessibility).
With ad-hoc signing, macOS may ask again after each rebuild.

## Credits

Inspired by NAKL (Huy Phan) and xvnkb (Dao Hai Lam). LKey is a separate, from-scratch
implementation and contains no code from either project.

## License

MIT. See [LICENSE](LICENSE).
