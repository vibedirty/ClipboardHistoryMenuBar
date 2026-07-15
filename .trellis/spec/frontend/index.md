# Frontend Development Guidelines

> Native macOS SwiftUI/AppKit UI conventions for ClipboardHistoryMenuBar.

---

## Overview

This project has no web frontend package, React/Vue app, CSS framework, or TypeScript build step. Frontend work means SwiftUI views, private SwiftUI subviews, AppKit window/status-bar controllers, SF Symbols/native controls, and the embedded LAN HTML/CSS/JS string served by `LANWebServer`.

`Package.swift` defines one macOS 13+ executable target named `ClipboardHistoryMenuBar`, so UI and service code share the same Swift Package target under `Sources/ClipboardHistoryMenuBar/`.

---

## Pre-Development Checklist

- [x] Read [Directory Structure](./directory-structure.md) before adding or moving SwiftUI/AppKit/LAN page files.
- [x] Read [Component Guidelines](./component-guidelines.md) before changing SwiftUI views, private subviews, AppKit hosting, or LAN web UI markup.
- [x] Read [Hook Guidelines](./hook-guidelines.md) before adding SwiftUI property-wrapper state, Combine subscriptions, or lifecycle observers.
- [x] Read [State Management](./state-management.md) before changing shared stores, injected dependencies, or view-local state.
- [x] Read [Type Safety](./type-safety.md) before changing model/DTO/picker/binding types.
- [x] Read [Quality Guidelines](./quality-guidelines.md) before reviewing UI behavior, accessibility, or package compatibility.

---

## Guidelines Index

| Guide | Description | Status |
|-------|-------------|--------|
| [Directory Structure](./directory-structure.md) | SwiftUI view files, AppKit controllers, resources, and embedded LAN page placement | Complete |
| [Component Guidelines](./component-guidelines.md) | SwiftUI component shape, injected stores, callbacks, native styling, accessibility help text | Complete |
| [Hook Guidelines](./hook-guidelines.md) | SwiftUI property wrappers, Combine subscriptions, lifecycle cleanup; no React hooks | Complete |
| [State Management](./state-management.md) | `AppDelegate` composition root, observable stores, derived state, UI-only state | Complete |
| [Type Safety](./type-safety.md) | Swift model/DTO/enums, `Codable`, optionals, bindings, validation guards | Complete |
| [Quality Guidelines](./quality-guidelines.md) | Native macOS behavior, store ownership, accessibility, Chinese UI copy, `swift build` | Complete |

---

## Quality Check

For frontend changes:

- Verify UI code remains native SwiftUI/AppKit and does not introduce a separate web frontend build step.
- Check observable store ownership and `Binding` adapters against [State Management](./state-management.md) and [Component Guidelines](./component-guidelines.md).
- Check lifecycle observers, Combine sinks, and local view state against [Hook Guidelines](./hook-guidelines.md).
- Run `swift build` for Swift UI changes. Use app-level manual checks for panel positioning, settings layout, shortcuts, launch-at-login, and LAN access flows when behavior changes.

These guidelines document the current repository conventions with examples from `Package.swift` and `Sources/ClipboardHistoryMenuBar/`; they describe the app as it exists today rather than aspirational architecture.

---

**Language**: All documentation should be written in **English**.
