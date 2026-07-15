# Logging Guidelines

> The current application has almost no logging. User-facing status is preferred over console output.

---

## Overview

There is no logging library, `Logger`, `os_log`, or structured logging pattern in the Swift sources. Runtime feedback is surfaced through published state and UI text instead of logs.

Examples:

- `LaunchAtLoginStore` exposes `statusMessage` and `errorMessage`.
- `LANAccessSettingsStore` exposes `statusMessage` and `currentAccessURL`.
- `LANWebServer` exposes `lastErrorMessage`, `isRunning`, and `effectivePort`.

---

## Log Levels

No project log levels exist today. Avoid adding ad hoc `print(...)` statements as a substitute for a logging policy.

---

## Structured Logging

No structured logging format exists. If diagnostics are needed for a future task, decide deliberately whether to use Apple's `os.Logger` and document the convention here at that time.

---

## What to Surface

- Surface actionable setup/service failures through observed store properties so SwiftUI can render them.
  - `LANWebServer.start(port:)` sets `lastErrorMessage` when the listener cannot start.
  - `LaunchAtLoginStore.refreshStatus()` maps `SMAppService` status into Chinese status text.
- Keep local cleanup failures best-effort when they are non-critical.
  - `ClipboardHistoryStore.deleteImageFile(named:)` uses `try?`.

---

## What NOT to Log

- Do not log clipboard contents, copied text, image data, LAN passwords, session cookie values, or UserDefaults payloads.
- Do not add noisy request logging for LAN endpoints unless the task explicitly calls for diagnostics; the current app may handle private clipboard data.
- Do not print generated passwords or local access URLs to stdout; those are displayed in `SettingsView`.
