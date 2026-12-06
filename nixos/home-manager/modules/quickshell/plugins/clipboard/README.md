# Clipboard

The picker uses the same `cliphist` database as the Wayland session. Start
these two watchers once per session if they aren't already configured:

```sh
wl-paste --type text --watch cliphist store &
wl-paste --type image --watch cliphist store &
```

Quickshell doesn't start duplicate watchers or keep a separate copy of regular
history. Deleting an unpinned entry or confirming a wipe affects the shared
`cliphist` database.

Use the pin icon or `Ctrl+P` to pin or unpin text and images. Pins appear first
and survive both retention limits and clearing regular history. Only explicit
pins are saved in a second `cliphist` database at
`${XDG_STATE_HOME:-$HOME/.local/state}/cliphist/fuzi-pins/db`. Unpinning returns
an item to regular history; unpin it first if you want to delete it.
