# Configurable History Capacity

## Goal

Allow the user to configure how many clipboard history items are retained, replacing the current hard-coded limit of 50 non-favorite items with a persisted setting exposed in the settings window.

## What I Already Know

* User wants "历史容量可配置".
* Current history capacity is hard-coded as `maxHistoryCount = 50` in `Sources/ClipboardHistoryMenuBar/ClipboardHistoryStore.swift`.
* Current overflow behavior preserves favorite items and removes the oldest non-favorite items when the non-favorite count exceeds the limit.
* The settings window already has sections for shortcut, launch at login, auto-delete, and LAN access.
* `AutoDeleteSettingsStore` provides an existing pattern for persisted settings, sanitization, and custom numeric inputs.
* README currently documents "最近 50 条历史会保存在本地 UserDefaults", so documentation should be updated if the default remains configurable.

## Assumptions (Temporary)

* The default capacity should stay at 50 for backwards-compatible behavior.
* Favorites should continue to be protected from capacity trimming.
* Reducing the capacity should trim old non-favorite items immediately.
* Unlimited capacity is included by user choice; UI copy should make the storage implication understandable without blocking the feature.

## Open Questions

* None.

## Requirements (Evolving)

* Add a persisted history capacity setting.
* Show the capacity setting in the settings window.
* Capacity UI must support fixed options, unlimited capacity, and a custom numeric value.
* Apply the configured capacity when adding or updating history items.
* Apply the configured capacity immediately when the setting changes.
* Preserve existing favorite-protection behavior during capacity trimming.
* Sanitize invalid capacity values to a safe minimum.

## Acceptance Criteria (Evolving)

* [ ] A fresh install keeps the current effective limit of 50 non-favorite items.
* [ ] User can change history capacity in Settings using fixed options, unlimited capacity, or a custom number.
* [ ] When capacity is lowered, the oldest non-favorite items are removed until the configured limit is satisfied.
* [ ] Favorite items are not removed by capacity enforcement.
* [ ] New clipboard captures respect the configured limit.
* [ ] Unlimited capacity mode does not trim non-favorite items by count.
* [ ] README no longer states a fixed-only 50 item limit.

## Definition of Done

* Tests added/updated where feasible for capacity sanitization and trimming behavior.
* `swift build` passes.
* Docs updated for changed behavior.
* Rollback is straightforward because the default remains 50 and persisted settings are isolated.

## Expansion Sweep

### Future Evolution

* The same settings surface could later show image disk usage or add "clear image cache".
* A future "unlimited" mode would need storage-size guardrails.

### Related Scenarios

* Auto-delete and capacity trimming both remove old history; behavior should remain consistent and avoid deleting favorites unexpectedly.
* LAN web history should automatically reflect the same retained history because it reads from the same store.

### Failure & Edge Cases

* Capacity values below 1 should be sanitized.
* Lowering capacity should delete associated image files for trimmed image items.
* Existing users with no setting should keep the current limit of 50.

## Decision (ADR-lite)

**Context**: History capacity is currently a hard-coded count, but users may want either small fixed limits, a precise custom limit, or no count-based trimming.

**Decision**: Implement fixed options + unlimited capacity + custom capacity in the settings UI. Keep default behavior equivalent to the existing 50 non-favorite item limit.

**Consequences**: The store needs a persisted capacity model and must react to setting changes, not only new clipboard captures. Unlimited mode can grow disk usage when images are copied, so future disk-usage controls remain useful.

## Out of Scope (Explicit)

* App-specific clipboard exclusion rules.
* Disk usage quota management.
* Export/import.
* Changing the auto-delete feature semantics.

## Technical Notes

* Likely impacted files:
  * `Sources/ClipboardHistoryMenuBar/ClipboardHistoryStore.swift`
  * `Sources/ClipboardHistoryMenuBar/SettingsView.swift`
  * new or existing settings store for history capacity
  * `Sources/ClipboardHistoryMenuBar/ClipboardHistoryMenuBarApp.swift` / initialization wiring if a new store is introduced
  * `README.md`
* Relevant existing patterns:
  * `AutoDeleteSettingsStore.swift` for persisted settings and sanitization.
  * Current `removeOldestNonFavoriteItems(count:)` already performs the desired trimming behavior and image cleanup via `commitHistoryChanges`.
