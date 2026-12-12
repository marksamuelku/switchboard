# 0008. Keep app-wide settings in their own JSON file beside the workspaces

- **Date:** 2026-12-13
- **Status:** accepted

## Context

The specs for switch behavior, the quick switcher and onboarding (#114) each add a value that
belongs to the app, not to a workspace: the "When opening a workspace" default, the quick
switcher's hotkey and whether onboarding is done. The Settings tickets add whether the menu bar
shows the active workspace. `workspaces.json` is a top-level array of workspaces
(`ARCHITECTURE.md`), so it has no place for them. Record 0006 keeps each workspace's hotkey in
that file, so it moves with the workspaces.

QA runs a build with a throwaway home (`CFFIXED_USER_HOME`, `CLAUDE.md`'s Native QA), which
`workspaces.json` follows. User defaults don't: checked on macOS 27.2, `defaults write` with
`CFFIXED_USER_HOME` set to a temporary folder wrote to the real `~/Library/Preferences/`.

## Decision

App-wide settings live in `~/Library/Application Support/Slashie/settings.json`, one JSON object:

```json
{
  "switchBehavior": "keep",
  "quickSwitcherHotkey": { "keyCode": 49, "modifiers": 6144, "key": "Space" },
  "onboardingCompleted": true,
  "showsActiveWorkspaceInMenuBar": false
}
```

- A missing key takes its default: `"keep"`, ⌃⌥Space, `false`, `false`. `quickSwitcherHotkey` is
  `null` once cleared, as a workspace's hotkey is.
- A key whose value can't be decoded takes its default; the others keep theirs.
- A file that isn't a JSON object is renamed to `settings-unreadable-<time>.json` beside it, never
  overwritten, as the workspaces file is, and every setting takes its default.
- The whole file is rewritten on every change. A test run uses a temporary file, never this one.
- Launch at login is not stored: Settings reads it from `SMAppService.mainApp` each time.

Rejected:

- **User defaults**: the platform's place for settings, with no file to manage, but a QA build
  with a throwaway home would read and write the person's real Slashie preferences.
- **Turning `workspaces.json` into an object** (`{"settings": …, "workspaces": […]}`): one file,
  isolated in QA, but the settings would travel with a copied workspaces file, and the file would
  stop holding only workspaces, as `PRODUCT.md`'s Hard limits describe it.

## Consequences

- Two files in `Application Support/Slashie/`. `PRODUCT.md`'s "Workspaces live in one local JSON
  file" still holds: settings aren't workspaces.
- A QA build with a fresh home starts with no settings file, so onboarding shows. QA for other
  tickets writes `{"onboardingCompleted": true}` to the throwaway home's settings file before
  launching.
- Copying `workspaces.json` to another Mac carries the workspaces and their hotkeys, not these
  settings.
