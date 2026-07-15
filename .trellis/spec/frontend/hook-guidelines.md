# Hook Guidelines

> This is not a React project, so there are no hooks. The equivalent stateful UI patterns are SwiftUI property wrappers and Combine subscriptions.

---

## Overview

The codebase uses:

- `@ObservedObject` for externally owned stores injected into views.
- `@State` for view-local interaction state.
- `@Published` in `ObservableObject` stores/controllers for UI-observed state.
- Combine `sink` subscriptions for store-to-service/controller binding.
- SwiftUI `.onReceive` and `.onDisappear` modifiers for view lifecycle behavior.

---

## Stateful UI Patterns

- Use `@ObservedObject` when a view receives a store from the app composition root.
  - `MenuBarHistoryView` observes `ClipboardHistoryStore`.
  - `SettingsView` observes shortcut, launch-at-login, auto-delete, LAN access, and LAN web server stores.
- Use `@State private var` for draft inputs and ephemeral interaction flags.
  - `SettingsView` uses `lanPasswordDraft`, `lanPortDraft`, `revealsPassword`, and `lanMessage`.
  - `ShortcutRecorderView` uses `isRecording`, `errorMessage`, and `eventMonitor`.
  - `MenuBarHistoryView` uses `copiedItemID`, `copiedBadgeTask`, and `isShowingFavorites`.
- Use Combine subscriptions in owner classes, not views, when service behavior should react to store changes.
  - `LANWebServer.bindSettings()` observes `settingsStore.$settings`.
  - `StatusBarController.bindShortcutUpdates()` observes `shortcutStore.$shortcut`.

---

## Data Fetching

There is no frontend data-fetching library. Native UI reads directly from injected stores. The LAN web page uses browser `fetch` inside the JavaScript string in `LANWebPages.swift` to call local endpoints such as `/api/items`, `/api/items/text`, and `/api/items/image`.

---

## Naming Conventions

- SwiftUI state values are nouns or boolean predicates: `isRecording`, `revealsPassword`, `copied`, `lanMessage`.
- Binding adapters are named after the setting they expose, ending in `Binding`, such as `launchAtLoginBinding`, `autoDeleteEnabledBinding`, and `lanEnabledBinding`.
- Combine cancellation storage is named `cancellables`, as in `LANWebServer` and `StatusBarController`.

---

## Common Mistakes

- Do not create React-style `use*` abstractions; this project uses SwiftUI/Combine.
- Do not make a view own a long-lived service. Long-lived stores are created in `AppDelegate` and injected.
- Do not forget to cancel or clean up view-local observers. `ShortcutRecorderView` stops recording in `.onDisappear`.
