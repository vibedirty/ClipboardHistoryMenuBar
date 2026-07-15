# Fix History Row Delete Hover Jump

## Problem

In the menu bar history list, each row shows the delete icon only while the mouse is hovering over the row. Because the delete button is conditionally inserted into the row layout, the trailing action area changes width on hover and the row content visibly jumps.

## Goal

Make the history row layout stable when hover state changes.
Add lightweight macOS-style interaction animation for the history row delete action.

## Requirements

- Keep the delete action's layout space reserved in every non-copied history row.
- Hide the delete icon when the row is not hovered without removing it from layout.
- Show and enable the delete icon on hover.
- Animate the delete icon when it becomes interactive on hover, including a subtle scale-up effect on hover.
- Add a press/click animation to the delete icon so the click interaction has visible feedback.
- After clicking delete, animate the removed row with a short, responsive "shatter/crumble" style effect before the item disappears from the list.
- Make the delete removal animation slightly faster than the current implementation target so the list still feels immediate.
- Add matching lightweight hover and press/click animation feedback to the favorite icon.
- Preserve the current favorite button, delete behavior, hover background, copied badge, and row tap-to-copy behavior.
- Keep the fix scoped to the menu bar history row UI.
- Keep animations short and unobtrusive so the menu bar history list still feels responsive.

## Acceptance Criteria

- Hovering a history row no longer shifts the text, timestamp, favorite icon, or trailing action area.
- The delete icon remains visually hidden when not hovered.
- The delete icon is visible and clickable when hovered.
- Hovering the delete icon scales it up subtly without causing row layout shift.
- Pressing/clicking the delete icon shows immediate animated feedback.
- Deleting a history item plays a short, slightly faster shatter/crumble removal animation before the list closes the gap.
- Hovering the favorite icon scales it up subtly without causing row layout shift.
- Pressing/clicking the favorite icon shows immediate animated feedback.
- `swift build` passes.
