DECK CHEAT SHEET                (press q to close)
Your toolbox: deck · SUPER = the Windows key

SHORTCUTS
  SUPER + X               Deck menu (all tools, plus this cheat sheet)
  SUPER + SHIFT + V       Clipboard history: pick an old item to copy it again
  SUPER + SHIFT + C       Color picker: click any pixel, its hex code is copied
  SUPER + SHIFT + Print   Screen recording: select an area to start, press again to stop
  SUPER + N               Quick note (saved to ~/notes.md with a timestamp)
  SUPER + SHIFT + I       System stats popup (load, RAM, disk, temperature, uptime)
  SUPER + .               Emoji picker: search by name, the emoji is copied (paste with Ctrl+V)
  SUPER + SHIFT + N       Open the notes file
  SUPER + ALT + Print     Screenshot an area (file + clipboard; plain Print does the same)
  SUPER + ALT + O         OCR: select text on screen, it is copied (needs tesseract-data-eng)
  SUPER + ALT + Q         QR code from the clipboard (or type the text); image is copied
  SUPER + ALT + C         Scan a QR code on screen, its content is copied
  SUPER + ALT + D         Download a video: clipboard link, or paste one when asked
  SUPER + ALT + T         Timer: asks how long (25m, 90s, 1h30m, or: 25m study)
  SUPER + ALT + Y         Show running timers
  SUPER + ALT + W         Open a site or search: yt gh an (+ words), or any text
  SUPER + ALT + K         Stop all timers
  SUPER + ALT + H         This cheat sheet

FROM A TERMINAL
  deck                    open the menu
  deck clip               clipboard history
  deck pick               color picker
  deck rec                start / stop screen recording
  deck note <text>        add a note without opening a window
  deck notes              open ~/notes.md
  deck stats              system stats popup
  deck emoji              emoji picker (recently used ones come first)
  deck shot               screenshot an area (file + clipboard)
  deck ocr                select text on screen, it is copied as text
  deck qr [text]          QR code from text or the clipboard (image copied)
  deck scanqr             select a QR code on screen, its content is copied
  deck dl [url]           download a video (url or clipboard) to ~/Videos/Downloads
  deck timer 25m [label]  countdown (90s, 25m, 1h30m; bare number = minutes)
  deck timer list         show running timers
  deck timer stop         cancel all running timers (also: deck stop timer)
  deck timer pomodoro     preset: 25m Focus then 5m Break (pomodoro*4 repeats; deck timer presets lists them)
  deck go yt lofi         YouTube search. Keys: yt gh an (add your own in the config). Plain words search the web
  deck bench [group]      benchmark this machine (deck bench help for groups and options)
  deck doctor             checks every tool's dependencies and prints the fix command
  deck config             edit folders, timer presets, site shortcuts, browser
  deck cheatsheet         this cheat sheet
  deck help               short command list

WHERE THINGS GO
  Settings                ~/.config/deck/config (deck config)
  Recordings              ~/Videos/Recordings/rec_<date>.mp4 (path is copied too)
  Screenshots and QR      ~/Pictures/Screenshots/
  Downloads               ~/Videos/Downloads/
  Notes                   ~/notes.md
  Clipboard history       cliphist (only text/images copied since login)

RELATED
  daywall                 wallpaper follows the time of day (daywall night / daywall auto)
  theme                   switch the whole desktop's colors (theme help)
