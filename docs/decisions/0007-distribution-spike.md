# 0007. Ship self-signed with library validation off, strip quarantine in the cask's install steps, and tell profile windows apart by title

- **Date:** 2026-12-12
- **Status:** accepted

## Context

`0001` plans to ship for free: one self-made signing certificate, a Homebrew tap and Sparkle 2
updates. `PRODUCT.md` also says switch behavior handles browsers "per profile window, not per
app". Before features depend on either, spike #4 checked both with a throwaway app,
`dev.marksamuelku.SlashieSpike`. The app had the hardened runtime, the Apple Events entitlement,
an embedded Sparkle framework and versions 0.0.1 to 0.0.3. Versions on the machine: macOS 27.2.1
(26B131), Xcode 27.2, Homebrew 7.0.20, Sparkle 2.10.1, Chrome 158.0.8127.108 and Edge
158.0.4370.61. The browsers ran with throwaway user data directories. Brave isn't installed:
it is the same Chromium code, unverified.

The checks that need a click (Gatekeeper's dialogs, the Accessibility and Automation grants) ran
with the maintainer at the keyboard, on a fresh certificate and a fresh install. They ran as one
chain: 0.0.1 installed from the public tap without the quarantine step, opened with "Open
Anyway" and granted both permissions; `brew upgrade` to 0.0.2; a Sparkle update to 0.0.3. The app
logged `AXIsProcessTrusted()` and its Finder Automation status at every launch, the latter checked
without asking, so a lost grant shows as a refusal instead of a new prompt.

### 1. Stable self-signed signing

The certificate is RSA 2048 with the code-signing extended key usage, valid for ten years. It was
made with `openssl req -x509` and imported into a keychain without being trusted, as it will be
on users' Macs (`security find-identity` lists it as `CSSMERR_TP_NOT_TRUSTED`). `codesign` signs
with an untrusted identity when given its hash and `--keychain`, and Apple's timestamp server
timestamps it.

- Every build signed with it gets the same designated requirement:
  `identifier "dev.marksamuelku.SlashieSpike" and certificate leaf = H"<certificate SHA-1>"`.
  0.0.2 passes `codesign --verify -R` against 0.0.1's requirement. An ad-hoc build's requirement
  is its `cdhash`, which changes with every build.
- With the hardened runtime, the app crashes at launch on its own Sparkle framework, though both
  carry the same signature: `not valid for use in process: mapping process and mapped file
  (non-platform) have different Team IDs`. A self-signed certificate has no Team ID. The
  `com.apple.security.cs.disable-library-validation` entitlement fixes it.
- An Xcode build signed ad-hoc carries `com.apple.security.get-task-allow`. Re-signing with an
  explicit entitlements file drops it.
- An Accessibility grant and a Finder Automation grant made to 0.0.1 held in 0.0.2, installed by
  `brew upgrade`, and in 0.0.3, installed by Sparkle. Neither version asked again.

### 2. Homebrew tap

The test ran with a local tap and a `file://` URL. It then ran again with the public tap
`marksamuelku/homebrew-tap`, installing the zip from a throwaway GitHub pre-release; both gave the
same results.

- Homebrew quarantines every cask download: the installed app carries `com.apple.quarantine`
  `0181`. `spctl --assess` rejects the app, and `syspolicy_check distribution` names the missing
  notarization ticket.
- `--no-quarantine` is gone: `brew install --cask --no-quarantine` fails with
  `Error: invalid option: --no-quarantine`.
- A `postflight` block running `xattr -dr com.apple.quarantine` on the app still works: the app
  installs with no quarantine attribute. But every install prints ``Warning: Calling `postflight`
  is deprecated! Use `postflight_steps` instead.``, and asks the user to report it to our tap.
  Homebrew deprecated every block flight (`preflight`, `postflight`, `uninstall_*`) on
  2026-08-04, so a later release will refuse it.
- The replacement, `postflight_steps`, strips it with no warning. Its `run` step calls
  `/usr/bin/xattr` in Homebrew's sandbox once the app is declared writable:

  ```ruby
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/Slashie.app"],
                          writable_paths: ["Slashie.app"], writable_base: :appdir
  end
  ```

  Checked on a dummy app in a local tap: no attribute with the step, `0181` without it.
  `brew style` only objects to the line length.
- An app with no quarantine attribute opens with no Gatekeeper check. The spike's unquarantined
  builds launched in the background every time, with nothing on screen.
- Homebrew 7 loads a cask from a non-official tap only once it is trusted. Installing it by full
  name (`brew install --cask marksamuelku/tap/<cask>`) trusted that cask: it appeared in
  `~/.homebrew/trust.json`. From Homebrew's source, not run: a short name from an untrusted tap
  is refused until `brew trust`.
- `brew upgrade` carries approval forward when the signature matches. 0.0.1 with no quarantine
  attribute upgraded to 0.0.2 with `01c1`: Homebrew set the user-approved bit, because 0.0.2
  satisfies 0.0.1's designated requirement. 0.0.1 quarantined and never approved upgraded to
  0.0.2 still at `0181`, so Gatekeeper checks it on its next open. 0.0.1 approved with "Open
  Anyway" (`01c1`) upgraded to 0.0.2 at `01c1`, and 0.0.2 opened from Finder with no dialog.
- Opening a quarantined install from Finder shows this dialog, with the buttons **Move to Trash**
  and **Done** and a help button. Nothing in it opens the app.

  > **“SlashieSpike.app” Not Opened**
  >
  > Apple could not verify “SlashieSpike.app” is free of malware that may harm your Mac or
  > compromise your privacy.

- System Settings > Privacy & Security > Security then shows this line, with an **Open Anyway**
  button. It appeared only after the dialog was dismissed with Done and System Settings
  reopened.

  > “SlashieSpike.app” was blocked to protect your Mac.
  >
  > Apple could not verify “SlashieSpike.app” is free of malware that may harm your Mac or
  > compromise your privacy.

- **Open Anyway** asks for Touch ID or the password, then shows this dialog. Its default button is
  **Move to Trash**; the others are **Open Anyway** and **Done**.

  > **Open “SlashieSpike.app”?**
  >
  > Apple is not able to verify that it is free from malware that could harm your Mac or
  > compromise your privacy. Don’t open this unless you are certain it is from a trustworthy
  > source.

  Choosing Open Anyway opens the app from `/Applications`, not a translocated copy, and sets the
  attribute to `01c1`.
- The real app, installed from the public tap with the `postflight_steps` step, arrived with no
  quarantine attribute and no warning, and opened with no dialog.

### 3. Sparkle 2 on a self-signed app

The key was made with `generate_keys --account slashie-spike`, and the appcast with
`generate_appcast --ed-key-file`. The feed ran over HTTP on localhost with
`NSAllowsLocalNetworking`.

- With automatic checks and updates on, 0.0.1 found 0.0.2, installed it and relaunched as 0.0.2
  within one second. Nothing asked anything. The updated app has no quarantine attribute and
  keeps the same designated requirement.
- Sparkle's helpers (`Installer.xpc`, `Downloader.xpc`, `Autoupdate`, `Updater.app`) were
  re-signed with the certificate, inside out, before the framework and then the app, all with
  `-o runtime`.
- On the installed, approved app: 0.0.2 opened from Finder found 0.0.3, installed it and
  relaunched within two seconds, with no dialog. 0.0.3 kept both grants. Sparkle's copy has no
  quarantine attribute at all, where 0.0.2 had `01c1`, and a later open from Finder showed no
  dialog.

### 4. Window to profile

The test ran one Chromium process with two profiles. It read each window through Accessibility,
addressed by the browser's process ID.

- Once the browser knows more than one profile, a window's `AXTitle` ends with the profile's
  display name. Chrome: `Beta page - Google Chrome - Contoso Client`. Edge: `Beta page - Microsoft
  Edge - Contoso Client`. With one profile there is no suffix, and no doubt which profile it is.
- The toolbar's profile button also names the profile, as its `AXDescription`. Chrome shows
  `Contoso Client`, and Edge `Contoso Client Profile, Please sign in` or `Northwind Work Profile`.
- A window opened before a second profile existed lacked the suffix in one run until its page
  reloaded; in another run it had the suffix without a reload.
- The display name maps to its profile directory through `Local State`'s `profile.info_cache`
  `name`, which Slashie already reads. Two profiles with the same display name can't be told
  apart. The scratch profiles were signed out: whether a signed-in profile's suffix still equals
  its `name` is untested.
- AppleScript can't do this. The `window` class in Chrome's and Edge's dictionaries has no
  profile property (`sdef`).
- Setting `AXMinimized` on one profile's window minimizes only that window. macOS hides whole
  apps only, so one profile's window can't be hidden.

## Decision

The release workflow:

- Builds the app ad-hoc with `xcodebuild`, then re-signs it with the stable certificate, inside
  out: Sparkle's `Installer.xpc`; `Downloader.xpc` with `--preserve-metadata=entitlements`;
  `Autoupdate`; `Updater.app`; the framework; the app. Every step uses `-o runtime --timestamp`.
- Signs the app with an explicit entitlements file holding
  `com.apple.security.automation.apple-events` and
  `com.apple.security.cs.disable-library-validation`.
- Checks the result against a pinned requirement with `codesign --verify --strict --deep -R`.
  A certificate that changed by accident then fails the release instead of resetting every
  user's grants.
- Zips with `ditto -c -k --keepParent`, uploads the zip to the GitHub release, and signs it into
  the appcast with `generate_appcast --ed-key-file`.
- Keeps three secrets out of the repo: the certificate as a password-protected `.p12`, its
  password, and Sparkle's private EdDSA key. The public EdDSA key goes in `SUPublicEDKey`.

The cask lives in `marksamuelku/homebrew-tap`. This spike created it; its tree holds only a
README, and its history keeps the spike's cask commits. The cask strips quarantine with the
`postflight_steps` `run` step above. `brew upgrade` then keeps the app approved, and Sparkle's
updates arrive unquarantined. The cask sets `auto_updates true`. From Homebrew's source, not run:
`brew upgrade` then leaves an app Sparkle already updated alone, even with `--greedy`, and
upgrades it only when its bundle version is older than the tap's. Without `auto_updates`, any
recorded version that differs from the tap's counts as outdated, so an app Sparkle moved past the
tap gets the older version back. Install instructions use the full name,
`brew install --cask marksamuelku/tap/slashie`, which also trusts the cask.

Switch behavior finds a browser profile's windows through Accessibility, by the whole ending the
browser adds to `AXTitle`, ` - <browser> - <display name>`, matched against `Local State`'s
names, so a "Work" profile never matches a "Client Work" window. "Hide others" minimizes other
profiles' windows, and "Quit others" closes them: a Chromium profile can't be hidden on its own.

Rejected:

- **A `postflight` block**: it strips quarantine too, but every install prints a deprecation
  warning that blames our tap, and Homebrew will drop the block.
- **Leaving quarantine alone**: nothing for Homebrew to object to, but every new user meets a
  refusal that can't open the app, a trip to System Settings, Touch ID or the password, and a
  second warning whose default button is Move to Trash.
- **AppleScript for window to profile**: its window class has no profile.
- **The toolbar's profile button**: it names the profile too, but finding it takes a walk of the
  window's element tree. The title is one attribute read.

## Consequences

- With library validation off, the app loads any code signed by anyone. That is the cost of a
  certificate with no Team ID. It ends when Developer ID (`PRODUCT.md`'s Later) brings a Team
  ID.
- Losing the certificate means a new designated requirement. Every user then loses their
  Accessibility and Automation grants on the next update. The `.p12` needs a backup outside
  GitHub.
- The cask removes what Gatekeeper would check, so a tampered download is caught only by the
  cask's `sha256` and, for updates, Sparkle's EdDSA signature. Notarization (`PRODUCT.md`'s Later)
  lets the cask drop the step.
- `0001`'s Consequences line, "Whether the cask can avoid that, and whether Sparkle can replace a
  self-signed app cleanly, is unverified", is answered here: the cask avoids it with an install
  step, and Sparkle replaced the app cleanly.
- `PRODUCT.md`'s switch behavior now says what "per profile window" means: hiding minimizes
  other profiles' windows, and quitting closes them.
- A window whose title lacks the suffix is missed by switch behavior until its title updates.
- Whether a signed-in profile's title ends in `Local State`'s `name`, rather than its Google
  account's name, is open: the spike used signed-out scratch profiles, and never the
  maintainer's own. The switch-behavior ticket checks it first. If the two differ, that profile's
  windows are left alone with no error.
