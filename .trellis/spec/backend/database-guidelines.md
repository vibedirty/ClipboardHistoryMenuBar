# Database Guidelines

> This project does not use a database, ORM, schema migrations, or SQL.

---

## Overview

Persistence is local and small-scale:

- Structured settings and history are stored in `UserDefaults`.
- Image clipboard items are stored as PNG files in Application Support.
- Encoded model data uses `Codable` with `JSONEncoder` / `JSONDecoder`.
- There are no migration files. Backward compatibility is handled in model decoding and sanitization functions.

Document and preserve these current patterns unless the task explicitly introduces a real persistence migration.

---

## Persistence Patterns

- Store user settings as `Codable` values encoded into `UserDefaults`.
  - `Sources/ClipboardHistoryMenuBar/ShortcutSettingsStore.swift` stores `KeyboardShortcut` under `clipboard.hotkey.shortcut`.
  - `Sources/ClipboardHistoryMenuBar/AutoDeleteSettingsStore.swift` stores `AutoDeleteSettings` under `clipboard.autoDelete.settings`.
  - `Sources/ClipboardHistoryMenuBar/HistoryCapacitySettingsStore.swift` stores `HistoryCapacitySettings` under `clipboard.historyCapacity.settings`.
  - `Sources/ClipboardHistoryMenuBar/LANAccessSettingsStore.swift` stores `LANAccessSettings` under `clipboard.lanAccess.settings`.
- Store clipboard history as sorted-key JSON data in `UserDefaults`.
  - `ClipboardHistoryStore.persistHistory()` sets `encoder.outputFormatting = [.sortedKeys]` and writes to `clipboard.history.items`.
- Store image payloads outside `UserDefaults`.
  - `ClipboardHistoryStore` writes PNG data atomically under an Application Support directory named `ClipboardHistoryMenuBarImages`.
  - Image history rows reference files by `imageFileName`.

---

## Migration and Compatibility

There is no separate migration runner. Compatibility lives with the model/store:

- `ClipboardHistoryItem.init(from:)` supports legacy text-only rows by reading the old `content` key when `kind` is missing.
- `AutoDeleteSettingsStore.sanitized(_:)` clamps settings loaded from storage.
- `LANAccessSettingsStore.sanitized(_:)` clamps ports, regenerates empty passwords, creates missing session secrets, and ensures `passwordVersion >= 1`.
- `HistoryCapacitySettingsStore.sanitized(_:)` clamps custom capacity values to at least 1 while preserving the default effective limit of 50 non-favorite history items.

When changing persisted shape, add tolerant decoding or sanitization close to the owning model/store instead of creating a new migration subsystem.

---

## Scenario: History Capacity Settings

### 1. Scope / Trigger

- Trigger: changes to the count-based retention policy for clipboard history.
- Owner: `HistoryCapacitySettingsStore` owns persisted capacity preferences; `ClipboardHistoryStore` enforces the resulting limit.
- Storage integration: this is a `UserDefaults`-backed settings contract, not a database migration.

### 2. Signatures

- `HistoryCapacitySettingsStore.settings: HistoryCapacitySettings`
- `HistoryCapacitySettingsStore.effectiveLimit: Int?`
- `HistoryCapacitySettingsStore.setMode(_ mode: HistoryCapacityMode)`
- `HistoryCapacitySettingsStore.setPreset(_ preset: HistoryCapacityPreset)`
- `HistoryCapacitySettingsStore.setCustomCapacity(_ capacity: Int)`
- `ClipboardHistoryStore.webHistoryItems() -> [ClipboardHistoryItem]`

### 3. Contracts

- UserDefaults key: `clipboard.historyCapacity.settings`.
- Default settings: `mode == .preset`, `preset == .fifty`, `customCapacity == 50`.
- `effectiveLimit == nil` means unlimited count-based retention.
- Finite capacity applies only to non-favorite history items; favorite items are protected.
- Capacity enforcement must delete image files for any trimmed image items via the same cleanup path used by manual deletion.
- LAN history must read from the same effective capacity as native history; do not keep a separate hard-coded LAN limit.

### 4. Validation & Error Matrix

- Missing stored settings -> use default settings.
- Corrupt/undecodable stored settings -> use default settings.
- `customCapacity < 1` -> clamp to `1`.
- Unlimited mode -> skip count-based trimming.
- Lowered finite capacity -> remove oldest non-favorite items until the non-favorite count is at or below the limit.

### 5. Good/Base/Bad Cases

- Good: preset 100 with 120 non-favorites and 5 favorites trims 20 oldest non-favorites and keeps all favorites.
- Base: fresh install behaves like the legacy hard-coded 50 non-favorite limit.
- Bad: unlimited mode must not call a legacy fallback that silently caps LAN or native history at 50.

### 6. Tests Required

- Assert default settings produce `effectiveLimit == 50`.
- Assert custom capacity values below 1 are sanitized to 1.
- Assert unlimited mode produces `effectiveLimit == nil`.
- Assert trimming removes oldest non-favorites, preserves favorites, and deletes associated image files.
- Assert `webHistoryItems()` follows the same effective limit, including unlimited mode.

### 7. Wrong vs Correct

#### Wrong

```swift
func webHistoryItems(limit: Int = 50) -> [ClipboardHistoryItem] {
    // Separate fixed defaults drift from user settings.
}
```

#### Correct

```swift
func webHistoryItems() -> [ClipboardHistoryItem] {
    guard let limit = historyCapacitySettingsStore.effectiveLimit else {
        return history
    }
    // Apply the same finite non-favorite limit used by native history.
}
```

---

## Scenario: Image Preview Cache

