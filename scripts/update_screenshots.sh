#!/usr/bin/env bash
# Regenerate docs/screenshots by running deck and photographing the real windows.
#
# Starts a headless sway session (pixman software renderer), mako for
# notifications and kitty for prompts. grim takes the pictures. Needs:
#   sway grim mako kitty libnotify-bin dbus-launch python3-pil
#
# docs/screenshots/menu.png is written only when hyprlauncher actually opens.
# That needs the zwp_linux_dmabuf_v1 Wayland protocol, which a machine with
# no DRM device does not offer. The script leaves the menu shot out then.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT="$ROOT/docs/screenshots"
DECK="$ROOT/bin/deck"
RUNTIME=${DECK_SHOT_RUNTIME:-/tmp/deck-shot-runtime}
mkdir -p "$OUT" "$RUNTIME"
chmod 700 "$RUNTIME"

for cmd in sway grim mako kitty notify-send dbus-launch python3; do
    command -v "$cmd" >/dev/null || { echo "update_screenshots: missing $cmd" >&2; exit 1; }
done
python3 -c 'import PIL' 2>/dev/null || { echo "update_screenshots: missing python3-pil" >&2; exit 1; }

eval "$(dbus-launch --sh-syntax)"
export XDG_RUNTIME_DIR="$RUNTIME"
export LIBGL_ALWAYS_SOFTWARE=1
export GALLIUM_DRIVER=llvmpipe
export WLR_BACKENDS=headless
export WLR_HEADLESS_OUTPUTS=1
export WLR_RENDERER=pixman
export WLR_LIBINPUT_NO_DEVICES=1

sway_pid="" mako_pid=""
cleanup() {
    if [[ -n $mako_pid ]]; then kill "$mako_pid" 2>/dev/null || true; fi
    if [[ -n $sway_pid ]]; then kill "$sway_pid" 2>/dev/null || true; fi
    if [[ -n ${DBUS_SESSION_BUS_PID:-} ]]; then kill "$DBUS_SESSION_BUS_PID" 2>/dev/null || true; fi
}
trap cleanup EXIT

cat >"$RUNTIME/sway.conf" <<'EOF'
output * bg #1e1e2e solid_color
default_border pixel 2
font pango:DejaVu Sans 11
bar { mode invisible }
EOF

sway -c "$RUNTIME/sway.conf" >"$RUNTIME/sway.log" 2>&1 &
sway_pid=$!
export WAYLAND_DISPLAY=wayland-1
ready=0
for _ in $(seq 1 50); do
    sock=$(find "$RUNTIME" -maxdepth 1 -name 'sway-ipc.*.sock' -print -quit 2>/dev/null || true)
    if [[ -n $sock ]] && SWAYSOCK=$sock swaymsg -t get_outputs >/dev/null 2>&1; then
        export SWAYSOCK=$sock
        ready=1
        break
    fi
    sleep 0.1
done
if [[ $ready -ne 1 ]]; then
    echo "update_screenshots: sway did not start" >&2
    cat "$RUNTIME/sway.log" >&2 || true
    exit 1
fi

# Default mako height is short enough to clip deck stats (the uptime line).
mkdir -p "$RUNTIME/config/mako"
cat >"$RUNTIME/config/mako/config" <<'EOF'
width=480
height=400
margin=12
padding=12
default-timeout=0
anchor=top-right
font=DejaVu Sans 11
EOF
XDG_CONFIG_HOME="$RUNTIME/config" mako >"$RUNTIME/mako.log" 2>&1 &
mako_pid=$!
sleep 0.2

