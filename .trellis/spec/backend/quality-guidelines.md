# Quality Guidelines

> Backend-style quality in this repo means preserving native Swift service boundaries, main-actor UI state safety, local persistence compatibility, and lightweight HTTP behavior.

---

## Overview

The project is a small native macOS Swift package. There is no configured test target, linter, or formatter in the repository. The lightweight validation command documented by `README.md` is `swift build`.

---

## Forbidden Patterns

- Do not add third-party server, database, or cross-platform framework dependencies without explicit product direction. `Package.swift` currently has a single executable target and no dependencies.
- Do not move persistence ownership into SwiftUI views. Existing persistence lives in stores such as `ClipboardHistoryStore`, `ShortcutSettingsStore`, and `LANAccessSettingsStore`.
- Do not store clipboard image bytes in `UserDefaults`; use Application Support files as `ClipboardHistoryStore` does.
- Do not block the main actor with long-running network loops. `LANWebServer` uses `NWListener` / `NWConnection` callbacks on a dedicated queue and hops to `MainActor` for state/store access.
- Do not remove safety checks around LAN image paths. The current route rejects names containing `..` or `/` and requires `.png`.

---

## Required Patterns

- Keep UI-observed service/store classes on `@MainActor` when they publish state. Examples: `ClipboardHistoryStore`, `LANAccessSettingsStore`, `LaunchAtLoginStore`.
- Use `@Published private(set)` for state that views observe but should not mutate directly. Examples: `history`, `isRunning`, `currentAccessURL`.
- Use explicit setter methods to sanitize and persist settings. Examples: `setPort(_:)`, `setPassword(_:)`, `setCustomDeleteCount(_:)`.
- Use weak captures in callbacks that outlive the immediate call stack. Examples: `Timer` in `ClipboardHistoryStore`, Combine sinks in `LANWebServer`, panel animations in `StatusBarController`.
- Preserve user-facing Chinese strings unless a task is specifically localization-related.

---

## Testing Requirements

There is no current test suite. For documentation-only changes, validate with Trellis context/package commands. For Swift code changes, run:

```bash
swift build
```

When modifying pure helpers such as `HTTPParser.parseRequest(from:)`, consider adding a Swift Package test target first if the behavior becomes complex.

---

## Code Review Checklist

- Does the change keep the single-target Swift Package layout intact?
- Are persisted keys and encoded shapes backward compatible?
- Are UI-observed mutations happening on the main actor?
- Are LAN endpoints authenticated where needed and returning the existing JSON/plain-text response style?
- Does any new diagnostic path avoid clipboard content, passwords, and session cookies?
