# Integrating SPLKServer

SPLKServer is the framework that lets [Supa Lookin](../README.md) inspect an iOS app. You embed it and it starts by itself: there is nothing to import, call or configure.

- **Requires** iOS 15 or later, UIKit or SwiftUI, on a simulator or a device.
- **Ships as** `SPLKServer.xcframework.zip` with every [release](https://github.com/weirui-kong/SupaLookin/releases/latest), prebuilt for iOS and the iOS Simulator. Everything it uses is linked in.

> [!WARNING]
> SPLKServer runs in any build it's in, uses private iOS APIs, and lets the Mac read and change your app. Keep it out of the builds you ship. See [Keep it out of Release builds](#keep-it-out-of-release-builds).

## Add the framework

### Directly

1. Download `SPLKServer.xcframework.zip` from the [latest release](https://github.com/weirui-kong/SupaLookin/releases/latest) and unzip it.
2. Drag `SPLKServer.xcframework` into your Xcode project.
3. In your app target's **General › Frameworks, Libraries, and Embedded Content**, set it to **Embed & Sign**.

### With Swift Package Manager

Xcode can't add a binary by URL, so declare it in a package of your own, such as a local package in your project. The release notes give the URL and checksum for each version:

```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "DebugTools",
    products: [
        .library(name: "SPLKServer", targets: ["SPLKServer"]),
    ],
    targets: [
        .binaryTarget(
            name: "SPLKServer",
            url: "https://github.com/weirui-kong/SupaLookin/releases/download/v<version>/SPLKServer.xcframework.zip",
            checksum: "<checksum>"
        ),
    ]
)
```

Then add the package's `SPLKServer` library to your app target.

Don't add this repository itself as a package. That was how early versions were integrated, and it is no longer meant for apps.

## Keep it out of Release builds

In your app target's build settings, set **Excluded Source File Names** for the Release configuration, and for any other configuration you ship:

```
EXCLUDED_SOURCE_FILE_NAMES = SPLKServer*
```

This removes both the linking and the embedded framework, whichever way you added it. Keep the `*`: with `SPLKServer.xcframework` alone, Xcode stops linking the framework but still copies it into the app.

To check, build for Release and look inside the app. This should print nothing:

```bash
find <YourApp>.app -name 'SPLKServer*'
```

## Check that it works

Run the app and look for these lines in Xcode's console:

```
SPLKServer - Will launch. Framework version: <version>
SPLKServer - Connected successfully on 127.0.0.1:47264
```

Then open Supa Lookin. Your app is listed while it is in the foreground.

SPLKServer listens on the first free port in its range:

| Where the app runs | Ports |
|---|---|
| Simulator | 47264–47269 |
| Device, reached over USB | 47275–47279 |

These are not stock LookinServer's ports, so both can be in the same app.

## Hooks

Your app can add to what Supa Lookin shows by implementing any of these methods. SPLKServer finds them by name at run time, so they need no import, and they do nothing in builds without the framework.

They are LookinServer's hooks with the prefix `splk_` instead of `lookin_`. If your app also uses stock LookinServer, keep both.

### Show your own attributes

Implement `splk_customDebugInfos` on a `UIView` or `CALayer` subclass. Its `properties` appear in the attribute panel, and `title` replaces the name in the hierarchy.

```swift
extension PriceView {

    @objc func splk_customDebugInfos() -> [String: Any] {
        let setPrice: @convention(block) (NSNumber) -> Void = { [weak self] value in
            self?.price = value.doubleValue
        }
        return [
            "title": "Price \(price)",
            "properties": [
                ["section": "Pricing", "title": "Price", "valueType": "number", "value": price, "retainedSetter": setPrice],
                ["section": "Pricing", "title": "State", "valueType": "enum", "value": state, "allEnumCases": ["a", "b"]],
            ],
        ]
    }
}
```

The returned dictionary can hold:

| Key | Value |
|---|---|
| `title` | The item's name in the hierarchy |
| `properties` | An array of properties, described below |
| `subviews` | An array of extra items to show under this one, for content that isn't made of views. Each has a `title`, and optionally a `subtitle`, `frameInWindow` (an `NSValue` holding a `CGRect`), `properties` and `subviews`. |

Each property has:

| Key | Value |
|---|---|
| `title` | Required. The property's name. |
| `valueType` | Required. One of the types below. |
| `value` | The current value |
| `section` | The card it appears in; `Custom` if left out |
| `retainedSetter` | A block that makes the property editable. SPLKServer keeps it, so capture `self` weakly. |
| `allEnumCases` | For `enum`, the strings to choose from |

| `valueType` | `value` | `retainedSetter` takes |
|---|---|---|
| `string` | `String`, may be left out | `NSString` |
| `number` | `NSNumber` | `NSNumber` |
| `bool` | `NSNumber` | `Bool` |
| `color` | `UIColor`, may be left out | `UIColor` |
| `enum` | `String` | `NSString` |
| `rect`, `size`, `point`, `insets` | `NSValue` | `CGRect`, `CGSize`, `CGPoint`, `UIEdgeInsets` |
| `shadow` | A dictionary with `offset` (`NSValue`), `opacity`, `radius`, and optionally `color` | Not editable |
| `json` | A JSON `String` | Not editable |

In Swift, write the setter as an `@convention(block)` closure, as above. A class and its superclass or extensions can each provide their own: SPLKServer also calls `splk_customDebugInfos_0` to `splk_customDebugInfos_4`.

### Configure the whole app

Implement these as class methods on `NSObject`:

```swift
extension NSObject {

    @objc class func splk_collapsedClassList() -> [String] {
        ["UIStackView", "MyApp.AvatarView"]
    }

    @objc class func splk_colorAlias() -> [String: Any] {
        [
            "Accent": UIColor.systemBlue,
            "Text": ["Primary": UIColor.label, "Secondary": UIColor.secondaryLabel],
        ]
    }

    @objc class func splk_shouldCaptureImageOfView(_ view: UIView) -> Bool {
        !(view is UIVisualEffectView)
    }
}
```

| Method | Effect |
|---|---|
| `splk_collapsedClassList` | Items of these classes, and of their subclasses, start collapsed in the hierarchy |
| `splk_colorAlias` | Names your colors, so the attribute panel shows them by name and offers them in color menus. A nested dictionary makes a group. |
| `splk_shouldCaptureImageOfView:` and `splk_shouldCaptureImageOfLayer:` | Return `false` to skip the screenshots of a view or layer and everything in it. Useful for content that is slow to render. |

To decide for a single view or layer, implement `splk_shouldCaptureImage` on it instead, returning a `Bool`.

### Post a notification

| Notification | Effect |
|---|---|
| `SPLK_Export` | Exports the current hierarchy on the device and opens the share sheet. The file opens in Supa Lookin. |
| `SPLK_RelationSearch` | Also looks in the notification's object for properties that hold views, to show them in the hierarchy |

```swift
NotificationCenter.default.post(name: Notification.Name("SPLK_Export"), object: nil)
```

To find out whether SPLKServer is in the running build, check that `NSClassFromString("SPLK")` isn't `nil`.

## Updating

The Mac app and SPLKServer are released together with the same version number. Different versions generally work together: each side only uses what the other supports, so an older SPLKServer means fewer features. Supa Lookin tells you when your app's SPLKServer is behind.

To update, replace the framework, or change the URL and checksum in your package.

## Troubleshooting

| Symptom | What to check |
|---|---|
| The app isn't listed | It must be running and in the foreground, not paused at a breakpoint. On a device, connect it over USB, unlock it and trust the Mac. |
| No `SPLKServer` lines in the console | The framework isn't in this build. Check that it is set to **Embed & Sign**, and that the build configuration isn't one that excludes it. |
| The console says the ports are unavailable | Several apps with SPLKServer are running. Quit some of them. |
| The app crashes at launch with *Library not loaded* | The framework is linked but not embedded. Set it to **Embed & Sign**. |
| Stock Lookin works but Supa Lookin finds nothing | The app has LookinServer, not SPLKServer. |
| A view's screenshot is missing | It may be too large to render, or skipped by a `splk_shouldCaptureImage` hook. |
