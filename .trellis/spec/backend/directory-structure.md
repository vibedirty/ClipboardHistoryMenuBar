# Directory Structure

> Backend-style code in this project means the local app services, persistence stores, LAN HTTP server, parsing, and system integration code inside the Swift package.

---

## Overview

This repository is a single Swift Package executable, not a client/server app. `Package.swift` defines one target named `ClipboardHistoryMenuBar` for macOS 13+ using Swift 6.2. All Swift source files currently live flat under `Sources/ClipboardHistoryMenuBar/`; there are no nested feature folders.

Existing convention docs are light: `AGENTS.md` only points agents to Trellis, and `README.md` describes the app as a native macOS Swift menu bar clipboard history app with no cross-platform framework dependency.

---

## Directory Layout

```text
Package.swift
Sources/ClipboardHistoryMenuBar/
├── ClipboardHistoryMenuBarApp.swift      # app delegate, dependency wiring, Settings scene
├── ClipboardHistoryStore.swift           # clipboard monitoring, history persistence, image files
├── AutoDeleteSettingsStore.swift         # auto-delete domain settings and persistence
├── LANAccessSettingsStore.swift          # LAN access settings, password/session helpers
├── LANWebServer.swift                    # Network.framework HTTP listener and routes
├── HTTPParser.swift                      # HTTP parsing helpers on LANWebServer
├── HTTPTypes.swift                       # request/response DTOs and API payload DTOs
├── LaunchAtLoginStore.swift              # ServiceManagement integration
├── ShortcutSettingsStore.swift           # hotkey setting persistence
├── GlobalHotKeyManager.swift             # Carbon global hotkey registration
└── *View.swift / *Controller.swift       # SwiftUI/AppKit UI layer
Resources/
├── Info.plist
├── AppIcon-1024.png
├── MenuBarIcon.png
└── favicon.png
```

---

## Module Organization

- Keep one primary type per file, named after that type. Examples: `ClipboardHistoryStore.swift`, `LANWebServer.swift`, `LANAccessSettingsStore.swift`.
- Put app composition in `ClipboardHistoryMenuBarApp.swift`. `AppDelegate` owns the long-lived stores and wires dependencies into `StatusBarController`, `SettingsWindowController`, and `LANWebServer`.
- Put local persistence and domain mutations in `*Store` classes. Examples: `ClipboardHistoryStore` owns `history`, pasteboard capture, image file cleanup, and history persistence; `AutoDeleteSettingsStore` owns auto-delete settings and execution timestamps.
- Put LAN web transport in `LANWebServer.swift`, with parser helpers separated into `HTTPParser.swift` and response/request DTOs in `HTTPTypes.swift`.
- Put system integrations in dedicated classes: `GlobalHotKeyManager.swift` for Carbon hotkeys and `LaunchAtLoginStore.swift` for `SMAppService`.

---

## Naming Conventions

- Swift files and primary types use PascalCase.
- Observable service/store types are `final class ...Store: ObservableObject` and are usually `@MainActor` when they publish UI-observed state.
- DTO structs are plain nouns describing the payload, such as `RemoteTextSubmission`, `RemoteImageSubmission`, and `WebHistoryItemPayload`.
- Private helpers stay in the same file as the behavior they support. Examples: `NSImage.pngData` is a private extension at the bottom of `ClipboardHistoryStore.swift`; HTTP helper functions are static methods on `LANWebServer` in `HTTPParser.swift`.

---

## Examples

- `Sources/ClipboardHistoryMenuBar/ClipboardHistoryStore.swift`: canonical domain store with pasteboard monitoring, UserDefaults persistence, file-system cleanup, and bounded history behavior.
- `Sources/ClipboardHistoryMenuBar/LANWebServer.swift`: local HTTP service with Network.framework listener, manual route dispatch, authentication checks, and JSON/plain-text responses.
- `Sources/ClipboardHistoryMenuBar/ClipboardHistoryMenuBarApp.swift`: composition root for shared app state.
