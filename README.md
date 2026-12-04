# Olanzi Open

**Open Ulanzi VibeKey AU-05 Driver —— Make VibeKey your own.**

A native macOS driver for **Ulanzi Vibe Key (AU05)** with a **VIA-style visual
keymap**. Customize its keys and knob, jump to apps, record macros, and build
four layers of shortcuts for your workflow.

> Olanzi Open is a community fork of [MrCroxx/olanzi](https://github.com/MrCroxx/olanzi) (MIT),
> with signed releases and a Homebrew cask. It is not affiliated with or endorsed by Ulanzi.
>
> 🌐 [中文](README.zh.md)
>
> 📚 [Features](#features) · [Get started](#get-started) · [Development](#development) · [Documentation](#documentation)

![Olanzi keymap with the Vibe Key, gesture assignments, and key picker](docs/images/keymap-en.png)

*Screenshots show the actual native app in isolated demo mode with example
configurations. They do not represent a connected device or hardware verification.*

## Features

### A VIA-style configuration interface

If you use QMK/VIA keyboards, the layout will feel familiar: a visual device,
clickable keycaps, action categories, and a layer selector. Select a control
and gesture, choose an action, then **Save to This Mac**. Search the key library
by name or record a shortcut directly.

The layout covers **all six controls**: three keys, knob press, clockwise
rotation, and counterclockwise rotation. See each key's single, double, and
long-press assignments together, without opening a separate editor for every key.

![Six controls with single, double, and long-press assignments](docs/images/layout-en.png)

### Custom keys, shortcuts, and gestures

Make each control useful for the way you work:

- **Assign keys and combinations.** Choose letters, symbols, navigation keys,
  function keys, modifiers, or Mac Fn. Record combinations with the keyboard.
- **Give a key more than one job.** The three keys and knob press each support
  single, double, and long presses. Both rotation directions have their own actions.
- **Choose how a key is sent.** Tap once, repeat 2–20 times, or hold where
  supported. Output settings are independent for each gesture.

For example, use a single press to copy, a double press to paste, and the knob
to move backward or forward through items. Edit a draft, try another mapping,
or discard your changes before saving.

![Shortcut recording and per-gesture repeat settings](docs/images/shortcuts-en.png)

### Jump to an app with one press

Assign an app to a key or gesture to bring it to the foreground. If it is not
running, Olanzi launches it first. Keep your editor, browser, terminal, or
chat app one press away.

Add a local app in **APP**, then assign its **A0**, **A1**, or later keycap.
The app library keeps these actions reusable across controls and layers.
App switching can also be the first step of a macro.

![Reusable app actions for Safari, Terminal, and Codex](docs/images/apps-en.png)

### Record and compose macros

Turn a sequence into one action: **switch to an app → wait → send a shortcut**.
A macro can combine application switches, keyboard combinations, and delays
in up to 32 ordered steps.

- **Record a sequence.** Capture multiple shortcuts continuously, optionally
  including the timing between them.
- **Edit visually.** Add, reorder, or remove steps and adjust delays.
- **Use QMK-style code.** Switch to Code view to edit the supported macro
  syntax, validate it, and return to the visual editor.
- **Reuse named macros.** Save a macro in the library and assign its **M0**,
  **M1**, or later keycap to different controls and gestures.

![Native macro editor with an application switch, a delay, and a keyboard shortcut](docs/images/macros-en.png)

### Four layers for different workflows

Keep everyday shortcuts on **Layer 0** and build alternate layouts on
**Layers 1–3**. One layer might hold navigation keys, another editing
shortcuts, and another app actions or macros.

Assign **MO(1)** to a key to activate Layer 1 while it is held; release it to
return. Override only the actions you need. A **▽** inherits the action from
lower active layers, so shared shortcuts need not be configured again.
Clicking a layer number selects the layout to edit.

![Layer selection, inherited gestures, and momentary layer actions](docs/images/layers-en.png)

### Built for everyday use on macOS

- **Native and lightweight.** SwiftUI and AppKit provide the window and menu
  bar. The app communicates with the device directly and runs without Python,
  a browser, or a local server.
- **Profiles you can keep.** Save named setups for different tasks. Export and
  import JSON profiles to move your configuration between Macs.
- **Background operation.** Close the window and keep using your saved actions.
  The Dock icon hides when you close the window. Reopen it from the menu bar when you want to make a change.
- **Battery and idle controls.** See battery and charging status, choose an
  idle keepalive timeout, and resume from Settings or the menu bar. Pausing
  keepalive also pauses host layers, gestures, and macros.
- **English and Chinese.** Change the interface language immediately without
  losing your draft. Device controls, connection help, and profiles share one
  Settings page, also available with **⌘,**.
- **Try it without hardware.** Demo mode lets you explore the interface with
  simulated device data and temporary configurations.

![Settings with language, device status, keepalive, connection help, and profiles](docs/images/device-en.png)

## Get started

Requires **macOS 14 or later** and a **Vibe Key (AU05) with its USB receiver**.
The native app runs on its own, without Python, a browser, or a local server.

### Install the macOS app

```bash
brew install --cask kccarlos/tap/olanzi-open
```

1. Install with Homebrew as above, or download the signed and notarized DMG from
   [Releases](https://github.com/kccarlos/olanzi/releases) (Apple silicon).
2. If you downloaded the DMG, open it. Check that the
   architecture in the DMG filename matches your Mac.
3. Drag **Olanzi Open.app** into Applications and open it.
4. Enable **Input Monitoring** and **Accessibility** for Olanzi Open when prompted.
5. Quit Ulanzi Studio or other tools using the device, plug in the receiver,
   and turn on Vibe Key. Choose your actions and click **Save to This Mac**.

Release downloads are signed and notarized. CI artifacts from pull requests are
retained for seven days and are ad-hoc signed, without Apple notarization. If a build has expired or you need another architecture, build
locally using the commands below. See the [native app guide](docs/09-native-macos.md)
for installation, permissions, and signing.

### Your settings stay on your Mac

Normal edits save to `~/Library/Application Support/Olanzi/host-keymap.json`.
They do not rewrite the device's own key table. Use **Settings → Key Profiles** to save,
export, and import setups; after loading one, save it to activate it.
Olanzi needs to remain running for host actions to work. Enable **Settings → Launch at Login** to start Olanzi in the menu bar when you log in to your Mac.

### Device support

Olanzi currently supports **AU05 key and knob actions and lighting controls**. Firmware updates, multimedia output, and other Ulanzi devices are not yet
supported in the app. Some advanced gesture and layer combinations still
need physical-device verification; see the [input runtime guide](docs/10-input-runtime.md)
for behavior and validation limits.

### Update

Olanzi Open checks for a new release once a day. When one is available, click
**Update Now** in the menu bar panel: the app quits, upgrades itself with Homebrew,
and reopens. You can also run:

```bash
brew upgrade --cask olanzi-open
```

Copies installed from the DMG show a **Download** link instead. See the
[changelog](CHANGELOG.md) for what changed in each version.

### Privacy

Olanzi Open has no accounts, analytics, or telemetry. Key mappings, profiles, and the
daily usage summary stay in `~/Library/Application Support/Olanzi/`; typed content is
never recorded. Its only network request is the optional daily update check to
`api.github.com` (turn off **Settings → Check for Updates Automatically**), which sends
nothing about your Mac. **Copy Diagnostics** only puts text on your clipboard; nothing
is uploaded unless you paste it somewhere.

### Uninstall

```bash
brew uninstall --cask olanzi-open
```

To also delete your mappings, profiles, preferences, and logs, add `--zap`. Without
Homebrew, delete these yourself:

| Path | Contents |
| --- | --- |
| `/Applications/Olanzi Open.app` | The app |
| `~/Library/Application Support/Olanzi/` | Key mappings, usage summary |
| `~/Library/Preferences/com.github.kccarlos.olanzi-open.plist` | Settings and profiles |
| `~/Library/Logs/Olanzi Open/` | Update logs |

Remove Olanzi Open from **Input Monitoring** and **Accessibility** in System Settings as well.

### Troubleshooting

| Symptom | What to do |
| --- | --- |
| Keys do nothing, the menu bar icon has a dot | Grant **Input Monitoring** and **Accessibility**, then reopen the app. After an update that changes the signature, remove the old entry with **−** and grant again. |
| "No receiver" or the device stays offline | Quit Ulanzi Studio and other tools using the device, replug the receiver, and switch the Vibe Key on. |
| A second copy opens the first one instead | Only one copy runs at a time; quit the other copy (for example a local build) first. |
| Anything else | Click **Report an Issue** and paste **Copy Diagnostics** into it. |

## Development

Requires a **Swift 6 toolchain** on macOS. From a checkout:

```bash
make dev
```

This builds and opens `build/Olanzi Open.app`. Quit any running copy first to use
the new build. To explore the interface without accessing hardware:

```bash
swift run --package-path native Olanzi --demo
```

Build an installer and run the checks:

```bash
make release
make test
make check-docs
```

The installer is written to `build/Olanzi-<version>-<arch>.dmg`. The build
uses a local signing identity when available; packaging does not install the
app. See [AGENTS.md](AGENTS.md) for contribution conventions.

## Documentation

- [Native macOS app](docs/09-native-macos.md) — setup, permissions, packaging, and background operation.
- [Input runtime](docs/10-input-runtime.md) — gestures, layers, macros, profiles, and validation limits.
- [Vibe Key protocol](docs/02-vibekey-protocol.md) — frames, encryption, and device commands.
- [Terminal tool](docs/03-tool-manual.md) — the standalone `vibekey.py` research tool.
- [Studio scope](docs/01-ulanzi-studio-scope.md), [methodology](docs/04-methodology.md), and [verification log](docs/05-verification-log.md) — reverse-engineering findings and evidence.
- [Heartbeat investigation](docs/07-heartbeat-investigation.md) and [Mac Fn](docs/08-mac-fn.md) — device behavior and host forwarding.
- [Legacy workspace](docs/06-local-workspace.md) — the earlier Python/browser prototype.

Olanzi is an independent project and is not affiliated with Ulanzi.
