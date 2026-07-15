# Quality Guidelines

> Frontend quality means native macOS behavior, consistent SwiftUI/AppKit composition, safe state ownership, and preservation of the current Chinese UI.

---

## Overview

The repository has no configured UI test suite, linter, formatter, or preview-only design system. UI changes should be verified by building the Swift package and, when practical, running the macOS app from Xcode or the packaged app flow in `README.md`.

---

## Forbidden Patterns

- Do not introduce a web SPA build step for the native settings/menu UI.
- Do not replace native macOS controls with custom gesture-only elements when `Button`, `Toggle`, `Picker`, `TextField`, or `SecureField` fits.
- Do not create independent store instances in views.
- Do not put icon-only controls in the menu UI without help text. Existing icon buttons use `.help(...)`.
- Do not change Chinese UI copy to English as part of unrelated work.

---

## Required Patterns

- Keep view-local state private with `@State private var`.
- Keep injected observable dependencies explicit in view initializers/properties.
- Use private computed view properties to break up large SwiftUI views, following `SettingsView.shortcutSection`, `launchSection`, `autoDeleteSection`, and `lanSection`.
- For settings controls, write `Binding` adapters that call store setters instead of mutating store internals directly.
- When crossing from AppKit/system callbacks into UI state, hop to the main actor as existing code does in `GlobalHotKeyManager` and `LANWebServer`.

---

## Testing Requirements

For Swift UI code changes, run:

```bash
swift build
```

For package/bundle behavior, `README.md` documents:

```bash
./build-app.sh
```

Use app-level manual checks for behavior such as menu panel positioning, settings window layout, global shortcut registration, launch-at-login state, and LAN access QR/password flow.

---

## Code Review Checklist

- Does the UI still use native SwiftUI/AppKit primitives?
- Are observable stores injected rather than recreated?
- Are settings changes routed through the owning store methods?
- Are icon-only buttons discoverable through `.help(...)`?
- Does the LAN web page still match local API response shapes from `HTTPTypes.swift` and `LANWebServer.swift`?
- Does the change preserve macOS 13 compatibility from `Package.swift`?
