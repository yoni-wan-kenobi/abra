<p align="center">
  <img src="Resources/abra.svg" width="128" height="128" alt="Abra logo">
</p>

<h1 align="center">Abra</h1>

<p align="center">
  Snap macOS windows into place on a customizable grid.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-C9921E?labelColor=1E1A15&logo=apple&logoColor=white" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-6-C9921E?labelColor=1E1A15&logo=swift&logoColor=white" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache%202.0-C9921E?labelColor=1E1A15" alt="Apache 2.0 license"></a>
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#settings">Settings</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

---

Abra lives in your menu bar. Press its shortcut and a grid opens over your screen. Drag across the cells you want, or press a preset key, and the window you were working in snaps into that area.

## Features

- **Drag to snap.** Pick any block of cells and the window fills that part of the screen.
- **Presets.** Save the layouts you use most and give each one a key.
- **Every display.** The grid opens on all your screens. Drag on another screen's grid to move the window there.
- **Yours to shape.** Choose the shortcut, the grid size (up to 12 × 12), and the presets. Changes save right away.
- **Out of the way.** No Dock icon, no extra windows. Abra starts at login and waits in the menu bar.

## Install

Abra is built from source for now. You need macOS 14 or later and Swift 6, from Xcode or the Command Line Tools.

```sh
git clone https://github.com/yoni-wan-kenobi/abra.git
cd abra
scripts/install.sh
```

This builds Abra, installs it to `/Applications`, and opens it. To update later, pull and run `scripts/install.sh` again.

Abra moves windows through the Accessibility API, so macOS asks for access the first time it opens. Turn Abra on in **System Settings › Privacy & Security › Accessibility**.

## Usage

1. With any window in front, press the Abra shortcut (**⌘D** by default).
2. Drag across the grid, or press a preset key.
3. To close without moving anything, press **Esc**, click **✕**, or click anywhere else.

Clicking the menu bar icon also opens the grid. Right-click or Control-click it for **Settings** and **Quit**.

### Default presets

Preset keys snap the window onto the screen under the pointer. Abra starts with these, all full height:

| Key | Area |
| :-: | --- |
| <kbd>S</kbd> | Whole screen |
| <kbd>Q</kbd> | Left half |
| <kbd>W</kbd> | Right half |
| <kbd>1</kbd> | Left third |
| <kbd>2</kbd> | Right two thirds |
| <kbd>3</kbd> | Middle third |
| <kbd>4</kbd> | Right third |

Keys match by position on the keyboard, as labeled on a US layout.

## Settings

Open **Settings** from the menu bar icon.

- **Shortcut.** Click **Record** and press a new combination. It needs ⌘ or ⌃.
- **Overlay grid.** The number of columns and rows in the grid you drag on, from 1 to 12 each.
- **Presets.** Click **+** to add one, drag on its grid to set the area, then record its key. Each preset keeps its own grid size.

## Contributing

Bug reports, ideas, and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) to get set up.

## License

Abra is released under the [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for copyright.
