# The gmux backlight interface

The gmux is the graphics multiplexer FPGA in pre-retina dual-GPU MacBook Pros.
Among other duties (display muxing, GPU power gating) it generates the panel
backlight PWM. It is controlled through an indexed I/O-port interface at
I/O base `0x700`, the same interface Linux's `apple-gmux` driver uses.

## Registers (offsets from base)

| port | meaning |
|------|---------|
| `0x04` | version major (read; 2 on validated machine) |
| `0x70` | max brightness (read, 32-bit) |
| `0x74` | current brightness (read/write, 32-bit) |

## Access pattern

```
read32(port)  = inl(base + port)
write32(port) = outl(value, base + port)    # little-endian dword
```

Values are masked to 24 bits (`0x00ffffff`). Linux writes byte-wise; a single
little-endian dword write is equivalent on real hardware (the chipset breaks
it into consecutive byte writes) and is what the chipsec-based implementations
use.

On the validated MacBookPro8,2: max = 142711, factory-shipped current ≈ 125134.
Values are consistent across reboots, evidence of real persistent hardware
registers rather than noise.

## Scale semantics

The value is the PWM duty — linear in emitted light. Human brightness
perception is roughly logarithmic, so perceived brightness ≈ linear^(~1/3):
50% linear feels like ~80%. Practical calibration on the validated machine:

| value | feels like |
|-------|-----------|
| 25000 | comfortable medium |
| 55000 | bright |
| 125134 | near maximum |

## Why not use the kernel's own backlight path?

Tahoe's IOGraphicsFamily still accepts `bklt`/`brightness` parameter writes —
they update registry state — but no longer forwards them to the gmux on these
machines. Writing the registry properties therefore changes nothing physical.
The user-space chain is equally broken (corebrightnessd never logs, keys
produce nothing), so there is no sanctioned path left; direct hardware access
is the only working interface.
