# 0008. Keep app-wide settings in user defaults, not in the workspaces file

- **Date:** 2026-12-12
- **Status:** accepted

## Context

The specs for switch behavior, the quick switcher and onboarding (#114) each add a value that
belongs to the app, not to a workspace: the "When opening a workspace" default, the quick
switcher's hotkey and whether onboarding is done. `workspaces.json` is a top-level array of
workspaces (`ARCHITECTURE.md`), so it has no place for them. Record 0006 keeps each workspace's
hotkey in that file, so it moves with the workspaces.

## Decision

App-wide settings live in user defaults (`UserDefaults.standard`), under these keys:

- `switchBehavior`: `"keep"`, `"hide"` or `"quit"`; `"keep"` when absent.
- `quickSwitcherHotkey`: a hotkey in the workspace file's JSON shape, or `null` once cleared;
  ⌃⌥Space when absent.
- `onboardingCompleted`: a boolean; absent until onboarding is finished or skipped.

Launch at login is not stored: Settings reads it from `SMAppService.mainApp` each time. Whether
the menu bar shows the active workspace's name is a boolean under `showsActiveWorkspaceInMenuBar`.

Rejected:

- **Turning `workspaces.json` into an object** (`{"settings": …, "workspaces": […]}`): the settings
  would move with the file as 0006's hotkeys do, but it changes the file's top level, which every
  build before it reads as unreadable and sets aside, for values nobody needs to carry between
  Macs.

## Consequences

- Copying `workspaces.json` to another Mac carries the workspaces and their hotkeys, not the
  switch default, the quick switcher's hotkey or the onboarding state.
- A QA build can set any of these with a launch argument (`-onboardingCompleted NO`), through the
  arguments domain, without touching the person's own defaults.
- The 0006 rule still holds for workspaces: a workspace's hotkey stays in the file.
