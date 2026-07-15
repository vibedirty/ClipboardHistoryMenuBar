# State Management

> State is managed with `ObservableObject` stores, SwiftUI property wrappers, and AppKit controllers. There is no external state management library.

---

## Overview

`AppDelegate` in `ClipboardHistoryMenuBarApp.swift` is the composition root. It creates shared stores once:

- `ShortcutSettingsStore`
- `LaunchAtLoginStore`
- `AutoDeleteSettingsStore`
- `LANAccessSettingsStore`
- `ClipboardHistoryStore`
- `LANWebServer`

These objects are injected into SwiftUI views and AppKit controllers.

---

## State Categories

- Persistent domain state:
  - `ClipboardHistoryStore.history`
  - `AutoDeleteSettingsStore.settings`
  - `HistoryCapacitySettingsStore.settings`
  - `ShortcutSettingsStore.shortcut`
  - `LANAccessSettingsStore.settings`
- Derived/read-only state:
  - `ClipboardHistoryStore.favoriteItems`
  - `AutoDeleteSettingsStore.effectiveInterval`, `intervalDescription`, and `actionDescription`
  - `HistoryCapacitySettingsStore.effectiveLimit` and `capacityDescription`
  - `LANAccessSettingsStore.currentAccessURL` and `statusMessage`
- UI-only state:
  - `MenuBarHistoryView.isShowingFavorites`
  - `SettingsView.lanPasswordDraft`
  - `CopyableField.copied`
- AppKit shell state:
  - `StatusBarController.panel`, `currentArrowX`, and `isClosingPanel`

---

## When to Use Global State

Use shared store state when data must outlive a view, persist to disk, or drive multiple UI/service consumers. Examples:

- Clipboard history is shared by the menu popover and LAN API, so it lives in `ClipboardHistoryStore`.
- LAN access settings are shared by `SettingsView` and `LANWebServer`, so they live in `LANAccessSettingsStore`.
- Shortcut settings are shared by settings UI and global hotkey registration, so they live in `ShortcutSettingsStore`.

Use `@State` for draft fields, local toggles, and temporary feedback that can be recreated with the view.

---

## Server State

There is no remote server state for the native app. The app hosts a local LAN HTTP server. Its API reads/writes the same in-process stores that SwiftUI uses.

The embedded LAN page keeps its own browser-side state inside `LANWebPages.swift`, then synchronizes manually with endpoints exposed by `LANWebServer`.

---

## Common Mistakes

- Do not duplicate persistent store state inside SwiftUI views. Use `Binding` adapters to call store setters.
- Do not mutate `@Published private(set)` state from outside its owning store.
- Do not create separate instances of stores in views; use the objects from `AppDelegate`.
- Do not assume LAN API state is separate from native UI state. Both operate on the same `ClipboardHistoryStore`.
