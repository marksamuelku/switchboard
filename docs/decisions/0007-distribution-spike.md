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
- An Accessibility grant made to 0.0.1, checked after replacing it with 0.0.2: not checked.
  macOS records a grant against the app's designated requirement, which 0.0.2 satisfies, so the
  grant should hold.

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
  0.0.2 still at `0181`, so Gatekeeper checks it on its next open. From Homebrew's source, not run:
  an old app the user approved with "Open Anyway" carries forward like an unquarantined one.
- What Gatekeeper shows on first open, and what "Open Anyway" asks: not checked.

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
- Whether grants and Gatekeeper approval survive an update of an installed, approved app: not
  checked.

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

### Not checked

These need a person to click in System Settings or at a Gatekeeper dialog, and the maintainer
chose to skip them. The first release checks them on a real install:

- Gatekeeper's first-open dialog for a quarantined, brew-installed app, and what "Open Anyway"
  asks. With the install step below, users only meet it if the step stops working.
- An Accessibility grant, and an Automation grant, after `brew upgrade` and after a Sparkle
  update.
- No Gatekeeper prompt after `brew upgrade` of an approved app, and after a Sparkle update.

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
README, and its history keeps the spike's three cask commits. The cask strips quarantine with the
`postflight_steps` `run` step above. `brew upgrade` then keeps the app approved, and Sparkle's
updates arrive unquarantined. Install instructions use the full name,
`brew install --cask marksamuelku/tap/slashie`, which also trusts the cask.

Switch behavior finds a browser profile's windows through Accessibility, by the display-name
suffix of `AXTitle` matched against `Local State`'s names. What it then does with them is a
proposal, for `PRODUCT.md` to settle (see Consequences): minimize them for "Hide others", close
them for "Quit others".

Rejected:

- **A `postflight` block**: it strips quarantine too, but every install prints a deprecation
  warning that blames our tap, and Homebrew will drop the block.
- **Leaving quarantine alone**: nothing for Homebrew to object to, but every new user meets
  Gatekeeper's refusal and a trip to System Settings for "Open Anyway".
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
- `PRODUCT.md` says "hide others (focus mode)" with "browsers are handled per profile window".
  Proposed change: "browsers are handled per profile window, not per app: other profiles' windows
  are minimized, or closed when quitting others". A Chromium profile can't be hidden on its own.
- A window whose title lacks the suffix is missed by switch behavior until its title updates.
