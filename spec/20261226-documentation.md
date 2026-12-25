# User and developer documentation

## Summary

Supa Lookin is complete enough for everyday use, so its documentation moves from a stub README to a full set. The macOS app is the subject; SPLKServer appears as what an iOS app needs to be inspected by it.

## Documents

| File | For | Holds |
|---|---|---|
| `README.md` | anyone landing on the repository | what the app does, with screenshots; installing it; a short integration; links to the rest; licenses |
| `Docs/Usage.md` | people using the app | the window, inspecting, editing, the console, Live Control, documents, settings, shortcuts, troubleshooting |
| `Docs/Integration.md` | iOS developers | embedding `SPLKServer.xcframework`, keeping it out of Release builds, the `splk_` hooks, ports, updating, troubleshooting |
| `Docs/Development.md` | contributors | building, repository layout, architecture, tests, regenerating the protocol, releases |
| `Docs/MCP.md` | people connecting AI agents | unchanged in scope; corrected where it no longer matches the app |

- Everything is in English, as the rest of the repository's documentation is.
- The README keeps a short integration section, because Help › Integration Guide opens it.

## Images

- Screenshots live in `Docs/Images/` as WebP, at 2x, in light appearance.
- They show only SPLK Chat, the demo app in this repository, on a simulator. They never show another app, a personal device name, or the MCP token.
- Diagrams are Mermaid blocks, which GitHub renders.

## Release builds

`Docs/Integration.md` gives one way to keep the framework out of an app's Release builds: `EXCLUDED_SOURCE_FILE_NAMES = SPLKServer*` in the Release configuration. The wildcard matters. `SPLKServer.xcframework` alone stops the linking but still embeds the framework.

## Verification

- Every relative link and heading anchor in the documents resolves.
- The Swift samples compile against the iOS Simulator SDK.
- `EXCLUDED_SOURCE_FILE_NAMES = SPLKServer*` is checked on a throwaway app, with the framework added directly and through a SwiftPM `binaryTarget`: Release has neither the link nor the embedded framework, and Debug has both.
