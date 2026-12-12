# 0009. Nest a workspace's items inside its launch groups

- **Date:** 2026-12-12
- **Status:** accepted

## Context

`PRODUCT.md` splits a workspace into launch groups: "Every item belongs to exactly one group". A
workspace today holds one ordered list of items (`ARCHITECTURE.md`). The launch groups spec
(`docs/specs/launch-groups.md`, #114) needs a stored shape that keeps every item in one group, and
a way to load files saved before groups existed.

## Decision

A workspace holds `groups`, an ordered list of launch groups, and each group holds its own ordered
`items`. The `items` key at the workspace level goes. A workspace saved with `items` and no
`groups` loads as one group named "Main" with those items; the next save writes `groups` only.

Rejected:

- **A group id on each item, beside a workspace-level list of groups**: it keeps today's `items`
  key, so an older build could still read the file, but an item could name a group that doesn't
  exist or none at all, and every load would have to repair that. Nesting makes those states
  impossible to write.

## Consequences

- A build from before groups can't read a file saved after them: it sets the whole file aside as
  unreadable. Nothing has been released, so no installed build is affected.
- `Workspace.apps` and `Workspace.tabs` flatten the groups, so code that counts or lists items
  across the workspace doesn't change.
- Moving an item between groups removes it from one list and inserts it in another; there is no
  field to update.
