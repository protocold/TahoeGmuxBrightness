# The debugging saga: four "freezes", one null pointer

During development the test machine hard-froze four times in apparent
correlation with this kext. The panics were invisible on screen (the broken
legacy graphics stack cannot draw the panic UI), so every crash looked like a
mysterious hardware hang — suggesting the gmux port access itself was
destabilizing the machine, possibly racing AppleMuxControl.

It was never the hardware.

## The evidence

A photograph of the post-reboot panic report finally showed the truth:

```
panic: Kernel trap, type 14 = page fault, Fault CR2: 0x0000000000000010
Panicked task: gmuxbl
Backtrace: org.hd3000metal.GmuxBrightness:
  GmuxBrightnessUserClient::externalMethod(...) + 0x22
  _is_io_connect_method + 0x31d ...
```

`CR2 = 0x10` is a null pointer dereference at offset 0x10 — in the user
client's method dispatch, before a single port access. The freezes were the
same bug every time; the machine was panicking instantly whenever the CLI
made its first method call.

## The bug

In the user client's `externalMethod` override:

```cpp
*dispatch = methods[selector];   // WRONG
```

`dispatch` is a by-value parameter that arrives **NULL**. The correct,
documented pattern is to reassign the local variable and let the base class
consume it:

```cpp
dispatch = (IOExternalMethodDispatch *)&methods[selector];
if (!target)
    target = this;
return IOUserClient::externalMethod(selector, arguments, dispatch, target, reference);
```

Writing the dispatch struct through the null pointer faults the moment the
struct copy stores at offset 0x10 — matching the panic exactly.

## Lessons baked into the design

1. **No hardware access at load time.** The kext's `start()` only publishes
   properties and registers the service. Even though hardware was exonerated,
   load-time probing of hardware concurrently owned by another driver
   (AppleMuxControl) is needlessly risky, and keeping load-time behavior
   trivially safe makes future panics unambiguous to attribute.
2. **Panic screens can be invisible.** On systems with patched/broken graphics,
   a kernel panic looks exactly like a hard hang. Always pull
   `/Library/Logs/DiagnosticReports/*.panic` after reboot before theorizing.
   `keepsyms=1` in boot-args gives symbolized backtraces.
3. **Approval is keyed to the binary.** Every rebuild invalidates user consent
   and costs a GUI click plus a reboot. Batch your fixes; review the whole
   user client before each cycle, not just the line you changed.
