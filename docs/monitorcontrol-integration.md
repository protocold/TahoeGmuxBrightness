# MonitorControl gmux integration

The validated native-feel UI is an adapted MonitorControl application using
`GmuxBrightness` directly. Complete source and build instructions are at
<https://github.com/protocold/MonitorControl-gmux>. It replaces both pieces
of the former interim workaround: no Karabiner rule is needed, and brightness keys no longer shell
out to a helper script.

## User-visible behavior

| Feature | Status |
| --- | --- |
| Menu-bar brightness slider | Working |
| F1/F2 brightness keys | Working after Accessibility approval |
| Smooth brightness transitions | Working |
| Slider tracking of external `gmuxbl` changes | Working |
| Settings window | Working |
| Boot-time brightness restore | Working through `install/` LaunchDaemon |
| MonitorControl OSD bezel | Code path exercised; visual rendering on Tahoe still needs explicit confirmation |
| macOS Control Center/system slider | Not restored |

## Architecture

```
MonitorControl menu slider / media-key tap
  → AppleDisplay brightness model
  → GmuxBacklight.swift
  → GmuxBrightness IOKit user client
  → gmux backlight PWM
```

The important implementation choice is that MonitorControl talks to the user
client directly instead of invoking `gmuxbl`. The kext ABI is small:

- service name: `GmuxBrightness`
- selector 0: no scalar inputs; two scalar outputs, current brightness and
  maximum brightness
- selector 1: one scalar input, the raw brightness value

Direct user-client access keeps smooth brightness animation inexpensive and
avoids process-spawn latency. `gmuxbl` remains useful as a diagnostic and as
the boot-restore mechanism, but it is not in MonitorControl's write path.

## Brightness scale and persistence

The raw gmux scale is linear in light output. Human perception is nonlinear,
so the MonitorControl backend uses a perceptual mapping rather than exposing
the raw scale directly. It also enforces a nonzero minimum raw output to avoid
turning the panel completely off accidentally.

Writes are debounced to:

```text
/usr/local/hd3000/brightness-level
```

The LaunchDaemon in `install/` restores that raw value after loading the kext
at boot.

## Permissions and signing

MonitorControl needs Accessibility approval to capture brightness media keys.
If the app is ad-hoc signed, macOS keys that approval to the exact cdhash:
rebuilding the app invalidates the approval even if the bundle identifier and
path are unchanged. For development, either expect to reapprove Accessibility
after each rebuild or use a stable self-signed signing identity.

## Karabiner removal

The old Karabiner-Elements rule that ran `gmuxbl-step` is obsolete. With this
integration active:

- remove the `Gmux brightness keys (F1/F2)` complex-modification rule
- remove `/usr/local/bin/gmuxbl-step` if it was installed only for Karabiner
- uninstall Karabiner-Elements if it has no other use

Keeping both active is not recommended: two key handlers can double-step or
fight over brightness changes.
