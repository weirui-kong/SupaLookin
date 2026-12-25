# Optimize memory

## Summary

Supa Lookin often uses several gigabytes, and layer screenshots account for most of what a large hierarchy can take. A 1170×2532 screenshot is 11.3 MB of pixels, and two things multiply that:
- **Every screenshot stays decoded.** Outside fast mode the Mac holds a group screenshot for every layer and a solo screenshot for every expandable one, though the preview draws at most one of the two.
- **Every preview node holds its screenshot, drawn or not.** SceneKit copies an image as soon as it becomes a material's contents, even on a node with zero opacity.

A new switch, "Optimize memory usage", off by default, keeps screenshots compressed until something reads them and gives SceneKit only the ones the preview draws.

## The switch

- **Title**: "Optimize memory usage", the item right below "Show maskView and mask layer" in `SPLKMenuPopoverSettingController`. Both the live window's popover and a `.lookin` document's show it, and both popovers grow by one row.
- **Default**: off. When it's off, everything works as it does today.
- **Stored** in `SPLKPreferenceManager` as `optimizeMemory`, a `SPLKBOOLMsgAttribute` saved under the `UserDefaults` key `optimizeMemory`, like `showMaskItems`. A document window starts from the saved value, and flipping it there affects only that window.
- **Takes effect** at once for the preview, in both directions. For compressed screenshots it takes effect with the next ones that arrive; those already on the Mac stay as they are until a reload.

## Preview nodes

With the switch on, `SPLKDisplayItemNode` sets `diffuse.contents` to the item's screenshot only while its content node is drawn, which is when `renderVisibility()` gives it an opacity of 1. Otherwise the contents are `NSColor.clear`, never `nil`, which makes SceneKit draw the wrong content in some cases.

- The contents are updated whenever the item's visibility changes as well as when its screenshot does, so expanding an item, showing hidden items, and ending a search or focus bring the screenshot back in the same pass.
- The contents are assigned only when the image differs from the one already set. Hovering and selecting then don't decode or copy it again.
- Borders, the selection mask and hit testing don't change.

## Compressed screenshots

With the switch on, a layer screenshot that arrives as `QOI_LZ4` becomes an `NSImage` over a `CGDataProvider` that holds the compressed data and decodes it each time its bytes are asked for. The pixels are freed when the reader is done.

- **API**: `SPLKBridge.detail(_:)` gets a parameter, `decodesScreenshotsOnDemand`, `false` by default. The Mac passes the preference; SPLKServer never uses it.
- **Readers don't change.** The image has the same size, pixels and color space as a decoded one, so export, Copy as PNG, measuring and the MCP screenshot tool work as they are, and `screenshot != nil` still says whether an item has one.
- **Bad data**: a missing or oversized pixel size or empty data gives no image, as today. Data that turns out not to decode is found only when it's read, and draws as transparent.
- **PNG screenshots and `.lookin` documents** keep the images they have today, and gain only from the preview change.
- **Export** reads every screenshot, so it drains an autorelease pool per item to keep one item's pixels at a time.

Nothing changes in the protocol or on the device.

## What it saves

Measured with a standalone SceneKit program on an M5 Pro, with 100 screenshots of 1170×2532, one per node:

| | Off | On |
|---|---|---|
| None drawn | 2.27 GB | 2 MB before any is drawn; up to about 0.5 GB afterwards |
| 20 drawn | about 2.3 GB | 0.55 GB |
| All 100 drawn | 2.36 GB | 1.72 GB |

The 0.5 GB is what the system frameworks keep after images are taken off their nodes. It leveled off at that size as different images were shown and hidden.

The cost is time when screenshots come into view: decoding takes about 2.7 ms for a full-screen one, on the main thread. Showing 20 for the first time took about 180 ms in all, and 100 at once just under a second.

## Strings

| Key | en | zh-Hans |
|---|---|---|
| `Optimize memory usage` | Optimize memory usage | 优化内存 |

## Verification

- **`SPLKModelBridgeTests`**:
  - An on-demand screenshot has the same size and, byte for byte, the same pixels as a decoded one, on repeated reads too.
  - Data that doesn't decode doesn't crash, and an invalid pixel size gives no image.
- **`SupaLookinTests`**:
  - The preference is off by default and is saved.
  - With the switch on, a node holds its screenshot only while its item is drawn, through collapsing, expanding, hidden items and flipping the switch. With it off, the node always holds it.
- **In the app**, with SPLK Chat, for the switch off and on:
  - The preview, export, Copy as PNG, measuring and the MCP screenshot tool give the same results.
  - The memory footprint after the first sync, after expanding everything, and after ten reloads. With the switch on it doesn't keep growing from one reload to the next.
