# Backend Development Guidelines

> Native Swift service, persistence, LAN HTTP, and system-integration conventions for ClipboardHistoryMenuBar.

---

## Overview

This repository is a single-target Swift Package executable for a native macOS 13+ menu bar app. Backend-style work means the local app services under `Sources/ClipboardHistoryMenuBar/`: clipboard capture/persistence, UserDefaults-backed settings stores, Application Support image files, Network.framework LAN HTTP handling, HTTP parsing/DTOs, launch-at-login, and global hotkey integration.

`Package.swift` currently declares one executable target named `ClipboardHistoryMenuBar`, Swift tools version 6.2, `.macOS(.v13)`, and no package dependencies. Preserve that shape unless a task explicitly changes the package model.

---

## Pre-Development Checklist

- [x] Read [Directory Structure](./directory-structure.md) before moving or adding service/store/system files.
- [x] Read [Database Guidelines](./database-guidelines.md) before changing `UserDefaults`, `Codable` models, image files, or persisted keys.
- [x] Read [Error Handling](./error-handling.md) before changing store failure behavior, setup messages, or LAN API responses.
- [x] Read [Logging Guidelines](./logging-guidelines.md) before adding diagnostics.
- [x] Read [LAN Access Guidelines](./lan-access-guidelines.md) before changing LAN URL discovery, status, QR, or listener behavior.
- [x] Read [Quality Guidelines](./quality-guidelines.md) before changing Swift service, persistence, or LAN HTTP behavior.

---

## Guidelines Index

| Guide | Description | Status |
|-------|-------------|--------|
| [Directory Structure](./directory-structure.md) | Flat Swift package layout, service/store boundaries, and LAN server file split | Complete |
| [Database Guidelines](./database-guidelines.md) | Current no-database persistence model: `UserDefaults`, `Codable`, Application Support image files | Complete |
| [Error Handling](./error-handling.md) | Guard/optional/do-catch patterns, Chinese user-facing errors, LAN API status responses | Complete |
| [Logging Guidelines](./logging-guidelines.md) | Current no-logging convention and sensitive clipboard/LAN data restrictions | Complete |
| [LAN Access Guidelines](./lan-access-guidelines.md) | Stable Bonjour URL, DHCP-safe IPv4 fallback, settings/QR, and session-origin contracts | Complete |
| [Quality Guidelines](./quality-guidelines.md) | Swift build validation, main-actor store safety, persistence compatibility, LAN route safety | Complete |

---

## Quality Check

For backend-style changes:

- Verify new code still matches the single-target Swift Package layout in `Package.swift`.
- Check persisted keys, `Codable` shapes, and sanitizers against [Database Guidelines](./database-guidelines.md).
- Check LAN API behavior against [Error Handling](./error-handling.md) and [Quality Guidelines](./quality-guidelines.md).
- Check LAN URL and QR behavior against [LAN Access Guidelines](./lan-access-guidelines.md).
- Run `swift build` for Swift code changes. Documentation-only spec edits can be validated with Trellis context commands.

These guidelines document the current repository conventions with examples from `Package.swift` and `Sources/ClipboardHistoryMenuBar/`; they describe the app as it exists today rather than aspirational architecture.

---

**Language**: All documentation should be written in **English**.
