# Developing Supa Lookin

- [Requirements](#requirements)
- [Build and run](#build-and-run)
- [Repository layout](#repository-layout)
- [Architecture](#architecture)
- [Tests](#tests)
- [Common tasks](#common-tasks)
- [Releases](#releases)
- [Contributing](#contributing)

## Requirements

- macOS 14 or later, to run the app
- A recent Xcode: the package needs Swift 6.2 or later, and SPLK Chat's project is made with Xcode 27
- For changes to the protocol only: `protoc`, and `protoc-gen-swift` 1.39.0

Dependencies come through Swift Package Manager, so there's nothing else to install: [Sparkle](https://github.com/sparkle-project/Sparkle), the [MCP Swift SDK](https://github.com/modelcontextprotocol/swift-sdk), [FlyingFox](https://github.com/swhitty/FlyingFox) and [swift-protobuf](https://github.com/apple/swift-protobuf).

## Build and run

Open `SupaLookin.xcodeproj` and run the `SupaLookin` scheme. If you aren't on the project's development team, choose yours under Signing & Capabilities, or build with an ad hoc signature as CI does:

```bash
xcodebuild -project SupaLookin.xcodeproj -scheme SupaLookin -configuration Debug -derivedDataPath build CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build
```

To have something to inspect, run [SPLK Chat](../Demo/SPLKChat/README.md) on a simulator. It builds SPLKServer from this repository's sources, so it is also how you try out changes to SPLKServer.

Your build shares its preferences and its MCP port with an installed Supa Lookin. Quit that one first: an iOS app serves one session at a time, and the newest connection wins.

## Repository layout

| Path | Holds |
|---|---|
| `SupaLookin/` | The macOS app, in Swift |
| `SupaLookinTests/` | Its tests |
| `Sources/` | SPLKServer and the code both sides share |
| `Tests/` | The package's tests |
| `Package.swift` | Builds `Sources/`, for the app, the framework, SPLK Chat and the tests. Not for other apps to depend on. |
| `Demo/SPLKChat/` | The demo iOS app |
| `JailbreakHelper/` | The helper that operates jailbroken devices |
| `Scripts/` | Building the framework, generating the protocol, end-to-end tests |
| `spec/` | The design documents behind every larger change |
| `Docs/` | This documentation |

Inside `SupaLookin/`:

| Folder | Holds |
|---|---|
| `Launch`, `Static`, `Read` | The launch window, the live window, and the window for documents |
| `Hierarchy`, `Static/Preview`, `Dashboard` | The tree, the SceneKit preview and the attribute panel |
| `Console`, `Measure`, `Toolbar`, `Preference`, `Export` | What their names say |
| `Connection` | Finding apps, sessions, and who controls the phone |
| `Live`, `Video` | Live Control: input and screen capture |
| `MCP` | The MCP server and its tools |

## Architecture

The macOS app and SPLKServer are separate programs that talk over a local connection.

```mermaid
flowchart LR
    agent["AI agent"] -- "MCP over HTTP<br/>127.0.0.1:47200" --> mcp

    subgraph mac["Supa Lookin (macOS)"]
        ui["Window"]
        mcp["MCP server"]
        arbiter["SPLKControlArbiter"]
        session["SPLKDeviceSession"]
        ui --> session
        mcp --> session
        session --- arbiter
    end

    subgraph ios["Your app (iOS)"]
        server["SPLKServerSession"]
        builders["SPLKServer<br/>hierarchy, attributes, screenshots"]
        server --> builders
    end

    session -- "protocol v2<br/>localhost or USB" --> server
```

### The package's targets

```mermaid
flowchart TD
    SPLKServerSession --> SPLKModelBridge
    SPLKServerSession --> SPLKProtocol
    SPLKServerSession --> SPLKServer
    SPLKModelBridge --> SPLKProtocol
    SPLKModelBridge --> SPLKServer
    SPLKModelBridge --> SPLKImageCodec
    SPLKServer --> SPLKServerSwift
    SPLKServer --> SPLKServerBase
    SPLKServerSwift --> SPLKServerBase
```

| Target | Language | Holds |
|---|---|---|
| `SPLKServerSession` | Swift | The iOS server: listening, answering requests, input |
| `SPLKModelBridge` | Swift | Conversion between the models and protocol messages. Used on both sides. |
| `SPLKProtocol` | Swift | Protocol v2: schema, framing, sessions, transport |
| `SPLKServer` | Objective-C | Lookin's models, and on iOS the code that reads the hierarchy and its attributes |
| `SPLKServerSwift`, `SPLKServerBase` | Swift, Objective-C | Finding which property holds a view |
| `SPLKImageCodec` | C | QOI, for screenshots |

A target holds Swift or Objective-C, not both, and targets can't depend on each other in a circle. New Swift code goes into a target on one side of the Objective-C one.

The macOS app links `SPLKServer` for its models and `SPLKModelBridge`. The server code compiles only for iOS.

### A session

1. SPLKServer starts when the iOS app finishes launching, and listens on `127.0.0.1` in the ranges 47264–47269 (simulator) or 47275–47279 (device).
2. `SPLKConnectionManager` tries every port, directly for simulators and through usbmuxd for devices.
3. Both sides say hello and list their *capabilities*. A feature is used only when both list it, which is how different versions work together.
4. A session has two connections, so that large transfers never hold up small ones: `CONTROL` for requests, events and input, and `BULK` for the hierarchy, details and screenshots.
5. The hierarchy arrives first. Attributes and screenshots follow, layer by layer.

`SPLKControlArbiter` decides who may change the app: the window, or one agent at a time after `take_control`. The person at the Mac can always take control back.

In Live Control, video comes from the Mac's side: the simulator's framebuffer, or the device's screen the way QuickTime mirrors it.

### Read more

| Topic | Spec |
|---|---|
| Protocol | [protocol-v2](../spec/20261109-protocol-v2.md) |
| Changing the protocol without breaking older versions | [protocol-compatibility](../spec/20261125-protocol-compatibility.md) |
| Where SPLKServer comes from, and the `SPLK` names | [splk-server](../spec/20261109-splk-server.md) |
| How it's shipped | [xcframework-only](../spec/20261126-xcframework-only.md) |
| Live Control's window | [m8-modes-ui](../spec/20261110-protocol-v2-m8-modes-ui.md) |
| What can be operated, and what's planned | [control-roadmap](../spec/20261118-control-roadmap.md) |
| How the original Lookin works, by its author (Chinese) | [Lookin 原理及 5 个开发难点](Lookin原理及5个开发难点.md) |

## Tests

CI runs the first two on every push.

**The package**, on the Mac alone:

```bash
swift test --skip SPLKEndToEndTests
```

**The app**:

```bash
xcodebuild -project SupaLookin.xcodeproj -scheme SupaLookin -configuration Debug -derivedDataPath build CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= test
```

**End to end**, against a small demo app on a simulator. Quit Supa Lookin first. Set `SPLK_E2E_UDID` to choose the simulator:

```bash
Scripts/e2e-sim.sh
```

**Live tests** in `SupaLookinTests` need a running app or a device, and are skipped unless an environment variable turns them on. Each file starts with a comment saying what it needs. The variable takes the prefix `TEST_RUNNER_` when you pass it to `xcodebuild`, for example `TEST_RUNNER_SPLK_SCREENSHOT_LIVE=1`.

## Common tasks

**Change the protocol.** Edit `Sources/SPLKProtocol/Schema/splk.proto`, then regenerate the Swift code and commit both. Read [protocol-compatibility](../spec/20261125-protocol-compatibility.md) first: anything an older version would misread needs its own capability.

```bash
Scripts/generate-protocol.sh
```

**Build the framework.** This writes `build/xcframework/SPLKServer.xcframework.zip` and prints its checksum:

```bash
Scripts/build-xcframework.sh
```

**Build the jailbreak helper.** This also updates the copy that the app bundles:

```bash
JailbreakHelper/build.sh
```

**Add user-facing text.** Add the string to both `en.lproj` and `zh-Hans.lproj`.

## Releases

Every push to `master` releases a new version. `release.yml`:

1. raises the patch version of the app and SPLKServer together, commits it and tags it;
2. builds the app, signed ad hoc, and packs it into a DMG;
3. builds `SPLKServer.xcframework.zip`;
4. publishes a GitHub release with both, and the framework's checksum in its notes.

So pull after pushing: the version bump is a new commit on `master`.

## Contributing

[AGENTS.md](../AGENTS.md) holds the project's rules, for people and coding agents alike. In short:

- **Write a spec first** for anything that isn't trivial. See [spec/README.md](../spec/README.md).
- **Keep Lookin's behavior** unless a spec changes it.
- **Write new code in Swift.** Existing Objective-C stays Objective-C, in Lookin's style.
- **Prefix new types with `SPLK`.** Swap the prefix for `LK`, `LKS` or `Lookin` to find a type's origin in Lookin.
- **Comment only what would otherwise mislead a reader.**

`Sources/` is MIT and the app is GPLv3. Don't move code from the app into `Sources/`.
