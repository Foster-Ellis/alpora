#!/usr/bin/env bash
# Screenshot helper. The first argument picks the mode (the picker passes it; no argument = region):
#   region  drag a box (default)
#   window  click one of the windows on the visible workspaces
#   screen  the whole monitor: `screen NAME` captures that output (the picker passes the monitor you chose);
#           without a name, one monitor is captured directly and with several you click the one to capture
# Saves to Pictures/Screenshots, copies the image to the clipboard and shows a notification.
set -euo pipefail
mode="${1:-region}"
geometry=""
output_name=""
case "$mode" in
    region)
        geometry="$(slurp)" || exit 0
        ;;
    window)
        # Window outlines on the visible workspaces, most recently focused first, for slurp to snap to.
        boxes="$(hyprctl -j clients | python3 -I -c '
import json, sys
monitors = json.loads(sys.argv[1])
visible = {m["activeWorkspace"]["id"] for m in monitors}
visible |= {m["specialWorkspace"]["id"] for m in monitors if m["specialWorkspace"].get("id")}
for c in sorted(json.load(sys.stdin), key=lambda c: c["focusHistoryID"]):
    if c["mapped"] and not c["hidden"] and c["workspace"]["id"] in visible:
        (x, y), (w, h) = c["at"], c["size"]
        print(f"{x},{y} {w}x{h}")
' "$(hyprctl -j monitors)")"
        if [ -z "$boxes" ]; then
            notify-send 'ALPORA' 'No window to capture on this workspace'
            exit 0
        fi
        geometry="$(printf '%s\n' "$boxes" | slurp -r)" || exit 0
        ;;
    screen)
        monitors="$(hyprctl -j monitors)"
        if [ -n "${2:-}" ]; then
            output_name="$2"
            if ! printf '%s' "$monitors" | python3 -I -c 'import json, sys; sys.exit(sys.argv[1] not in [m["name"] for m in json.load(sys.stdin)])' "$output_name"; then
                notify-send 'ALPORA' "Monitor $output_name is not connected"
                exit 1
            fi
        elif [ "$(printf '%s' "$monitors" | python3 -I -c 'import json, sys; print(len(json.load(sys.stdin)))')" -gt 1 ]; then
            geometry="$(slurp -o -r)" || exit 0
        else
            output_name="$(printf '%s' "$monitors" | python3 -I -c 'import json, sys; print(json.load(sys.stdin)[0]["name"])')"
        fi
        ;;
    *)
        echo "usage: $0 [region|window|screen [MONITOR]]" >&2
        exit 2
        ;;
esac
pictures="$(xdg-user-dir PICTURES)"
mkdir -p "$pictures/Screenshots"
output="$pictures/Screenshots/ALPORA-$(date +%Y%m%d-%H%M%S-%N).png"
if [ -n "$output_name" ]; then
    grim -o "$output_name" "$output"
else
    grim -g "$geometry" "$output"
fi
wl-copy --type image/png < "$output"
notify-send 'ALPORA' "Screenshot saved: $output"
