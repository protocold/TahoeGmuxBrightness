# What native integration would take

This project deliberately fixes only the hardware layer. The system brightness
slider, the on-screen bezel, and the F1/F2 keys remain non-functional because
they belong to a separate, independently broken chain:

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

## Plausible paths, honestly assessed

1. **OpenCore device-properties injection.** macOS decides whether a display
   is brightness-capable partly from registry properties. Injecting the right
   properties onto the display/IOAccelerator nodes via OpenCore's
   DeviceProperties might re-enable the user-space chain's recognition. Cheap
   to try, no code signing or approval cycles, but which properties Tahoe
   actually consults is undocumented — research needed.
2. **Reverse and patch the Tahoe chain.** Identify what corebrightnessd/
   DisplayServices require, and either satisfy or patch it. Open-ended reverse
   engineering of private frameworks, reset by every OS update.
3. **Upstream OCLP fix.** The proper home: OCLP's non-Metal patchset already
   owns restoring these graphics stacks. A documented bug report with the
   evidence gathered here (hardware path proven working, Tahoe never drives
   the gmux) gives their maintainers everything needed. This is the only
   outcome that fixes it for everyone, permanently.
4. **The pragmatic interim** (explicitly not "native", documented for
   completeness): remapping tools can bind F1/F2 to `gmuxbl` invocations, and
   a menu-bar app can host a slider. The kambala-decapitator/GmuxBrightness
   project — which attacks the same problem on the same machines via the
   chipsec kext — ships exactly this, and their choice is itself evidence of
   how deep the native chain is buried.

## Key-capture note

Even with perfect keys integration, note that on modern macOS the F1/F2 events
are consumed by the system UI layer before applications see them; restoring
native behavior therefore depends on the corebrightnessd chain working, not
merely on key event generation.
