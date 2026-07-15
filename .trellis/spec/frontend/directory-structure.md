# Directory Structure

> Frontend code in this project is native macOS UI: SwiftUI views, AppKit controllers/windows, and one embedded LAN web page generated from Swift strings.

---

## Overview

There is no web frontend build system, React app, CSS framework, or asset pipeline. All UI code lives in the same Swift Package target as the services under `Sources/ClipboardHistoryMenuBar/`.

---

## Directory Layout

```text
Sources/ClipboardHistoryMenuBar/
├── MenuBarHistoryView.swift        # SwiftUI popover content and history rows
├── SettingsView.swift              # SwiftUI settings screen and private subviews
├── StatusBarController.swift       # AppKit status item, NSPanel, animation, hosting
├── SettingsWindowController.swift  # AppKit settings window hosting SettingsView
├── LANWebPages.swift               # HTML/CSS/JS strings served by LANWebServer
└── ClipboardHistoryMenuBarApp.swift# Settings scene and app delegate bridge
Resources/
├── AppIcon-1024.png
├── MenuBarIcon.png
└── favicon.png
```

---

## Module Organization

- Keep SwiftUI screen-level views in `*View.swift`.
- Keep AppKit window/status-bar orchestration in `*Controller.swift`.
- Keep small view-only helper structs private in the same file as the parent view.
  - `MenuBarHistoryView.swift` contains private `PopoverArrowShape` and `HistoryRow`.
  - `SettingsView.swift` contains private `CopyableField`, `LANQRCodeView`, and `ShortcutRecorderView`.
- Keep embedded LAN HTML/CSS/JS in `LANWebPages.swift` as methods on `LANWebServer`; this is the current pattern, even though the file is large.

---

## Naming Conventions

- SwiftUI view types use PascalCase and end with `View` when they are reusable or screen-level.
- AppKit orchestrators end with `Controller`.
- Private helper views are marked `private struct` and stay below the primary view.
- View state uses descriptive `@State private var` names such as `copiedItemID`, `isShowingFavorites`, `lanPasswordDraft`, and `revealsPassword`.

---

## Examples

- `Sources/ClipboardHistoryMenuBar/MenuBarHistoryView.swift`: main menu-bar popover UI with private row and shape helpers.
- `Sources/ClipboardHistoryMenuBar/SettingsView.swift`: settings page built from private computed section views and explicit `Binding` adapters to stores.
- `Sources/ClipboardHistoryMenuBar/StatusBarController.swift`: AppKit shell that hosts SwiftUI in an `NSPanel`.
