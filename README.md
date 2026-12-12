<p align="center"><img src="assets/icon.png" width="128" alt="Quadrant icon"></p>

# Quadrant

**English** · [한국어](README.ko.md)

A macOS menu bar app that keeps your to-dos in four areas, sorted by **urgency and importance**, and keeps them in sight on desktop widgets and the lock screen.

![The Quadrant board, split into four areas](assets/board.png)

## What it does

| Area | Meaning |
| --- | --- |
| **Tackle First** | Urgent and important. Do it first |
| **Plan Ahead** | Important, not urgent. Set time aside |
| **Respond as Needed** | Urgent, less important. Handle it when it comes up |
| **Do Later** | Neither urgent nor important. Leave it for later |

- **Quick add**: press `⌥⇧Space` anywhere and an input opens under the menu bar icon. Type, pick the area with `Tab`, add with `Enter`. The shortcut can be changed in Settings.
- **Desktop widgets**: registered as native macOS widgets. One shows all four areas, the other shows a single area, and clicking ○ on a widget completes that to-do. With several displays you can gather them on the one you like.
- **Lock screen**: shows the board while the screen is locked. You choose the display (main, a specific one, or all) and the size. Off by default.
- **Board window**: see all four areas at once, move to-dos between them, and restore completed ones.
- To-dos are stored in one file on this Mac (`~/Library/Application Support/Quadrant/state.json`). No account, no server, no network traffic.
- The interface is in English and Korean. It follows macOS by default; switch in Settings > Language.

## Requirements

- macOS 15 or later, Apple silicon or Intel (developed and checked on macOS 27)

## Install

**[Download Quadrant.dmg](https://github.com/terius-yun/quadrant/releases/latest/download/Quadrant.dmg)** (Apple silicon and Intel)

1. Open the DMG and drag Quadrant into Applications.
2. Open Quadrant. macOS will refuse the first time, because the app is not signed with an Apple developer certificate.
3. Go to System Settings > Privacy & Security, scroll down to "Quadrant was blocked", and click **Open Anyway**. This is needed only once.

If you would rather not run an unsigned download, build it yourself. Xcode must be installed.

```sh
git clone https://github.com/terius-yun/quadrant.git
cd quadrant
scripts/build-app.sh        # build/Quadrant.app
scripts/build-dmg.sh        # build/Quadrant.dmg (optional)
open build/Quadrant.app
```

## Usage

| To do this | Do this |
| --- | --- |
| Add a to-do | `⌥⇧Space`, or click the menu bar icon |
| Change the area | `Tab` while typing (`Shift-Tab` goes back) |
| Open the board or Settings, quit | Right-click the menu bar icon |
| Place a widget | Right-click the desktop → Edit Widgets → search for Quadrant |
| Show on the lock screen | Settings → Lock Screen → "Show to-dos on the lock screen" |

## Good to know

- **The lock screen display uses a private macOS API (SkyLight).** macOS has no public way to put anything on the lock screen. A macOS update may break this feature, and for the same reason the app cannot go on the App Store. On a macOS that lacks the needed functions, only this feature is turned off.
- **Anyone can see a locked screen.** With the lock screen display on, your to-dos are visible without a password.
- Widgets follow changes made in the app right away, though macOS may delay them by a few seconds.

## Development

Built with Swift Package Manager, without an Xcode project.

```sh
scripts/test.sh             # tests
scripts/build-app.sh        # build/Quadrant.app
scripts/build-dmg.sh        # build/Quadrant.dmg
swift scripts/make-icon.swift   # redraw the app icon
```

| Folder | Contents |
| --- | --- |
| `Sources/QuadrantModel` | Board, settings and the saved file, shared by the app and the widget |
| `Sources/QuadrantCore` | Store, lock screen layout and drawing |
| `Sources/Quadrant` | The menu bar app (SwiftUI + AppKit) |
| `Sources/QuadrantWidget` | The WidgetKit extension |
| `Tests` | Swift Testing tests |
| `Resources` | App icon and the Korean translation (`ko.lproj`) |

The app's text is written in English in the code; Korean lives in `Resources/ko.lproj/Localizable.strings`. Text outside SwiftUI views goes through `L(...)` so it follows the language chosen in Settings.

## License

[MIT](LICENSE)
