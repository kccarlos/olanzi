# Changelog

All notable changes to Olanzi Open. Each release's GitHub notes are taken from its
section here, so every tag needs a matching `## [x.y.z]` heading before it is pushed.

## [0.1.4] - 2026-12-04

### Fixed
- Opening a second copy now actually brings the running Olanzi Open window to the front,
  instead of leaving it behind other apps.
- Showing the main window from the menu bar or the Dock reliably brings it to the front on
  macOS 14 and later.

## [0.1.3] - 2026-12-04

### Added
- **Only one copy runs at a time.** Opening a second copy (for example a local build while
  the Homebrew one runs) brings the running one forward instead, so two copies never fight
  over the receiver or permissions.
- **Crash summaries in diagnostics.** If the app crashed earlier, Copy Diagnostics now
  includes a one-line summary of up to five recent crashes (no stack traces).
- Issue templates for bug reports and feature requests, and a security policy with private
  vulnerability reporting.

### Changed
- The README now covers updating, privacy, uninstalling, and troubleshooting.
- `brew uninstall --zap` also removes the update logs.

## [0.1.2] - 2026-12-04

### Added
- **One-click updates.** Olanzi Open checks GitHub for a new release at launch and once a day.
  When one is available, the menu bar panel and Settings show it. If you installed with
  Homebrew, **Update Now** quits the app, runs `brew upgrade`, and reopens the new version;
  other copies get a **Download** link. Turn it off in Settings → Check for Updates
  Automatically. Nothing about your Mac is sent.
- **Low battery alerts.** A macOS notification when the Vibe Key reaches 20% and again at 10%.
  Charging resets it. Turn it off in Settings → Low Battery Alerts.
- **Copy Diagnostics** at the bottom of Settings copies version, permissions, connection,
  battery, errors and recent logs to paste into an issue. Device identifiers are redacted.

### Changed
- The main window title now reads "Olanzi Open" instead of "OLANZI".
- New issues opened from the app include a Diagnostics section.

## [0.1.1] - 2026-12-04

### Added
- **Show in Dock** switch in Settings. Turn it off to keep Olanzi Open out of the Dock even
  while the main window is open; the menu bar icon is enough.
- **Report an Issue** link in the menu bar panel and Settings, opening a new GitHub issue with
  the app and macOS versions filled in.
- The app version is shown at the bottom of Settings.

## [0.1.0] - 2026-12-03

First release of the Olanzi Open fork of [MrCroxx/olanzi](https://github.com/MrCroxx/olanzi).

### Added
- Signed and notarized DMG, and a Homebrew cask:
  `brew install --cask kccarlos/tap/olanzi-open`.
- The menu bar icon shows device status at a glance: ready, paused, offline, no receiver, or
  needs attention, plus the battery level when it is low.

### Changed
- New name and identity: "Olanzi Open" (`com.github.kccarlos.olanzi-open`). Your key mappings
  carry over; macOS asks for Input Monitoring and Accessibility again once.
- Much lower idle CPU use: the device connection now waits for events instead of polling.

### Fixed
- The menu bar panel no longer flickers, jumps in size, or closes itself when opened,
  including after a trackpad long press.
- A control with no stored key configuration no longer shows a read error.
