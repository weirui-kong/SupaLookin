<p align="center">
  <img src="Docs/Images/icon.png" width="128" alt="Supa Lookin icon">
</p>

<h1 align="center">Supa Lookin</h1>

<p align="center">
  Inspect, edit, and control the UI of running iOS apps from your Mac.
</p>

<p align="center">
  <a href="https://github.com/weirui-kong/SupaLookin/releases/latest"><img src="https://img.shields.io/github/v/release/weirui-kong/SupaLookin" alt="Latest release"></a>
  <a href="https://github.com/weirui-kong/SupaLookin/actions/workflows/ci.yml"><img src="https://github.com/weirui-kong/SupaLookin/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-blue" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/iOS-15%2B-blue" alt="iOS 15 or later">
</p>

![Supa Lookin inspecting a chat app: the view hierarchy on the left, its layers in 3D in the middle, and the selected avatar's layout and constraints on the right](Docs/Images/inspect.webp)

Supa Lookin is built on [Lookin](https://github.com/hughkli/Lookin), the iOS UI inspector created by Li Kai. The macOS app has been rewritten in Swift and introduces a new connection protocol, live device control, and a built-in MCP server for AI agents.

## Features

- **Explore the full hierarchy.** Browse every view and layer in a tree view or an interactive 2D/3D preview you can rotate, zoom, and separate.
- **Edit UI in real time.** Tweak frames, colors, text, fonts, and more in the inspector—changes appear instantly on the device without rebuilding.
- **Demystify layouts.** Read Auto Layout constraints as equations, measure distances between views, and see which properties reference a view.
- **Invoke methods on the fly.** Read properties or call methods on any object directly from the console.
- **Control your device from your Mac.** Live Control streams the screen in real time and forwards your clicks, gestures, and keyboard input.
- **Built for AI agents.** Connect Claude Code, Cursor, or any MCP client to inspect the UI and—once granted control—operate the app directly.
- **Export and share snapshots.** Save the view hierarchy as a standalone document that opens without running the iOS app.

### Live Control

Click, drag, pinch, scroll, and type directly on the live screen. Fully supported on simulators with Xcode 27; physical device capabilities [depend on the iOS version](Docs/Usage.md#what-you-can-operate).

![Live Control showing a conversation in the inspected app as live video](Docs/Images/live-control.webp)

### Console

Select any object in the hierarchy, then enter a property or method name to evaluate it immediately.

<img src="Docs/Images/console.webp" width="700" alt="The console printing an avatar view's background color and next responder">

### AI Agents

The built-in MCP server runs alongside the app. Click **Copy Command** in Settings, run it in your terminal, and start asking your agent about the current screen. See the [MCP server guide](Docs/MCP.md) for details.

<img src="Docs/Images/settings.webp" width="560" alt="Supa Lookin's settings, with the MCP server running">

## Getting Started

### 1. Install the Mac app

1. Download `Supa.Lookin-<version>.dmg` from the [latest release](https://github.com/weirui-kong/SupaLookin/releases/latest) and drag **Supa Lookin** to Applications.
2. Because the app isn't notarized, macOS may report it as damaged. If you downloaded it from this repository's releases, clear the quarantine attribute and reopen it:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/Supa Lookin.app"
   ```

Requires macOS 14 or later.

### 2. Add SPLKServer to your iOS app

To make an app inspectable, embed `SPLKServer`—a lightweight framework that requires zero code changes.

1. Download `SPLKServer.xcframework.zip` from the same release and unzip it.
2. Add `SPLKServer.xcframework` to your app target with **Embed & Sign**.
3. Exclude it from Release builds (it runs automatically whenever embedded). In your target's Build Settings, set **Excluded Source File Names** (`EXCLUDED_SOURCE_FILE_NAMES`) to `SPLKServer*` for the Release configuration.

Requires iOS 15 or later. See the [integration guide](Docs/Integration.md) for Swift Package Manager setup, custom attributes, hooks, and troubleshooting.

> [!NOTE]
> Stock `LookinServer` is not compatible with Supa Lookin. However, both can coexist in the same app since they use different ports.

### 3. Start inspecting

Launch your app on a simulator or a USB-connected device, keep it in the foreground, and open Supa Lookin. Select your app to load its view hierarchy.

Don't have an app handy? Try [SPLK Chat](Demo/SPLKChat/README.md), the demo app featured in the screenshots.

## Documentation

| Guide | Topics |
|---|---|
| [Using Supa Lookin](Docs/Usage.md) | Interface, live editing, Live Control, snapshots, shortcuts |
| [Integrating SPLKServer](Docs/Integration.md) | Setup, Release builds, hooks, troubleshooting |
| [MCP Server](Docs/MCP.md) | Connecting AI agents and available tools |
| [Developing](Docs/Development.md) | Building, architecture, tests, releases |
| [SupaLookin Helper](JailbreakHelper/README.md) | Operating jailbroken devices |

Found a bug or have a suggestion? [Open an issue](https://github.com/weirui-kong/SupaLookin/issues).

## License

- The macOS app is licensed under GPLv3 ([LICENSE](LICENSE)).
- `SPLKServer` (everything under [`Sources/`](Sources)) is derived from LookinServer and licensed under MIT ([Sources/LICENSE](Sources/LICENSE)).

## Acknowledgements

Supa Lookin is built on the shoulders of [Lookin](https://github.com/hughkli/Lookin) by Li Kai and [LookinServer](https://github.com/QMUI/LookinServer) by the QMUI team. Thank you for creating and open-sourcing them.