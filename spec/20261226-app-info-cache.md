# App info cached per app

## Summary

The launch window can show one app twice and leave another out. It happens when two apps are first contacted by a Mac within the same second.

The launch window looks for apps every 1.5 seconds. To avoid fetching each screenshot every time, it sends the identifiers of the app infos it already has, and an app that finds its own identifier among them answers "use your cache". Two things go wrong:

- `SPLKAppInfo`'s identifier is the time in whole seconds when it's first asked for, which is when a Mac first connects. A Mac connects to every app at once, so apps launched before it share an identifier.
- The Mac sends every identifier to every app, and looks the answer up by identifier alone. With a shared identifier it finds the first app's info for both.

## The identifier

`+[SPLKAppInfo getAppInfoIdentifier]` returns a random positive 63-bit number, generated once per launch, as `SPLKAppInfo.h` already describes it.

## The cache

Apps with an older SPLKServer keep their colliding identifiers, so the Mac doesn't rely on identifiers to tell apps apart. A cached app info only counts for the session it came from:

- `fetchAppInfos(withImage:localApps:)` takes the previously found `SPLKInspectableApp`s in place of their infos.
- Each session is only sent the identifier of its own info, if that is at most 8 seconds old, and "use your cache" means that info.
- An app that reconnected has a new session, so its info is fetched again.

Nothing changes in the protocol. By `20261125-protocol-compatibility.md`, this needs no capability.

## Verification

- **`SupaLookinTests`**: two in-memory sessions whose apps share an identifier each keep their own info when it comes from the cache; an info older than 8 seconds isn't offered.
- **In the app**: two apps on two simulators, both launched before Supa Lookin, are both listed, and still are after several refreshes. Checked with the fixed SPLKServer and with the one in release 1.0.21.
