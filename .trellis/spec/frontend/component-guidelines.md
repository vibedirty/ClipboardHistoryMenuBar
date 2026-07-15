# Component Guidelines

> Components are SwiftUI views composed with native macOS controls and hosted by AppKit where the menu-bar app needs window/status-item behavior.

---

## Overview

The UI is native SwiftUI/AppKit. There are no React/Vue components, CSS modules, Tailwind classes, or storyboard files.

User-facing copy is currently Chinese throughout the app. Preserve that convention for new UI text unless a task explicitly changes localization.

---

## Component Structure

Existing SwiftUI files follow this shape:

- Public/internal primary view at the top.
- Dependencies passed as stored properties, often `@ObservedObject` stores.
- Transient UI-only state as `@State private var`.
- `body` delegates to private computed view properties such as `header`, `footer`, `shortcutSection`, `lanSection`.
- Event handlers are private methods near the bottom, such as `handleCopy(_:)`, `savePort()`, and `showLANMessage(_:)`.
- Small subcomponents are private structs at the bottom of the file.

Examples:

- `MenuBarHistoryView` receives `ClipboardHistoryStore`, `shortcutDescription`, `arrowX`, and `onOpenSettings`.
- `SettingsView` receives all store dependencies in its initializer and initializes draft state from `LANAccessSettingsStore`.
- `CopyableField` and `LANQRCodeView` are private subviews in `SettingsView.swift`.

---

## Props Conventions

- Pass long-lived app state through observable stores owned by `AppDelegate`.
- Pass callbacks as closures for parent-owned actions.
  - `MenuBarHistoryView` receives `onOpenSettings`.
  - `HistoryRow` receives `onCopy`, `onDelete`, and `onFavoriteToggle`.
- Use `let` stored properties for immutable inputs and `@ObservedObject` for externally owned stores.
- Use local `@State` only for view interaction state, not source-of-truth app settings.

---

## Styling Patterns

- Use native SwiftUI styling APIs: `.font(.system(...))`, `.foregroundStyle(...)`, `.buttonStyle(...)`, `.toggleStyle(...)`, `.pickerStyle(...)`, `GroupBox`, `RoundedRectangle`, `Circle`, and SF Symbols through `Image(systemName:)`.
- AppKit shell layout uses fixed/preferred sizes and screen clamping in `StatusBarController`.
- The menu popover uses a custom `NSPanel` hosted with `NSHostingController` and SwiftUI shape/background styling.
- The LAN web UI is embedded as HTML/CSS/JS in `LANWebPages.swift`; keep it self-contained when editing that page.

---

## Accessibility

The current app uses native macOS controls, which provide baseline accessibility. Explicit help text exists on icon-only buttons in `MenuBarHistoryView` via `.help(...)`.

When adding icon-only controls, follow the existing `.help(...)` pattern. When adding textual controls, prefer native `Button`, `Toggle`, `Picker`, `TextField`, and `SecureField` labels over custom gesture-only views.

---

## Common Mistakes

- Do not introduce web frontend conventions into SwiftUI files.
- Do not put persistent settings directly in `@State`; bridge through store setters with explicit `Binding` values as `SettingsView` does.
- Do not make menu-bar UI depend on a normal app window lifecycle; `StatusBarController` owns the status item and panel behavior.
