# deck

A small desktop toolbox for Wayland/Hyprland, written in one Bash script. One command, many everyday tools, all of them
bindable to a key and all of them showing results as desktop notifications.

| Command | What it does |
|---|---|
| `deck` | menu of every tool (shows each tool's shortcut so you learn it) |
| `deck clip` | clipboard history picker (cliphist) |
| `deck pick` | color picker, hex code to the clipboard |
| `deck rec` | start/stop an area screen recording |
| `deck shot` | screenshot an area to a file and the clipboard |
| `deck ocr` | select text on screen, it is copied as text (dark-mode friendly) |
| `deck qr [text]` / `deck scanqr` | make a QR code, or scan one on screen |
| `deck dl [url]` | download a video with yt-dlp (link or clipboard); uses **aria2c** when installed |
| `deck timer 25m [label]` | countdown timers, presets (`pomodoro*4`), `timer list`, `timer stop` |
| `deck go yt lofi` | open a site or search it; plain words do a web search |
| `deck emoji` | emoji picker, recently used first (`deck emoji update` refreshes the list) |
| `deck note [text]` / `deck notes` | one-line timestamped notes in `~/notes.md` |
| `deck stats` | load, RAM, disk, temperature, uptime popup |
| `deck bench [groups]` | benchmark the machine: every installed scripting language, compilers, program and app startup, image decoding, disk copy/move, memory, CPU cores, internet speed. Reports are saved; `--dir` tests a USB stick |
| `deck doctor` | checks every dependency and prints the exact install command |
| `deck config` | edit your settings |

## Install

```sh
git clone https://github.com/youssefahmed2017/deck
cd deck
make install            # installs to ~/.local (set PREFIX=/usr for system-wide)
deck doctor             # shows anything missing
```

Needs a Wayland session. Core tools: `libnotify`, `hyprlauncher` (menus), `kitty` (prompt windows), `wl-clipboard`,
`grim`, `slurp`. Each command lists what else it needs, and `deck doctor` checks all of it. Arch:
`sudo pacman -S libnotify kitty wl-clipboard grim slurp cliphist hyprpicker wf-recorder tesseract tesseract-data-eng qrencode zbar yt-dlp aria2`

## Benchmarks

`deck bench` times what is actually installed and skips the rest. Groups: `sys cpu mem lang compiled programs apps image disk net`.

```sh
deck bench --quick                       # everything, small sizes
deck bench lang compiled                 # which language is fastest here
deck bench disk --dir /run/media/me/USB  # speed of a USB stick or another disk
deck bench disk --to /mnt/other          # also time a move to another disk
deck bench net                           # DNS, latency, download/upload (Cloudflare speed test; --offline skips)
deck bench last                          # show the last saved report
```

Desktop apps are timed with `--version` and the display variables unset, so no window ever opens. The internet test only talks to `speed.cloudflare.com` and sends no personal data.

## Configure

`deck config` creates `~/.config/deck/config`, a plain Bash file that overrides the defaults: folders, browser, search
engine, download quality, OCR languages, timer presets and your own `deck go` site shortcuts. See `examples/config`.

## Keybinds

deck does not grab keys itself. Bind whatever you like to `deck <command>`; `examples/hyprland-binds.lua` has a full set
for Hyprland. The menu (`deck`) and `deck cheatsheet` list the shortcuts you chose.

## Develop

```sh
make test      # headless tests: no windows, no clipboard, no network
make lint      # shellcheck
```

MIT licensed.
