-- Example Hyprland (Lua config) keybinds for deck. Copy what you like into your config.
-- Keybinds on other compositors just run the same `deck <command>`.
-- deck toolbox (~/.local/bin/deck, run `deck help`)
hl.bind(mainMod .. " + X",             hl.dsp.exec_cmd("deck"))        -- menu of all deck tools
hl.bind(mainMod .. " + SHIFT + V",     hl.dsp.exec_cmd("deck clip"))   -- clipboard history
hl.bind(mainMod .. " + SHIFT + C",     hl.dsp.exec_cmd("deck pick"))   -- color picker
hl.bind(mainMod .. " + SHIFT + Print", hl.dsp.exec_cmd("deck rec"))    -- screen record start/stop
hl.bind(mainMod .. " + N",             hl.dsp.exec_cmd("deck note"))   -- quick note
hl.bind(mainMod .. " + SHIFT + I",     hl.dsp.exec_cmd("deck stats"))  -- system stats
hl.bind(mainMod .. " + period",        hl.dsp.exec_cmd("deck emoji"))  -- emoji picker (like Windows)
hl.bind(mainMod .. " + SHIFT + N",     hl.dsp.exec_cmd("deck notes"))  -- open the notes file
-- deck extras live on SUPER + ALT (free of other binds)
hl.bind(mainMod .. " + ALT + Print",   hl.dsp.exec_cmd("deck shot"))   -- screenshot an area
hl.bind(mainMod .. " + ALT + O",       hl.dsp.exec_cmd("deck ocr"))    -- copy text from the screen
hl.bind(mainMod .. " + ALT + Q",       hl.dsp.exec_cmd("deck qr"))     -- QR code from clipboard/typed text
hl.bind(mainMod .. " + ALT + C",       hl.dsp.exec_cmd("deck scanqr")) -- scan a QR code on screen
hl.bind(mainMod .. " + ALT + D",       hl.dsp.exec_cmd("deck dl"))     -- download a video (clipboard link or prompt)
hl.bind(mainMod .. " + ALT + T",       hl.dsp.exec_cmd("deck timer"))  -- start a timer (asks how long)
hl.bind(mainMod .. " + ALT + Y",       hl.dsp.exec_cmd("deck timer list"))  -- show running timers
hl.bind(mainMod .. " + ALT + K",       hl.dsp.exec_cmd("deck timer stop"))  -- stop all timers
hl.bind(mainMod .. " + ALT + W",       hl.dsp.exec_cmd("deck go"))     -- open a site / web search (yt cl gh an gm)
hl.bind(mainMod .. " + ALT + H",       hl.dsp.exec_cmd("deck cheatsheet"))  -- deck cheat sheet
