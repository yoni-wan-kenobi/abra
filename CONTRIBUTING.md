# Contributing to Abra

Thanks for helping out. Bug reports, ideas, and pull requests are all welcome.

## Reporting bugs

Open an issue and include:

- your macOS version
- your display setup (how many screens, and which one the window was on)
- the app whose window didn't snap the way you expected
- what you did, what you expected, and what happened instead

## Getting set up

You need macOS 14 or later and Swift 6, from Xcode or the Command Line Tools.

```sh
git clone https://github.com/yoni-wan-kenobi/abra.git
cd abra
scripts/install.sh
```

`scripts/install.sh` builds Abra, installs it to `/Applications`, and relaunches it. Run it again after each change.

The first time it runs, it also creates a self-signed code signing certificate called "Abra Local Signing" in your login keychain (`scripts/make-cert.sh`). Every build is signed with it, so macOS keeps Abra's Accessibility permission from one build to the next instead of asking again.

Abra moves windows through the Accessibility API. On first launch, grant access in System Settings › Privacy & Security › Accessibility.

Other scripts (the build scripts need the certificate, so run `scripts/install.sh` or `scripts/make-cert.sh` once first):

| Script | What it does |
| --- | --- |
| `scripts/build-app.sh` | Builds `build/Abra.app` without installing it |
| `scripts/make-dmg.sh` | Builds the `build/Abra.dmg` installer |
| `scripts/test.sh` | Runs the tests |

## Project layout

| Path | Contents |
| --- | --- |
| `Sources/AbraCore` | Grid math, presets, settings, and screen geometry. No AppKit, so it's fully unit tested. |
| `Sources/Abra` | The app: menu bar item, overlay, Settings window, global shortcut, and window moving |
| `Tests/AbraCoreTests` | Tests for `AbraCore`, written with Swift Testing |
| `Resources` | `Info.plist`, app and menu bar icons, and the logo |
| `scripts` | Build, install, packaging, and test scripts |

## Running tests

```sh
scripts/test.sh
```

Extra arguments go to `swift test`, so `scripts/test.sh --filter GridTests` runs a single suite. Use the script instead of plain `swift test`: with only the Command Line Tools installed, the tests don't build without the flags it adds.

## Pull requests

- Keep each pull request to one change.
- When you change `AbraCore`, add or update its tests.
- Run `scripts/test.sh`, then try the change in the installed app.
- Write commit messages as a short imperative sentence, like "Show the Quit menu on Control-click".
- In the description, say what changed and why. Add a screenshot or recording for anything visual.

## License

By contributing, you agree that your contributions are licensed under the [Apache License 2.0](LICENSE).
