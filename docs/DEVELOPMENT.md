# Development

Run `./build.sh` from the project root on macOS with a Swift 5.9+ toolchain and a macOS SDK. The build uses Swift 5 language mode and targets macOS 13. No package manager or external libraries are required.

## Source map

| File in Sources | Responsibility |
| --- | --- |
| main.swift | Entry point, language selection and label self-test |
| Accessibility.swift | Window geometry, visible controls and scroll regions |
| Labels.swift | Prefix-free keyboard hints |
| Overlay.swift | Nonactivating panel, hint positioning and grid |
| Shortcuts.swift | Shortcut recording and Carbon registration |
| Controller.swift | Menu, preferences, mode switching, clicks and scrolling |

## Checks

The build runs the label checks without sending input. Repeat them with `build/homerea.app/Contents/MacOS/homerea --test`.

The fixtures in Tests are optional interactive checks. Run them individually on a test desktop with homerea active, default shortcuts, Accessibility enabled and no competing shortcut handlers. They synthesize real keyboard input. Keep the fixture in front until it exits. TestViewport is a visual fixture. Press ⇧⌘L during its three-second window and check that only four visible buttons receive hints.

```sh
xcrun swiftc Tests/TestJump.swift -o build/TestJump
build/TestJump
```

TestClick and TestPair exercise single and paired labels. TestScroll checks J/K and TestJump checks gg and Shift+G. Scroll direction can vary with mouse utilities. Check the J/K setting before diagnosing a failure.

## Packaging

1. Update both version fields in Resources/Info.plist.
2. Run `./build.sh` and test the unpacked build on a Mac. Builds use ad hoc signing by default. For a consistent local identity, set the SIGNING_IDENTITY environment variable or run `git config --local homerea.signingIdentity <certificate-fingerprint>`. Keep the signing key in Keychain. Use Xcode 26 or newer for native Liquid Glass. Developer ID signing and Apple notarization require a separate release process.
3. Copy the tested pair together with `cp dist/homerea-macOS.zip dist/SHA256SUMS downloads/`. Run `(cd downloads && shasum -a 256 -c SHA256SUMS)`.
4. Include both files in the release commit to keep the bundled download current. Attach both files to the GitHub release for the README links. The GitHub Actions workflow checks the build and stores an artifact. It does not publish releases.

To regenerate the icon, run the following from the root.

```sh
mkdir -p build/homerea.iconset
swift scripts/Icon.swift build/homerea.iconset
iconutil -c icns build/homerea.iconset -o Resources/homerea.icns
cp build/homerea.iconset/icon_256x256.png docs/icon.png
```
