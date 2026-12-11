# Native-feel integration through MonitorControl

This project fixes the hardware layer. macOS Tahoe's own brightness chain is
still broken on these machines:

```
F1 key / slider
  → HID events / Control Center
  → corebrightnessd            ← dead silent on Tahoe for these machines
  → DisplayServices.framework  ← errors out (measured directly)
  → IODisplay parameter chain  ← accepts writes, never forwards to gmux
  → backlight driver → gmux    ← FIXED by this project
```

Measured facts on macOS 26.7.2 / MacBookPro8,2 (OCLP non-Metal patches):

- `DisplayServicesGetBrightness` hard-errors; `DisplayServicesSetBrightness`
  returns success but no kernel state changes and nothing reaches hardware
- corebrightnessd produces zero log lines even when keys are pressed
- the `bklt` IODisplay parameter updates its registry value when written but
  the write is never driven to the gmux — a Tahoe regression; the same kexts
  worked on Sequoia

Rather than repair that private-framework chain, the validated integration
replaces the user-visible parts with MonitorControl and uses this project's
`GmuxBrightness` user client as the backend. It is not restoration of the
system Control Center slider, but it provides the parts users actually
interact with: a menu-bar brightness slider, brightness-key handling, smooth
transitions, and MonitorControl's OSD code path.

## Validated implementation

The implementation is available at
<https://github.com/protocold/MonitorControl-gmux>. It is an adapted
MonitorControl tree based on the Ausdauersportler MonitorControl fork. The
fork's external backlight-controller seam was replaced with a direct gmux
backend:

- `GmuxBacklight.swift` opens the `GmuxBrightness` IOKit user client directly.
  It uses selector 0 to read current and maximum brightness and selector 1 to
  write a raw brightness value. It does not shell out to `gmuxbl`, so smooth
  brightness changes do not spawn a process per step.
- `AppleDisplay.swift` sends internal-panel reads and writes through gmux
  first, retaining `DisplayServices` only as a fallback.
- `MediaKeyTapManager.swift` retains brightness-key capture when gmux is
  present instead of treating a built-in-only machine as unsupported.
- The backend converts the linear-light gmux range through a perceptual cubic
  mapping, applies a nonzero minimum raw output, and debounces persistence to
  `/usr/local/hd3000/brightness-level` for the boot-time restore daemon.
- External changes made with `gmuxbl` are reflected in the MonitorControl
  slider because reads prefer live gmux state.

Validated on the target machine:

- menu-bar slider controls the real panel brightness
- F1/F2 control the real panel brightness after Accessibility approval
- opening MonitorControl Settings does not crash
- externally changing brightness with `gmuxbl` moves the MonitorControl slider
- brightness persists across reboot through the LaunchDaemon in `install/`

Karabiner-Elements is not required and should not be used for brightness keys
with this integration.

## Build notes

The validated target had only Xcode Command Line Tools, not full Xcode. The
integration was therefore built with Swift Package Manager and packaged into
an unmodified upstream MonitorControl application bundle used as a resource
donor. This is needed because `ibtool` and `actool` are unavailable without
full Xcode.

Important packaging details:

- remove Sparkle feed keys from the packaged application so it cannot update
  itself back to an incompatible upstream build
- vendor or otherwise correctly package the `Settings` and
  `KeyboardShortcuts` SwiftPM resource bundles
- do not rely on SwiftPM's generated `Bundle.module` accessor in those two
  libraries when resources are copied into a donor app; resolve the bundles
  explicitly and fail gracefully
- ad-hoc signing works, but every rebuild changes the cdhash and invalidates
  the previous Accessibility grant; use a stable signing identity if repeated
  rebuilds are expected

## Remaining limitations

- This does not restore Apple's Control Center brightness slider or the
  system-owned brightness HUD; those still depend on the broken
  corebrightnessd/DisplayServices chain.
- MonitorControl requires Accessibility approval for media-key capture.
- The private OSD framework links and the OSD code path does not crash on
  Tahoe, but visual bezel rendering still needs explicit confirmation on each
  OS build.
- The proper permanent fix for everyone remains an upstream OCLP change that
  makes Tahoe drive the gmux through the native chain again.
