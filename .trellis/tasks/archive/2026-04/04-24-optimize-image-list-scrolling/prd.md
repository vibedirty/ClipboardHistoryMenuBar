# optimize image-heavy list scrolling

## Goal

Reduce stutter when scrolling clipboard history lists containing many image items.

## What I already know

* The user reports that lists with many images become laggy while scrolling.
* The app is a native macOS SwiftUI menu bar app.
* `HistoryRow` currently calls `store.image(for:)` from its SwiftUI body when rendering image previews.
* `store.image(for:)` synchronously loads `NSImage(contentsOf:)` from the Application Support image directory each time it is called.
* Repeated row body evaluation during scrolling can therefore trigger repeated disk I/O and image decoding on the main actor.

## Assumptions

* The primary performance bottleneck is synchronous image preview loading during row rendering.
* Clipboard copy behavior should keep using full-resolution image data; only the list preview path should be optimized.
* The visual layout should remain the same: image previews stay 44x44 and list interactions stay unchanged.

## Requirements

* Avoid loading image preview files synchronously from disk in each row render.
* Cache image previews by file name so scrolling over previously seen image rows reuses decoded preview images.
* Keep memory usage bounded so many clipboard images do not grow the process without limit.
* Preserve existing delete, favorite, copy, and clear-history behavior.
* Invalidate cached previews when image files are deleted or no longer referenced.
* Keep implementation native Swift/AppKit/SwiftUI with no new package dependency unless clearly necessary.

## Acceptance Criteria

* [ ] Image-heavy history rows use cached thumbnails/previews rather than repeated `NSImage(contentsOf:)` calls from SwiftUI body.
* [ ] Deleted/evicted image history items no longer leave stale cached preview entries behind.
* [ ] `swift build` succeeds.
* [ ] No persisted model migration is required.

## Definition of Done

* Tests added or updated where practical for changed non-UI logic.
* Lint/typecheck/build green for Swift package.
* Specs reviewed for whether new project knowledge should be recorded.

## Out of Scope

* Changing clipboard image storage format.
* Adding a new image processing dependency.
* Redesigning the list UI.
* Async background prefetching beyond what is needed for this scroll performance issue.

## Technical Notes

* Likely impacted files: `Sources/ClipboardHistoryMenuBar/MenuBarHistoryView.swift`, `Sources/ClipboardHistoryMenuBar/ClipboardHistoryStore.swift`.
* Relevant specs: frontend SwiftUI component/state/quality guidance; backend persistence/image-file guidance.
