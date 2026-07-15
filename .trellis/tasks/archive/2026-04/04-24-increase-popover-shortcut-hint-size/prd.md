# increase popover shortcut hint text size

## Goal

Make the shortcut reminder text in the menu bar popover easier to read.

## What I already know

* The user reports that the shortcut reminder text in the POP/window is too small.
* The relevant text is `shortcutDescription` in `MenuBarHistoryView.header`.
* It currently uses `.font(.system(size: 10, weight: .medium, design: .monospaced))`.

## Assumptions

* "POPwindow" refers to the native menu bar popover implemented by `MenuBarHistoryView`.
* Only the shortcut reminder badge should change; the row timestamp/copy badge 10pt text should remain unchanged.
* The visual treatment should remain compact and fit the current header.

## Requirements

* Increase the shortcut reminder text size so it is more legible.
* Keep the shortcut reminder visually aligned with the title and compact enough for the popover header.
* Do not redesign the header or change shortcut behavior.

## Acceptance Criteria

* [ ] `shortcutDescription` in the popover header uses a larger readable font than the current 10pt.
* [ ] The change is scoped to the shortcut reminder badge, not unrelated 10pt labels.
* [ ] `swift build` succeeds.

## Definition of Done

* Build passes.
* No unrelated UI or behavior changes.

## Out of Scope

* Changing shortcut configuration logic.
* Redesigning the popover layout.
* Changing history row timestamps or copy status badge text.

## Technical Notes

* Likely impacted file: `Sources/ClipboardHistoryMenuBar/MenuBarHistoryView.swift`.
* Relevant specs: frontend SwiftUI component and quality guidelines.
