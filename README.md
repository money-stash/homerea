[English](README.md) · [🇺🇦 Українська версія](README.uk.md)

<div align="center">
  <img src="docs/icon.png" alt="" width="96">
  <h1>homerea</h1>
  <p><strong>An independent Homerow alternative for macOS. Click buttons and scroll with the keyboard.</strong></p>
  <p>macOS 13+ · Apple Silicon &amp; Intel · Swift + AppKit</p>

  <a href="https://github.com/money-stash/homerea/releases/latest/download/homerea-macOS.zip"><strong>Download for Mac ↓</strong></a> ·
  <a href="README.uk.md"><strong>Читати українською</strong></a> ·
  <a href="#build-from-source">Build from source</a>
</div>

<br>

![Yellow letter hints below controls in a sample reading list](docs/hints.png)

Press **⇧⌘L** to label the controls in your active window. Type the letters under the one you want. In the example above, **K** opens the first book and **SA** shares the last one.

## Install

1. [Download homerea for Mac](https://github.com/money-stash/homerea/releases/latest/download/homerea-macOS.zip), unzip it and move **homerea.app** to **Applications** before opening it.
2. Quit any other utility using **⇧⌘L** or **⇧⌘J**, including KeyTap or Homerow. Open homerea and look for its name in the menu bar.
3. In **System Settings → Privacy & Security → Accessibility**, enable **homerea**. If missing, click **+** and select the app in Applications.

**First launch.** This release uses a self-signed certificate and hasn't been notarized by Apple. macOS may block the downloaded copy. You can [build it locally](#build-from-source). Only if you trust the download, use **Open Anyway** under **Privacy & Security** after attempting to open it. [SHA-256 checksum](https://github.com/money-stash/homerea/releases/latest/download/SHA256SUMS)

## Keyboard guide

| Action | Keys |
| --- | --- |
| Show click hints | **⇧⌘L** |
| Click a control | Type its hint, e.g. **A** or **SS** |
| Reach a spot without a hint | **Space** in click mode, then select a large cell and a smaller one |
| Correct a partial hint | **Delete** |
| Toggle scrolling | **⇧⌘J** |
| Scroll down / up | **J** / **K** |
| Jump to the top / bottom | **gg** within one second / **⇧G** |
| Leave either mode | **Esc** |

![Scroll mode keyboard reminder](docs/scroll.png)

## Make it yours

<img src="docs/settings.png" alt="Shortcut recorder, scroll direction, speed and hint size" width="335" align="right">

Open **homerea → Settings** in the menu bar. Click either shortcut and press the new combination. Include at least one of **⌘**, **⌥** or **⌃**. Press **Esc** to cancel.

Pick **Yellow**, **Dark** or **Liquid Glass** for click hints. Liquid Glass uses the native effect on macOS 26+ and a frosted background on earlier systems.

Choose a hint size from 9 to 14 pt, adjust the scroll speed or swap J and K. Settings are saved on this Mac. Key positions follow a US keyboard even when you switch input languages.

To start at login, add homerea to **Login Items** in System Settings.

<br clear="right">

## Privacy and limitations

homerea reads control positions through macOS Accessibility and sends clicks and scroll events locally. It has no network client, analytics or screen recording requirement. The screenshots use a sample window.

- Hints are limited to the active window on the display showing the largest part of it. Custom controls can be missing. Use the grid for those.
- Scrolling targets the largest detected scroll area. On very long or continuously loading pages, a jump may stop at the end of the loaded content.
- If an update stops responding, quit homerea, remove and re-add it under Accessibility, then reopen it.

## Build from source

With Xcode or the Xcode Command Line Tools installed, run these commands from the repository root.

```sh
./build.sh
open build/homerea.app
```

The script builds both architectures, signs locally, runs label tests and produces a ZIP and checksum in `dist/`. Move the app to its permanent location before granting Accessibility access. See [development notes](docs/DEVELOPMENT.md) for testing and packaging.

Inspired by Homerow and Vim. homerea is an independent app and runs without either tool or REA.
