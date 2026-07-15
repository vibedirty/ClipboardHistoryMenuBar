# Error Handling

> Error handling is pragmatic and user-facing: many recoverable operations fail softly, while user-visible service/setup errors become Chinese status messages or HTTP error responses.

---

## Overview

The codebase uses Swift `guard` early exits, optional fallbacks, and limited `do/catch`. There are no project-wide custom error enums today. Most failures are localized to the store or service that owns the operation.

---

## Error Types

- No shared custom error hierarchy exists.
- HTTP parsing uses `RequestParseResult` in `Sources/ClipboardHistoryMenuBar/HTTPTypes.swift` with `.incomplete`, `.invalid`, and `.request(HTTPRequest)`.
- User-visible errors are stored as strings:
  - `LANWebServer.lastErrorMessage`
  - `LaunchAtLoginStore.errorMessage`
  - `SettingsView.lanMessage`

---

## Error Handling Patterns

- Use `guard` to reject invalid input and return `false`, `nil`, or an HTTP 4xx response.
  - `ClipboardHistoryStore.insertRemoteText(_:)` trims input and returns `false` for empty text.
  - `LANWebServer` returns JSON errors such as `invalid_text_payload`, `empty_text`, `invalid_item_id`, or `item_not_found`.
- Use `do/catch` when the platform API throws and the user needs a message.
  - `LaunchAtLoginStore.setEnabled(_:)` catches `SMAppService` errors and assigns `error.localizedDescription`.
  - `LANWebServer.start(port:)` catches `NWListener` startup failures and sets `lastErrorMessage`.
- Use `try?` for best-effort local persistence, cleanup, and resource loading.
  - `ClipboardHistoryStore.loadHistory()` silently returns if stored JSON cannot decode.
  - `ClipboardHistoryStore.removeUnusedImageFiles()` uses `try?` when listing and deleting files.
  - `LANWebServer` uses `try? Data(contentsOf:)` when loading `favicon.png`.

---

## API Error Responses

`LANWebServer.makeResponse(for:)` returns:

- JSON for authenticated API endpoints: `["status": "ok"]` on success or `["error": "..."]` on failures.
- Plain text for generic request errors and missing image files.
- HTML for `/` and `/login`.
- `401` for missing/invalid LAN session cookies, `400` for malformed payloads, `404` for missing items/resources, `413` for oversized requests, and `415` for unsupported image uploads.

`HTTPResponse` factory methods in `HTTPTypes.swift` centralize `html`, `json`, `plainText`, `png`, and `redirect` responses.

---

## Common Mistakes

- Do not introduce a global error framework without a clear cross-cutting need; current errors are owned locally.
- Do not throw from UI button handlers or store setters when the existing convention is to sanitize, update a status message, or return `Bool`.
- Do not expose raw local file paths in HTTP errors. Existing routes use generic `Not found` responses for image lookup failures.
- Keep user-facing app messages in Chinese to match existing UI strings.
