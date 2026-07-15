# Type Safety

> Type safety is standard Swift type safety: concrete model structs/enums, `Codable`, optionals, and explicit bindings.

---

## Overview

This project uses Swift 6.2. There is no TypeScript, schema validation library, or generated API client.

Core data types are strongly typed:

- `ClipboardHistoryItem`, `ClipboardHistoryKind`, and `ClipboardHistorySource` in `ClipboardHistoryItem.swift`.
- `KeyboardShortcut` in `KeyboardShortcut.swift`.
- `AutoDeleteSettings` plus related enums in `AutoDeleteSettingsStore.swift`.
- `LANAccessSettings` in `LANAccessSettingsStore.swift`.
- HTTP DTOs in `HTTPTypes.swift`.

---

## Type Organization

- Place model types near their owning domain. Example: auto-delete enums and settings live in `AutoDeleteSettingsStore.swift`.
- Keep HTTP request/response DTOs in `HTTPTypes.swift`.
- Use enums with `String, Codable` for persisted finite choices, and add `CaseIterable, Identifiable` when a SwiftUI picker iterates over them.
  - `AutoDeleteScheduleMode`
  - `AutoDeletePresetInterval`
  - `AutoDeleteTimeUnit`
  - `AutoDeleteAction`
- Use optional properties for content that depends on item kind, such as `ClipboardHistoryItem.textContent` and `imageFileName`.

---

## Validation

Validation is hand-written with Swift guards and sanitizers:

- `KeyboardShortcut.init?(event:)` rejects missing modifiers and modifier-only keys.
- `LANAccessSettingsStore.clampedPort(_:)` restricts ports to `1024...65535`.
- `LANAccessSettingsStore.sanitizedPassword(_:)` trims empty passwords and regenerates when needed.
- `AutoDeleteSettingsStore` clamps interval values and delete counts through setter methods.
- `LANWebServer` decodes API payloads with `JSONDecoder` and rejects malformed IDs, unsupported image MIME types, missing file names, and invalid base64.

---

## Common Patterns

- Use `guard let` and early returns for optional data from AppKit, UserDefaults, files, and HTTP payloads.
- Use `@discardableResult` on mutating store methods whose success can be meaningful but is not always used. Examples: `removeItem(id:)`, `setFavorite(id:isFavorite:)`, `insertRemoteText(_:)`.
- Use typed `Binding<T>` adapters in SwiftUI instead of passing loosely typed closures for settings.
- Use explicit `CodingKeys` when supporting custom persisted shapes, as in `ClipboardHistoryItem`.

---

## Forbidden Patterns

- Do not use force unwraps or `try!` for normal app flows; the existing code favors guards, optionals, and `try?`.
- Do not represent persisted choices as arbitrary strings when an enum exists or should exist.
- Do not accept unvalidated HTTP/file input. Keep checks like `UUID(uuidString:)`, MIME prefix checks, and image path traversal guards.