### 1. Scope / Trigger

- Trigger: SwiftUI history lists render many image rows and row body evaluation must not synchronously load or decode image files.
- Owner: `ClipboardHistoryStore` owns both Application Support image files and the in-memory preview cache.

### 2. Signatures

- `ClipboardHistoryStore.previewImage(for item: ClipboardHistoryItem) -> NSImage?`
- `ClipboardHistoryStore.loadPreviewIfNeeded(for item: ClipboardHistoryItem)`
- `ClipboardHistoryStore.imageData(for item: ClipboardHistoryItem) -> Data?`
- Clipboard copy uses a full-resolution private file load path, not the preview cache.

### 3. Contracts

- Image history rows call `previewImage(for:)` from SwiftUI rendering; that method must be cache-only and must not perform disk I/O.
- Rows trigger `loadPreviewIfNeeded(for:)` from lifecycle hooks such as `onAppear`, allowing the store to load/decode thumbnails outside row body evaluation.
- Preview cache entries are keyed by `imageFileName`.
- The preview cache must be bounded by count and/or total cost.
- Full-resolution image data remains file-backed for copy, LAN image serving, and persistence compatibility.

### 4. Validation & Error Matrix

- Non-image item -> `previewImage(for:)` returns `nil` and `loadPreviewIfNeeded(for:)` is a no-op.
- Missing `imageFileName` -> returns `nil` and does not start loading.
- Preview file missing or unreadable -> no cache entry is inserted.
- Item deleted before async preview load completes -> loaded preview is discarded.
- Image file deleted by store cleanup -> matching preview cache entry is invalidated.

### 5. Good/Base/Bad Cases

- Good: scrolling back to an already loaded image row reuses a cached thumbnail.
- Base: first display shows a fixed-size placeholder until the thumbnail arrives.
- Bad: `HistoryRow.body` calls `NSImage(contentsOf:)` or another synchronous file decode.

### 6. Tests Required

- Assert row preview rendering calls only cache accessors, not full-resolution image loading.
- Assert deleting or trimming image items removes associated preview cache entries.
- Assert copy/export paths still read full-resolution image files.
- Run `swift build` after store or SwiftUI row changes.

### 7. Wrong vs Correct

#### Wrong

```swift
if let image = NSImage(contentsOf: imageURL) {
    Image(nsImage: image)
}
```

#### Correct

```swift
if let image = store.previewImage(for: item) {
    Image(nsImage: image)
}
```

---

## Scenario: Image File Size Metadata

### 1. Scope / Trigger

- Trigger: image history rows need reliable file-size metadata without decoding image files during SwiftUI row rendering.
- Owner: `ClipboardHistoryItem` owns the persisted optional metadata field; `ClipboardHistoryStore` owns populating it from PNG data or stored image files.

### 2. Signatures

- `ClipboardHistoryItem.imageFileSizeBytes: Int?`
- `ClipboardHistoryItem.displayDetail: String`
- `ClipboardHistoryStore.makeImageItem(from:pngData:source:) -> ClipboardHistoryItem?`
- `ClipboardHistoryStore.loadHistory()`

### 3. Contracts

- Persist image file size as PNG byte count in `imageFileSizeBytes` for new local clipboard and remote LAN image items.
- Decode `imageFileSizeBytes` with `decodeIfPresent` so existing history entries remain compatible.
- On history load, backfill missing `imageFileSizeBytes` for image items from the referenced Application Support image file.
- Image row metadata display may use persisted dimensions and file size, but must not synchronously decode image files from SwiftUI row body.

### 4. Validation & Error Matrix

- Existing item missing `imageFileSizeBytes` and file exists -> fill from file resource size and persist history.
- Existing item missing `imageFileSizeBytes` and file is missing/unreadable -> leave nil and continue loading.
- New image fails PNG write -> return nil and do not insert the item.
- Legacy text item -> `imageFileSizeBytes == nil`.

### 5. Good/Base/Bad Cases

- Good: a newly captured image stores `imageWidth`, `imageHeight`, and `imageFileSizeBytes` in the history JSON.
- Base: an older image item without file size gains it after app load if its PNG still exists.
- Bad: `HistoryRow.body` reads image file attributes or decodes `NSImage(contentsOf:)` to build metadata.

### 6. Tests Required

- Assert new image item creation sets `imageFileSizeBytes` to the stored PNG byte count.
- Assert decoding older JSON without `imageFileSizeBytes` succeeds.
- Assert load backfill updates missing file sizes when files exist and leaves missing files unchanged.
- Run `swift build` after model/store changes.

### 7. Wrong vs Correct

#### Wrong

```swift
Text("\(NSImage(contentsOf: imageURL)?.size.width ?? 0)")
```

#### Correct

```swift
Text(item.displayDetail)
```

---

## Naming Conventions

- UserDefaults keys are lower camel-case, dot-separated strings with a `clipboard.` prefix.
  - Examples: `clipboard.history.items`, `clipboard.autoDelete.lastExecutionDate`, `clipboard.lanAccess.settings`.
- Image files are named from their SHA-256 fingerprint with a `.png` extension, as in `ClipboardHistoryStore.makeImageItem(...)`.
- Persisted model structs are `Codable` and normally `Equatable` when settings comparison is useful.

---

## Common Mistakes

- Do not add database or ORM dependencies for the current history/settings scale.
- Do not store binary image data directly in `UserDefaults`; the current pattern stores images as files and keeps only metadata in history.
- Do not remove legacy decoding from `ClipboardHistoryItem` unless you also handle users who already have old `content` records.
- Do not bypass store sanitizers when loading settings; loaded values should be clamped before use.
