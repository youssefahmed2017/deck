# deck

A small desktop toolbox for Wayland/Hyprland, written in Bash. One command, many everyday tools, all of them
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
| `deck timer 25m [label]` | countdown timers, presets (`pomodoro*4`), `timer list`, `timer stop`, `timer presets` |
| `deck go yt lofi` | open a site or search it; plain words do a web search (built-in shortcuts: yt, gh, an) |
| `deck emoji` | emoji picker, recently used first (`deck emoji update` refreshes the list) |
| `deck note [text]` / `deck notes` | one-line timestamped notes in `~/notes.md` |
| `deck stats` | load, RAM, disk, temperature, uptime popup |
| `deck bench [groups]` | benchmark the machine: every installed scripting language, compilers, program and app startup, image decoding, disk copy/move, memory, CPU cores, internet speed. Reports are saved; `--dir` tests a USB stick |
| `deck cheatsheet` | the shortcut list, in a window |
| `deck doctor` | checks every dependency and prints the exact install command |
| `deck config` | edit your settings |

`deck help` prints the short list and `deck version` prints the version. `deck stop timer` is the same as `deck timer stop`.

## Screenshots

![note prompt](docs/screenshots/note.png)

`deck note` asks for a line in a kitty window.

![stats notification](docs/screenshots/stats.png)

`deck stats`: load, RAM, disk, temperature and uptime.

![bench report](docs/screenshots/bench.png)

`deck bench`, opened the way a keybind does it: the report in kitty, then a key to close.

## Install

```sh
git clone https://github.com/youssefahmed2017/deck
cd deck
make install            # installs to ~/.local (set PREFIX=/usr for system-wide)
deck doctor             # shows anything missing
```

`make install` puts `deck` on your `PATH`, and with it the bench module (`lib/bench.sh`), the cheat sheet and
bash, zsh and fish completions.

Needs a Wayland session. Core tools: `libnotify`, `hyprlauncher` (menus), `kitty` (prompt windows), `wl-clipboard`,
`grim`, `slurp`. Each command lists what else it needs, and `deck doctor` checks all of it. Arch:
`sudo pacman -S libnotify kitty wl-clipboard grim slurp cliphist hyprpicker wf-recorder tesseract tesseract-data-eng qrencode zbar yt-dlp aria2 python curl`

## Benchmarks

`deck bench` times what is actually installed and skips the rest. Groups: `sys cpu mem lang compiled programs apps image disk net`.

From a keybind the report opens in a kitty window and waits for a key. In a terminal it prints there.
Reports are saved in `~/.local/share/deck/bench/` (`deck bench last` reprints the latest).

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
engine, download height, whether downloads use aria2c, OCR languages, the default timer, timer presets and your own
`deck go` site shortcuts. See `examples/config`.

## Plugins

Drop a Bash file in `~/.config/deck/plugins/`. deck sources every `*.sh` there. A function named `plugin_<name>`
becomes the command `deck <name>`, and the words after it are the function's arguments. The filename does not have
to match.

```sh
# ~/.config/deck/plugins/hello.sh
plugin_hello() { notify "Hello" "$*"; }
```

```sh
deck hello world
```

A plugin runs inside deck, so it can call the helpers already there (`notify`, `need`, `ask`).

## Keybinds

deck does not grab keys itself. Bind whatever you like to `deck <command>`; `examples/hyprland-binds.lua` has a full set
for Hyprland. The menu (`deck`) and `deck cheatsheet` list the shortcuts you chose.

## Develop

```sh
make test      # headless tests: no windows, no clipboard, no network
make lint      # shellcheck
scripts/update_screenshots.sh   # refresh docs/screenshots from a live session
```

MIT licensed.