# Crop a grim shot down to the window or notification. Pixels stay untouched.
crop() {
    python3 - "$1" "$2" <<'PY'
import sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGB")
w, h = im.size
px = im.load()
bg = (0x1E, 0x1E, 0x2E)

def is_bg(p):
    return abs(p[0] - bg[0]) < 3 and abs(p[1] - bg[1]) < 3 and abs(p[2] - bg[2]) < 3

bg_n = tot = 0
for y in range(0, h, 4):
    for x in range(0, w, 4):
        tot += 1
        if is_bg(px[x, y]):
            bg_n += 1
if tot and bg_n / tot > 0.25:
    minx, miny, maxx, maxy = w, h, 0, 0
    for y in range(h):
        for x in range(w):
            if not is_bg(px[x, y]):
                if x < minx: minx = x
                if y < miny: miny = y
                if x > maxx: maxx = x
                if y > maxy: maxy = y
    if maxx < minx:
        im.save(dst)
        sys.exit(0)
    pad = 16
    box = (max(0, minx - pad), max(0, miny - pad), min(w, maxx + pad + 1), min(h, maxy + pad + 1))
else:
    # Full-window terminal: keep the text, drop the empty rows below it.
    m = 4
    minx, miny, maxx, maxy = w, h, 0, 0
    for y in range(m, h - m):
        for x in range(m, w - m):
            if max(px[x, y]) > 24:
                if x < minx: minx = x
                if y < miny: miny = y
                if x > maxx: maxx = x
                if y > maxy: maxy = y
    if maxx < minx:
        im.save(dst)
        sys.exit(0)
    pad = 18
    box = (max(0, minx - pad), max(0, miny - pad), min(w, maxx + pad + 1), min(h, maxy + pad + 1))
im.crop(box).save(dst)
PY
}

shoot() { # shoot <dest> 
    local raw="$RUNTIME/full.png"
    grim "$raw"
    crop "$raw" "$1"
}

close_windows() {
    swaymsg '[app_id="deck-note"] kill' >/dev/null 2>&1 || true
    makoctl dismiss --all >/dev/null 2>&1 || true
    sleep 0.2
}

echo "note prompt"
setsid "$DECK" note </dev/null >/dev/null 2>&1 &
note_pid=$!
shown=0
for _ in $(seq 1 50); do
    if swaymsg -t get_tree | grep -q '"app_id": "deck-note"'; then shown=1; break; fi
    sleep 0.1
done
if [[ $shown -eq 1 ]]; then
    sleep 0.4
    shoot "$OUT/note.png"
    echo "  wrote note.png"
else
    echo "  note window did not appear" >&2
    rm -f "$OUT/note.png"
fi
kill "$note_pid" 2>/dev/null || true
close_windows

echo "stats notification"
"$DECK" stats >/dev/null
sleep 0.4
shoot "$OUT/stats.png"
echo "  wrote stats.png"
close_windows

echo "bench report"
report_dir=${XDG_DATA_HOME:-$HOME/.local/share}/deck/bench
before=$(find "$report_dir" -name '*.txt' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2- || true)
setsid "$DECK" bench sys lang --quick </dev/null >/dev/null 2>&1 &
bench_pid=$!
found=""
for _ in $(seq 1 150); do
    f=$(find "$report_dir" -name '*.txt' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2- || true)
    if [[ -n $f && $f != "$before" ]] && grep -q "smaller is faster" "$f"; then
        found=$f
        break
    fi
    sleep 0.2
done
if [[ -n $found ]] && swaymsg -t get_tree | grep -q '"app_id": "deck-note"'; then
    sleep 0.7
    shoot "$OUT/bench.png"
    echo "  wrote bench.png"
else
    echo "  bench window was not captured" >&2
    rm -f "$OUT/bench.png"
    exit 1
fi
kill "$bench_pid" 2>/dev/null || true
close_windows

echo "menu"
rm -f "$OUT/menu.png"
setsid "$DECK" </dev/null >"$RUNTIME/menu.log" 2>&1 &
menu_pid=$!
sleep 1
if kill -0 "$menu_pid" 2>/dev/null && swaymsg -t get_tree | grep -q 'hyprlauncher'; then
    sleep 0.3
    shoot "$OUT/menu.png"
    echo "  wrote menu.png"
else
    echo "  menu not captured (hyprlauncher did not open a window)"
    rm -f "$OUT/menu.png"
fi
kill "$menu_pid" 2>/dev/null || true
close_windows

echo "screenshots in $OUT"
