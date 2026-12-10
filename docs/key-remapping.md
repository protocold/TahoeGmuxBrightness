# Wiring F1/F2 with Karabiner-Elements (validated interim)

Until the native chain is restored, the brightness keys can drive `gmuxbl`
directly. Validated working on the target machine (macOS 26 Tahoe,
MacBookPro8,2).

## Pieces

1. **Karabiner-Elements** (v17+): install the vendor dmg/pkg. It needs two
   one-time GUI approvals: the **driver extension** (System Settings →
   General → Login Items & Extensions → Driver Extensions — a restart is
   required after approving) and **Input Monitoring** for its services.
   Note: the core service XPC-crash-loops in its log until the driver
   extension is truly activated; approval alone is not enough, the restart
   completes it.
2. **A stepping helper**, `/usr/local/bin/gmuxbl-step` — the gmux scale is
   linear-light, so steps must be multiplicative to feel even:

```sh
#!/bin/sh
cur=$(/usr/local/bin/gmuxbl 2>/dev/null | awk '{print $2}')
max=$(/usr/local/bin/gmuxbl 2>/dev/null | awk '{print $5}')
[ -z "$cur" ] && exit 1
if [ "$1" = "up" ]; then
  new=$(( cur * 7 / 5 ))
  [ "$new" -lt $((cur + 1500)) ] && new=$((cur + 1500))
  [ "$new" -gt "$max" ] && new=$max
else
  new=$(( cur * 5 / 7 ))
  [ "$new" -lt 2000 ] && new=2000   # floor: never black out the screen
fi
/usr/local/bin/gmuxbl "$new" >/dev/null 2>&1
echo "$new" > /usr/local/hd3000/brightness-level 2>/dev/null
```

Make `brightness-level` user-writable so the stepping persists across reboots
without sudo (`sudo chown <user> /usr/local/hd3000/brightness-level`).
`gmuxbl` itself needs no root: the user client is open to unprivileged users.

3. **The Karabiner rule** in `~/.config/karabiner/karabiner.json` inside the
   selected profile's `complex_modifications.rules`:

```json
{
  "description": "Gmux brightness keys (F1/F2)",
  "manipulators": [
    { "type": "basic", "from": { "key_code": "f1" },
      "to": [ { "shell_command": "/usr/local/bin/gmuxbl-step down" } ] },
    { "type": "basic", "from": { "key_code": "f2" },
      "to": [ { "shell_command": "/usr/local/bin/gmuxbl-step up" } ] }
  ]
}
```

## If the keys don't fire

Keyboards differ in what F1/F2 emit. Use **Karabiner-EventViewer** (installed
with Karabiner-Elements) and press the keys: if they show as consumer
`brightness_down/up` events rather than `f1`/`f2` key codes, change the
`from` blocks to `{ "consumer_key_code": "brightness_down" }` /
`"brightness_up"` respectively.
