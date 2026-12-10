#!/usr/bin/env bash
# Headless tests: nothing here opens a window, touches the clipboard or the network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
export HOME; HOME=$(mktemp -d); export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
fail=0
export DECK_NO_WINDOW=1   # never open a window from tests
ok()  { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fail=1; }
eq()  { [[ $2 == "$3" ]] && ok "$1" || { bad "$1 (got '$2', want '$3')"; }; }

# shellcheck disable=SC1091
source bin/deck

eq "parse_time 90s"      "$(parse_time 90s)"   90
eq "parse_time 25m"      "$(parse_time 25m)"   1500
eq "parse_time 1h30m"    "$(parse_time 1h30m)" 5400
eq "parse_time bare 10"  "$(parse_time 10)"    600
eq "parse_time junk"     "$(parse_time abc)"   ""
eq "parse_time 5x"       "$(parse_time 5x)"    ""
eq "timer_names"         "$(timer_names)"      "pomodoro focus break tea"
eq "urlenc"              "$(urlenc 'lofi beats & chill')" "lofi%20beats%20%26%20chill"

eq "version"             "$(bash bin/deck version)" "deck $DECK_VERSION"
bash bin/deck help | grep -q "deck clip" && ok "help lists commands" || bad "help lists commands"
bash bin/deck nonsense 2>/dev/null; eq "unknown command exits 1" "$?" 1
eq "_commands has doctor" "$(bash bin/deck _commands | grep -c doctor)" 1
bash bin/deck timer nope 2>/dev/null; eq "bad timer exits 1" "$?" 1

# config overrides are sourced
mkdir -p "$XDG_CONFIG_HOME/deck"; echo 'DL_HEIGHT=480' >"$XDG_CONFIG_HOME/deck/config"
eq "config override" "$(bash -c 'source bin/deck; echo $DL_HEIGHT')" 480

# plugins: ~/.config/deck/plugins/*.sh adds commands
mkdir -p "$XDG_CONFIG_HOME/deck/plugins"
echo 'plugin_hello() { echo "hello $*"; }' >"$XDG_CONFIG_HOME/deck/plugins/hello.sh"
eq "plugin command" "$(bash bin/deck hello world)" "hello world"
rm -rf "$XDG_CONFIG_HOME/deck/plugins"

# emoji list builder (awk part) on a tiny sample
sample=$(mktemp)
cat >"$sample" <<'S'
# group: Smileys & Emotion
1F600                                                  ; fully-qualified     # 😀 E1.0 grinning face
1F636 200D 1F32B ; minimally-qualified # 😶‍🌫 E13.1 face in clouds
# group: Animals & Nature
1F436 ; fully-qualified # 🐶 E0.6 dog face
0023 FE0F 20E3 ; fully-qualified # #️⃣ E0.6 keycap: #
# fully-qualified is mentioned in this header comment line
S
out=$(awk '
    /^# group:/ { g = tolower($0); sub(/^# group: /, "", g); sub(/[ &].*/, "", g); next }
    /^[0-9A-F]+( [0-9A-F]+)* +; fully-qualified +# / {
        rest = $0; sub(/^.*; fully-qualified +# /, "", rest)
        n = split(rest, a, " "); name = ""
        for (i = 3; i <= n; i++) name = name (i > 3 ? " " : "") a[i]
        printf "%s  %s  · %s\n", a[1], name, g }' "$sample")
eq "emoji list rows" "$(wc -l <<<"$out")" 3
eq "emoji keycap #" "$(tail -1 <<<"$out")" "#️⃣  keycap: #  · animals"
eq "emoji row format" "$(sed -n 2p <<<"$out")" "🐶  dog face  · animals"

# bench: pure helpers and a few real (tiny, offline) runs
# shellcheck disable=SC1091
source lib/bench.sh
eq "bench rate" "$(rate 100 1000000)" "100.0"
eq "bench rate zero time" "$(rate 100 0)" "0.0"
b_run 3 true; [[ $B_US =~ ^[0-9]+$ ]] && ok "b_run measures" || bad "b_run measures"
b_run 1 false; eq "b_run reports failure" "$?" 1
eq "bench groups" "$(bash bin/deck bench list | wc -l)" 10
bash bin/deck bench nonsense >/dev/null 2>&1; eq "bench unknown group exits 1" "$?" 1
out=$(bash bin/deck bench sys lang --quick 2>&1)
grep -q "Machine" <<<"$out" && ok "bench sys" || bad "bench sys"
grep -qE "^ +bash " <<<"$out" && ok "bench lang finds bash" || bad "bench lang finds bash"
out=$(BENCH_MB=2 bash bin/deck bench disk --quick --dir "$HOME/benchdisk" 2>&1)
grep -q "write 2 MB" <<<"$out" && ok "bench disk" || bad "bench disk"
[[ -z $(ls "$HOME/benchdisk" 2>/dev/null) ]] && ok "bench disk cleans up" || bad "bench disk cleans up"
ls "$XDG_DATA_HOME"/deck/bench/*.txt >/dev/null 2>&1 && ok "bench saves a report" || bad "bench saves a report"
grep -q $'\e' "$XDG_DATA_HOME"/deck/bench/*.txt && bad "report has no colour codes" || ok "report has no colour codes"

((fail)) && { echo "FAILED"; exit 1; }
echo "all passed"
