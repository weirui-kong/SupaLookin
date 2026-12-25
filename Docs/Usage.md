# Using Supa Lookin

This guide covers the Mac app. Your iOS app needs [SPLKServer](Integration.md) before it can be inspected.

- [Open an app](#open-an-app)
- [The window](#the-window)
- [Explore the hierarchy](#explore-the-hierarchy)
- [Edit attributes](#edit-attributes)
- [Measure distances](#measure-distances)
- [Console](#console)
- [Live Control](#live-control)
- [Documents](#documents)
- [Settings](#settings)
- [Shortcuts](#shortcuts)
- [Troubleshooting](#troubleshooting)

## Open an app

Run your app on a simulator, or on a device connected over USB, and keep it in the foreground. If Supa Lookin finds one app when it opens, it inspects it right away. Otherwise it lists every app it finds, with a screenshot of each: click one.

To switch to another app later, click **Select App** in the toolbar. If your app disconnects, for example when you rebuild it, Supa Lookin reconnects by itself once it's running again.

## The window

![Supa Lookin's window: hierarchy, preview and attribute panel](Images/inspect.webp)

- **Left, the hierarchy**: every view and layer as a tree. Gray text next to a class name is the property that holds the view, or the view controller it belongs to. Dimmed items are hidden in the app.
- **Middle, the preview**: the same items as layers, in 2D or 3D.
- **Right, the attributes** of the selected item, grouped into cards.

The toolbar, from left to right:

| Item | Does |
|---|---|
| Mode | Switches between Inspect and Live Control |
| Reload | Fetches the current screen again. The window doesn't follow the app by itself. |
| Fast Mode | Fetches only the items that are expanded. Faster on large screens, but parts you haven't expanded may be out of date. |
| Select App | Switches to another app |
| 2D / 3D | Changes the preview |
| Free Rotation | Lets the 3D preview turn vertically as well as horizontally |
| View | Display options, described below |
| Zoom | Scales the preview |
| Measure | Measures the distance between two items |
| Console | Shows the console |

The **View** menu in the toolbar holds:

- **Show layer outline**, **Show hidden UIView and CALayer**, **Show maskView and mask layer**: what the preview draws.
- **Optimize memory usage**: keeps screenshots compressed until they're needed. Turn it on for large hierarchies. Showing many layers at once takes slightly longer.
- **Screenshot format**: how the app sends screenshots.
- **Item separation**: how far apart the layers are in 3D.

## Explore the hierarchy

- **Select** an item by clicking it in the hierarchy or in the preview. Hold ⌘ to select an item behind others in the preview.
- **Expand or collapse** by double-clicking a layer, or with the arrow keys. **View › Hierarchy Depth** (⌘1 to ⌘5) does it for the whole tree.
- **Rotate** the 3D preview by dragging it. **Move** it by holding Space while dragging.
- **Find** an item with the filter at the bottom left (⌘F). It matches the names in the tree, class and property names included, and memory addresses.

Right-click an item for more:

| Command | Does |
|---|---|
| Focus | Shows only this item and what's in it |
| Print | Prints the item in the console |
| Reload layer / Reload layer and its children | Updates only this part |
| Expand recursively, Expand 3 / 5 / 10 levels, Collapse children | Changes how much of the tree is open |
| Hide screenshot this time / forever… | Takes a layer that's in the way out of the preview |
| Export screenshot…, Copy as PNG | Saves or copies the item's image |

## Edit attributes

Change a value in the attribute panel and press Return. The app updates right away. Changes last until your app sets the value again or restarts, and your source code isn't touched.

If a value jumps back, your app is probably setting it again, for example in `layoutSubviews`.

- The search field at the top finds attributes and methods by name.
- The **…** button on a card hides attributes you don't need. The **+** button at the top adds them back.
- The **Relation** card lists the properties that point to this view.
- The **AutoLayout** card lists constraints as equations. Gray ones don't affect this view's layout.

Your app can add its own attributes and name its colors. See [Hooks](Integration.md#hooks).

## Measure distances

Select an item, then hold ⌥ and move the pointer over another one. The panel on the right shows the distances between them. The **Measure** button does the same without holding the key.

## Console

<img src="Images/console.webp" width="700" alt="The console with two results">

Open the console from the toolbar, select an item, and type a property or method name. The green text at the start of the line is the object it's sent to. Click it to pick another object, such as one that was just returned.

Methods that take arguments aren't supported.

## Live Control

![Live Control](Images/live-control.webp)

Choose **Live Control** from the mode menu (⌃⌘L). The window shows the phone's screen as live video, and what you do on it happens in the app. Choose **Inspect** (⌃⌘I) to go back. The hierarchy reloads to match the new screen.

| On the Mac | On the phone |
|---|---|
| Click, drag | Tap, drag |
| Scroll | Drag with one finger |
| Pinch, rotate on the trackpad | Pinch, rotate |
| ⌥-drag | Two fingers, mirrored around the center |
| Type | Types into the focused field |
| Device › Home, Lock, Shake | The same |

When an AI agent takes control over [MCP](MCP.md), the window switches to this view too, but only shows what the agent does. To stop it, choose **End Takeover** from the mode menu (⌃⌘.).

### What you can operate

| Target | Watch | Operate |
|---|---|---|
| Simulator, Xcode 27 or later | Yes | Everything, including the keyboard, system alerts and the home screen |
| Simulator, Xcode 26 | Yes | The app only |
| Device, iOS 27 or later | Yes | Not yet |
| Device below iOS 27, jailbroken, with the [SupaLookin Helper](../JailbreakHelper/README.md) | Yes | Everything, while unlocked |
| Other devices | Yes | No |

This is about Live Control. Inspecting and editing work on all of them.

The first time you watch a device, macOS asks for camera access, because it treats a mirrored iPhone screen as a camera. The device may reconnect once.

## Documents

**File › Export…** saves the hierarchy, with its screenshots and attributes, as a `.supalookin` file. Anyone with Supa Lookin can open it without the iOS app, so it suits bug reports. A document can't be edited or operated.

**File › Copy to New Window…** opens the current state in a separate window, to compare it with a later one.

Lookin's `.lookin` documents open too, but can't be saved in that format.

## Settings

Open **Supa Lookin › Settings…** (⌘,).

| Setting | |
|---|---|
| Appearance | Light, dark, or the system's |
| Color Format | RGBA, such as `(255, 12, 34, 0.5)`, or HEX, such as `#7e7e7eff` |
| Image contrast | A stronger color for the selected layer |
| Double click | Expands a layer, or focuses on it |
| MCP Server | Lets [AI agents](MCP.md) connect |

## Shortcuts

| | |
|---|---|
| ⌘R | Reload |
| ⌘F | Filter the hierarchy |
| ⌘1 – ⌘5 | Hierarchy depth, from collapsed to fully expanded |
| ⌘+ / ⌘− | Zoom the preview |
| ⌘[ / ⌘] | Bring layers closer / spread them apart |
| ↑ ↓ | Select the previous / next item |
| ← → | Collapse / expand the selected item |
| ⌘-click | Select through the layers in front |
| Space-drag | Move the preview |
| ⌥ | Measure while held |
| ⌃⌘I / ⌃⌘L | Inspect / Live Control |
| ⌃⌘. | End an agent's takeover |
| ⇧⌘H, ⌘L, ⌃⌘Z | Home, Lock, Shake, in Live Control |

## Updating the app

Download new versions from the [releases page](https://github.com/weirui-kong/SupaLookin/releases/latest) and replace the app.

> [!WARNING]
> **Check for Updates…** doesn't find new versions of Supa Lookin yet. It still reads the original Lookin's update feed.

## Troubleshooting

| Symptom | What to do |
|---|---|
| macOS says the app is damaged | See [installing the Mac app](../README.md#1-install-the-mac-app). |
| Your app isn't listed | Go through the [integration guide's troubleshooting](Integration.md#troubleshooting). |
| Requests time out | The app is paused at a breakpoint, busy on its main thread, or in the background. |
| The window doesn't match the phone | Click **Reload**. |
| A layer's image is missing | It was hidden from the right-click menu, is too large, or the app opted it out. |
| Live Control shows no video for a simulator | Xcode and the simulator's runtime must be installed. |
| Live Control shows no video for a device | Unlock it, trust the Mac, and allow Supa Lookin in **System Settings › Privacy & Security › Camera**. |
