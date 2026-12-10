# shellcheck shell=bash
# deck bench: benchmark lots of things on this machine. Sourced by deck, run with: deck bench [groups] [options]
# Nothing here opens a window: "apps" are timed with --version and the display variables unset.

BENCH_GROUPS="sys cpu mem lang compiled programs apps image disk net"

bench_usage() {
    cat <<'EOF'
deck bench [groups...] [options]

Groups (default: all):
  sys       machine info
  cpu       hashing, compression, single vs all cores
  mem       memory bandwidth
  lang      every scripting language that is installed (hello world + fib(22))
  compiled  compile and run time: gcc, g++, clang, rustc, go
  programs  startup time of common command-line tools
  apps      startup time of desktop apps (--version only, no window opens)
  image     decode / convert / resize a 4K test image (ffmpeg, ImageMagick, Pillow)
  disk      sequential read/write, copy, move, many small files
  net       DNS, latency, download and upload speed (Cloudflare speed test)

Options:
  -q, --quick     smaller sizes and fewer repeats
  --dir PATH      where the disk tests run (default: your cache dir). Point it at a USB stick to test the stick
  --to PATH       also time a move to this folder (use another disk to test a cross-disk move)
  --offline       skip the net group
  deck bench list     show the groups        deck bench last     show the last saved report
EOF
}

# ---- helpers ---------------------------------------------------------------------------------
if [[ -n ${BENCH_COLOR:-} ]]; then
    C_H=$'\e[38;5;205m\e[1m' C_G=$'\e[32m' C_D=$'\e[2m' C_R=$'\e[0m'
else
    C_H='' C_G='' C_D='' C_R=''
fi

G_NAMES=() G_VALS=() G_NOTES=()
g_reset() { G_NAMES=(); G_VALS=(); G_NOTES=(); }
g_add()   { G_NAMES+=("$1"); G_VALS+=("$2"); G_NOTES+=("${3:-}"); }

# g_print <title> <time|rate> [unit]   time: values are microseconds (lower wins); rate: higher wins
g_print() {
    local title=$1 kind=$2 unit=${3:-} i
    ((${#G_NAMES[@]})) || { printf '\n%s%s%s\n  %snothing to measure here%s\n' "$C_H" "$title" "$C_R" "$C_D" "$C_R"; return; }
    printf '\n%s%s%s\n' "$C_H" "$title" "$C_R"
    for i in "${!G_NAMES[@]}"; do printf '%s\t%s\t%s\n' "${G_NAMES[i]}" "${G_VALS[i]}" "${G_NOTES[i]}"; done |
        if [[ $kind == rate ]]; then sort -t$'\t' -k2,2gr; else sort -t$'\t' -k2,2g; fi |
        awk -F'\t' -v kind="$kind" -v unit="$unit" -v cg="$C_G" -v cd="$C_D" -v cr="$C_R" '
            { n[NR]=$1; v[NR]=$2; note[NR]=$3; if ($2+0 > mx) mx=$2+0; w = length($1) > w ? length($1) : w }
            END {
                for (i = 1; i <= NR; i++) {
                    val = v[i] + 0
                    if (kind == "time") {
                        txt = (val >= 1000000) ? sprintf("%.2f s", val/1e6) : (val >= 1000 ? sprintf("%.1f ms", val/1e3) : sprintf("%d us", val))
                        frac = mx ? val/mx : 0; rel = (v[1]+0) ? val/(v[1]+0) : 1
                    } else {
                        txt = sprintf("%.1f %s", val, unit)
                        frac = mx ? val/mx : 0; rel = val ? (v[1]+0)/val : 1
                    }
                    bar = int(24*frac + 0.5); if (bar < 1) bar = 1
                    b = ""; for (k = 0; k < bar; k++) b = b "#"
                    r = (i == 1) ? "fastest" : sprintf("%.1fx slower", rel)
                    if (kind == "rate" && i == 1) r = "best"
                    col = (i == 1) ? cg : "";
                    printf "  %s%-*s  %12s  %-24s %s%s%s%s\n", col, w, n[i], txt, b, (i==1 ? "" : cd), r, cr, (note[i] != "" ? "  " cd note[i] cr : "")
                }
            }'
}

# b_run <runs> <cmd...>: median wall time in microseconds -> B_US. returns 1 if the command failed.
b_run() {
    local runs=$1; shift
    local -a t=(); local i s e rc=0
    for ((i = 0; i < runs; i++)); do
        s=${EPOCHREALTIME/[.,]/}
        { "$@" </dev/null >/dev/null 2>&1; } 2>/dev/null || rc=1
        e=${EPOCHREALTIME/[.,]/}
        t+=($((e - s)))
        ((rc)) && break
        ((e - s > 2000000)) && break      # slow one: do not repeat it
    done
    B_US=$(printf '%s\n' "${t[@]}" | sort -n | awk '{a[NR]=$1} END {print a[int((NR+1)/2)]}')
    return $rc
}

# rate <MB> <microseconds> -> MB/s
rate() { awk -v mb="$1" -v us="$2" 'BEGIN { v = (us > 0) ? mb / (us / 1e6) : 0; printf "%.1f", v }'; }
have() { command -v "$1" >/dev/null 2>&1; }

# ---- groups ----------------------------------------------------------------------------------
bench_sys() {
    local cpu cores ram fs
    cpu=$(awk -F: '/model name/ {gsub(/^ +/, "", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null)
    cores=$(nproc 2>/dev/null)
    ram=$(awk '/MemTotal/ {printf "%.1f GiB", $2/1048576}' /proc/meminfo)
    fs=$(df -T "$B_DIR" 2>/dev/null | awk 'NR==2 {print $2 ", " $5 " free"}')
    printf '\n%sMachine%s\n' "$C_H" "$C_R"
    printf '  %-10s %s\n  %-10s %s\n  %-10s %s\n  %-10s %s\n  %-10s %s\n' \
        CPU "${cpu:-unknown}" Cores "${cores:-?}" RAM "$ram" Kernel "$(uname -sr)" "Test disk" "$B_DIR ($fs)"
}

bench_cpu() {
    local mb=$((B_QUICK ? 64 : 256)) data="$B_TMP/cpu.txt" runs=$((B_QUICK ? 1 : 3))
    seq 1 $((mb * 90000)) >"$data" 2>/dev/null
    local size_mb; size_mb=$(( $(stat -c %s "$data") / 1048576 ))
    g_reset
    local name cmd
    for name in sha256sum md5sum; do
        have "$name" && b_run "$runs" "$name" "$data" && g_add "$name" "$(rate "$size_mb" "$B_US")"
    done
    for cmd in "gzip -1 -c" "gzip -6 -c" "zstd -3 -q -c" "xz -1 -c" "bzip2 -1 -c"; do
        have "${cmd%% *}" || continue
        b_run "$runs" bash -c "$cmd \"$data\" >/dev/null" && g_add "$cmd" "$(rate "$size_mb" "$B_US")"
    done
    g_print "CPU throughput on ${size_mb} MB of text" rate "MB/s"

    if have sha256sum; then
        local n; n=$(nproc 2>/dev/null || echo 1); g_reset
        b_run 1 sha256sum "$data" && local one=$B_US
        par() { local j; for ((j = 0; j < n; j++)); do sha256sum "$data" >/dev/null & done; wait; }
        b_run 1 par && g_add "1 core" "$(rate "$size_mb" "${one:-1}")" && \
            g_add "all $n cores" "$(rate $((size_mb * n)) "$B_US")" "scaling x$(awk -v a="${one:-1}" -v b="$B_US" -v n="$n" 'BEGIN { printf "%.1f", n * a / b }') of $n"
        g_print "Cores: sha256sum on one core vs every core" rate "MB/s"
    fi
    rm -f "$data"
}

bench_mem() {
    local gb=$((B_QUICK ? 4 : 16)); g_reset
    b_run 1 dd if=/dev/zero of=/dev/null bs=1M count=$((gb * 1024)) && g_add "memory copy (dd)" "$(rate $((gb * 1024)) "$B_US")"
    g_print "Memory bandwidth" rate "MB/s"
}

# name -> L_BIN L_ARGS L_EXT L_FIB L_HELLO
lang_def() {
    L_BIN=$1 L_ARGS='' L_EXT='txt' L_HELLO='' L_FIB=''
    case $1 in
    bash)    L_EXT='sh';   L_HELLO='echo hi'; L_FIB='f(){ local n=$1; if ((n<2)); then r=$n; else f $((n-1)); local a=$r; f $((n-2)); r=$((a+r)); fi; }; f 22; echo $r' ;;
    dash)    L_EXT='sh';   L_HELLO='echo hi'; L_FIB='f(){ n=$1; if [ $n -lt 2 ]; then r=$n; else f $((n-1)); a=$r; f $((n-2)); r=$((a+r)); fi; }; f 22; echo $r' ;;
    zsh)     L_EXT='zsh';  L_HELLO='echo hi'; L_FIB='f(){ local n=$1; if ((n<2)); then r=$n; else f $((n-1)); local a=$r; f $((n-2)); r=$((a+r)); fi; }; f 22; echo $r' ;;
    fish)    L_EXT='fish'; L_HELLO='echo hi'; L_FIB='function f; set -l n $argv[1]; if test $n -lt 2; set -g r $n; else; f (math $n-1); set -l a $r; f (math $n-2); set -g r (math $a+$r); end; end; f 22; echo $r' ;;
    python3) L_EXT='py';   L_HELLO='print("hi")'; L_FIB='def f(n): return n if n<2 else f(n-1)+f(n-2)
print(f(22))' ;;
    pypy3)   L_EXT='py';   L_HELLO='print("hi")'; L_FIB='def f(n): return n if n<2 else f(n-1)+f(n-2)
print(f(22))' ;;
    perl)    L_EXT='pl';   L_HELLO='print "hi\n"'; L_FIB='sub f{my $n=shift; $n<2?$n:f($n-1)+f($n-2)} print f(22),"\n";' ;;
    ruby)    L_EXT='rb';   L_HELLO='puts "hi"'; L_FIB='def f(n) n<2 ? n : f(n-1)+f(n-2) end
puts f(22)' ;;
    node)    L_EXT='js';   L_HELLO='console.log("hi")'; L_FIB='function f(n){return n<2?n:f(n-1)+f(n-2)} console.log(f(22))' ;;
    deno)    L_ARGS='run';  L_EXT='js'; L_HELLO='console.log("hi")'; L_FIB='function f(n){return n<2?n:f(n-1)+f(n-2)} console.log(f(22))' ;;
    bun)     L_EXT='js';   L_HELLO='console.log("hi")'; L_FIB='function f(n){return n<2?n:f(n-1)+f(n-2)} console.log(f(22))' ;;
    lua)     L_EXT='lua';  L_HELLO='print("hi")'; L_FIB='local function f(n) if n<2 then return n end return f(n-1)+f(n-2) end print(f(22))' ;;
    luajit)  L_EXT='lua';  L_HELLO='print("hi")'; L_FIB='local function f(n) if n<2 then return n end return f(n-1)+f(n-2) end print(f(22))' ;;
    php)     L_EXT='php';  L_HELLO='<?php echo "hi\n";'; L_FIB='<?php function f($n){return $n<2?$n:f($n-1)+f($n-2);} echo f(22),"\n";' ;;
    gawk)    L_ARGS='-f'; L_EXT='awk'; L_HELLO='BEGIN{print "hi"}'; L_FIB='function f(n){return n<2?n:f(n-1)+f(n-2)} BEGIN{print f(22)}' ;;
    mawk)    L_ARGS='-f'; L_EXT='awk'; L_HELLO='BEGIN{print "hi"}'; L_FIB='function f(n){return n<2?n:f(n-1)+f(n-2)} BEGIN{print f(22)}' ;;
    tclsh)   L_EXT='tcl';  L_HELLO='puts hi'; L_FIB='proc f n {if {$n<2} {return $n}; expr {[f [expr {$n-1}]]+[f [expr {$n-2}]]}}
puts [f 22]' ;;
    julia)   L_EXT='jl';   L_HELLO='println("hi")'; L_FIB='f(n) = n<2 ? n : f(n-1)+f(n-2)
println(f(22))' ;;
    Rscript) L_EXT='R';    L_HELLO='cat("hi\n")'; L_FIB='f <- function(n) if (n<2) n else f(n-1)+f(n-2)
cat(f(22),"\n")' ;;
    guile)   L_ARGS='-s'; L_EXT='scm'; L_HELLO='(display "hi")'; L_FIB='(define (f n) (if (< n 2) n (+ (f (- n 1)) (f (- n 2))))) (display (f 22))' ;;
    racket)  L_EXT='rkt';  L_HELLO='#lang racket/base
(display "hi")'; L_FIB='#lang racket/base
(define (f n) (if (< n 2) n (+ (f (- n 1)) (f (- n 2)))))
(display (f 22))' ;;
    sbcl)    L_ARGS='--script'; L_EXT='lisp'; L_HELLO='(princ "hi")'; L_FIB='(defun f (n) (if (< n 2) n (+ (f (- n 1)) (f (- n 2))))) (princ (f 22))' ;;
    pwsh)    L_ARGS='-NoProfile -File'; L_EXT='ps1'; L_HELLO='Write-Output hi'; L_FIB='function f($n){ if($n -lt 2){return $n}; return (f ($n-1)) + (f ($n-2)) }; Write-Output (f 22)' ;;
    *)       return 1 ;;
    esac
}

bench_lang() {
    local runs=$((B_QUICK ? 1 : 3)) name f
    local langs=(bash dash zsh fish python3 pypy3 perl ruby node deno bun lua luajit php gawk mawk tclsh julia Rscript guile racket sbcl pwsh)
    local found=()
    for name in "${langs[@]}"; do have "$name" && found+=("$name"); done
    g_reset
    for name in "${found[@]}"; do
        lang_def "$name" || continue
        f="$B_TMP/hello.$L_EXT"; printf '%s\n' "$L_HELLO" >"$f"
        # shellcheck disable=SC2086
        b_run "$runs" timeout 60 "$L_BIN" $L_ARGS "$f" && g_add "$name" "$B_US"
    done
    g_print "Scripting languages: hello world (startup)  [${#found[@]} installed]" time
    g_reset
    for name in "${found[@]}"; do
        lang_def "$name" || continue
        f="$B_TMP/fib.$L_EXT"; printf '%s\n' "$L_FIB" >"$f"
        # shellcheck disable=SC2086
        if b_run "$runs" timeout 60 "$L_BIN" $L_ARGS "$f"; then g_add "$name" "$B_US"; else g_add "$name" "60000000" "failed or over 60 s"; fi
    done
    g_print "Scripting languages: recursive fib(22), startup included" time
}

bench_compiled() {
    local runs=$((B_QUICK ? 1 : 2)) d="$B_TMP/compiled"; mkdir -p "$d"
    cat >"$d/f.c" <<'EOF'
#include <stdio.h>
static long f(int n){return n<2?n:f(n-1)+f(n-2);}
int main(void){printf("%ld\n",f(35));return 0;}
EOF
    cat >"$d/f.cpp" <<'EOF'
#include <cstdio>
static long f(int n){return n<2?n:f(n-1)+f(n-2);}
int main(){std::printf("%ld\n",f(35));return 0;}
EOF
    cat >"$d/f.rs" <<'EOF'
fn f(n: u32) -> u64 { if n < 2 { n as u64 } else { f(n-1) + f(n-2) } }
fn main() { println!("{}", f(35)); }
EOF
    cat >"$d/f.go" <<'EOF'
package main
import "fmt"
func f(n int) int { if n < 2 { return n }; return f(n-1) + f(n-2) }
func main() { fmt.Println(f(35)) }
EOF
    g_reset; local rg=() name
    if have gcc;     then b_run "$runs" gcc -O2 -o "$d/gcc" "$d/f.c"    && { g_add "gcc -O2" "$B_US"; rg+=(gcc); }; fi
    if have g++;     then b_run "$runs" g++ -O2 -o "$d/gpp" "$d/f.cpp"  && { g_add "g++ -O2" "$B_US"; rg+=(gpp); }; fi
    if have clang;   then b_run "$runs" clang -O2 -o "$d/clang" "$d/f.c" && { g_add "clang -O2" "$B_US"; rg+=(clang); }; fi
    if have rustc;   then b_run "$runs" rustc -O -o "$d/rust" "$d/f.rs" && { g_add "rustc -O" "$B_US"; rg+=(rust); }; fi
    if have go;      then b_run "$runs" go build -o "$d/go" "$d/f.go"   && { g_add "go build" "$B_US"; rg+=(go); }; fi
    g_print "Compiling a small program" time
    g_reset
    for name in "${rg[@]}"; do b_run "$runs" "$d/$name" && g_add "$name" "$B_US"; done
    g_print "Running the compiled fib(35)" time
}

bench_programs() {
    local runs=$((B_QUICK ? 3 : 7)) p flag; g_reset
    local list=(git python3 node gcc clang go rustc ffmpeg ffprobe magick convert sqlite3 curl wget ssh rsync tar gzip zstd xz jq rg fd fzf bat nvim vim micro nano htop btop tmux fastfetch starship yt-dlp aria2c pacman systemctl docker podman make cmake)
    for p in "${list[@]}"; do
        have "$p" || continue
        case $p in go) flag=version ;; ssh|tmux) flag=-V ;; micro) flag=-version ;; ffprobe|magick|convert) flag=-version ;; *) flag=--version ;; esac
        b_run "$runs" timeout 10 "$p" "$flag" && g_add "$p" "$B_US"
    done
    g_print "Program startup: <program> --version (median of $runs)" time
}

bench_apps() {
    local runs=$((B_QUICK ? 2 : 5)) p flag; g_reset
    local list=(brave brave-browser firefox chromium google-chrome-stable code kitty alacritty foot mpv vlc gimp inkscape obs libreoffice nautilus dolphin thunar kate okular spectacle krita blender)
    for p in "${list[@]}"; do
        have "$p" || continue
        # no display variables: nothing can open a window
        b_run "$runs" env -u DISPLAY -u WAYLAND_DISPLAY -u XDG_SESSION_TYPE timeout 15 "$p" --version && g_add "$p" "$B_US"
    done
    g_print "Desktop app startup: <app> --version, no window (median of $runs)" time
}

bench_image() {
    local d="$B_TMP/img"; mkdir -p "$d"; local runs=$((B_QUICK ? 1 : 3)); g_reset
    local src="$d/src.png"
    if have ffmpeg; then
        ffmpeg -v error -y -f lavfi -i "testsrc2=size=3840x2160:rate=1" -frames:v 1 "$src" 2>/dev/null
    elif have magick; then
        magick -size 3840x2160 plasma:fractal "$src" 2>/dev/null
    elif have python3 && python3 -c 'import PIL' 2>/dev/null; then
        python3 -c "from PIL import Image; import os; Image.frombytes('RGB',(3840,2160),os.urandom(3840*2160*3)).save('$src')"
    fi
    [[ -s $src ]] || { g_print "Images" time; return; }
    local jpg="$d/src.jpg"
    if have ffmpeg; then ffmpeg -v error -y -i "$src" -q:v 3 "$jpg" 2>/dev/null; fi
    if have ffmpeg; then
        b_run "$runs" ffmpeg -v error -y -i "$src" -f null -                        && g_add "ffmpeg: decode 4K PNG" "$B_US"
        [[ -s $jpg ]] && b_run "$runs" ffmpeg -v error -y -i "$jpg" -f null -        && g_add "ffmpeg: decode 4K JPEG" "$B_US"
        b_run "$runs" ffmpeg -v error -y -i "$src" -q:v 3 "$d/o.jpg"                 && g_add "ffmpeg: PNG to JPEG" "$B_US"
        ffmpeg -hide_banner -encoders 2>/dev/null | grep -q libwebp &&
            b_run "$runs" ffmpeg -v error -y -i "$src" "$d/o.webp"                   && g_add "ffmpeg: PNG to WebP" "$B_US"
        b_run "$runs" ffmpeg -v error -y -i "$src" -vf scale=1280:-1 "$d/o2.png"     && g_add "ffmpeg: resize to 1280 wide" "$B_US"
    fi
    if have magick; then
        b_run "$runs" magick "$src" -resize 1280x "$d/m1.jpg"                        && g_add "ImageMagick: resize to 1280 wide" "$B_US"
        b_run "$runs" magick "$src" "$d/m2.webp"                                      && g_add "ImageMagick: PNG to WebP" "$B_US"
        b_run "$runs" magick identify "$src"                                          && g_add "ImageMagick: read the header" "$B_US"
    fi
    if have python3 && python3 -c 'import PIL' 2>/dev/null; then
        b_run "$runs" python3 -c "from PIL import Image; Image.open('$src').convert('RGB').resize((1280,720)).save('$d/p.jpg')" &&
            g_add "Pillow: open, resize, save" "$B_US"
    fi
    g_print "Images: 3840x2160 test picture" time
}

bench_disk() {
    local mb=${BENCH_MB:-$((B_QUICK ? 64 : 256))} d="$B_DIR/deck-bench-$$" nf=$((B_QUICK ? 300 : 1000)) i
    mkdir -p "$d/small" || { echo "deck bench: cannot write to $B_DIR" >&2; return 1; }
    g_reset
    b_run 1 dd if=/dev/zero of="$d/big" bs=1M count="$mb" conv=fsync && g_add "write $mb MB (fsync)" "$(rate "$mb" "$B_US")"
    local note=""
    if ! b_run 1 dd if="$d/big" of=/dev/null bs=1M iflag=direct; then note="cached (no O_DIRECT here)"; b_run 1 dd if="$d/big" of=/dev/null bs=1M; fi
    g_add "read $mb MB" "$(rate "$mb" "$B_US")" "$note"
    b_run 1 bash -c "cp '$d/big' '$d/big2' && sync -f '$d/big2'" && g_add "copy $mb MB" "$(rate "$mb" "$B_US")"
    g_print "Disk throughput in $B_DIR" rate "MB/s"

    g_reset
    b_run 1 bash -c "for ((i=0;i<$nf;i++)); do printf '%4096s' '' >'$d/small/f'\$i; done; sync -f '$d/small'" && g_add "create $nf small files (4 KB)" "$B_US"
    b_run 1 bash -c "cp -r '$d/small' '$d/small2' && sync -f '$d/small2'"          && g_add "copy the $nf files" "$B_US"
    b_run 1 bash -c "ls '$d/small' | wc -l; find '$d/small' -type f | wc -l"        && g_add "list and find them" "$B_US"
    b_run 1 mv "$d/small2" "$d/small3"                                               && g_add "move the folder (rename)" "$B_US"
    b_run 1 mv "$d/big2" "$d/big3"                                                   && g_add "move a $mb MB file (rename)" "$B_US"
    if [[ -n ${B_TO:-} && -d $B_TO ]]; then
        b_run 1 bash -c "mv '$d/big3' '$B_TO/deck-bench-big.$$' && sync -f '$B_TO/deck-bench-big.$$'" && g_add "move $mb MB to the --to folder" "$B_US" "$(rate "$mb" "$B_US") MB/s"
        rm -f "$B_TO/deck-bench-big.$$"
    fi
    b_run 1 rm -rf "$d/small" "$d/small3"                                            && g_add "delete the $nf files" "$B_US"
    g_print "Files and folders" time
    rm -rf "$d"
}

bench_net() {
    if [[ -n ${B_OFFLINE:-} ]]; then printf '\n%sInternet%s\n  %sskipped (--offline)%s\n' "$C_H" "$C_R" "$C_D" "$C_R"; return; fi
    have curl || { printf '\n%sInternet%s\n  needs curl\n' "$C_H" "$C_R"; return; }
    local mb=$((B_QUICK ? 10 : 50)) host=speed.cloudflare.com out
    g_reset
    have getent && b_run 3 getent hosts "$host" && g_add "DNS lookup ($host)" "$B_US"
    if b_run 3 curl -s -o /dev/null --max-time 10 "https://$host/__down?bytes=0"; then g_add "HTTPS request, tiny reply" "$B_US"; fi
    g_print "Internet latency" time
    g_reset
    out=$(curl -s -o /dev/null --max-time 60 -w '%{speed_download}' "https://$host/__down?bytes=$((mb * 1000000))" 2>/dev/null)
    [[ -n $out && $out != 0* ]] && g_add "download ${mb} MB" "$(awk -v b="$out" 'BEGIN { printf "%.1f", b * 8 / 1e6 }')"
    head -c $((mb * 400000)) /dev/zero >"$B_TMP/up.bin"
    out=$(curl -s -o /dev/null --max-time 60 -w '%{speed_upload}' --data-binary @"$B_TMP/up.bin" "https://$host/__up" 2>/dev/null)
    [[ -n $out && $out != 0* ]] && g_add "upload $((mb * 4 / 10)) MB" "$(awk -v b="$out" 'BEGIN { printf "%.1f", b * 8 / 1e6 }')"
    g_print "Internet speed (Cloudflare speed test)" rate "Mbit/s"
}

# ---- entry point -----------------------------------------------------------------------------
cmd_bench() {
    local groups=() all=() B_QUICK=0 B_OFFLINE='' B_TO='' B_DIR="${XDG_CACHE_HOME:-$HOME/.cache}" a
    local report_dir="$DATA_DIR/bench"
    while (($#)); do
        case $1 in
        -q | --quick) B_QUICK=1 ;;
        --offline) B_OFFLINE=1 ;;
        --dir) shift; B_DIR=${1:-$B_DIR} ;;
        --to) shift; B_TO=${1:-} ;;
        -h | --help | help) bench_usage; return 0 ;;
        list) printf '%s\n' $BENCH_GROUPS; return 0 ;;
        last) local f; f=$(ls -t "$report_dir"/*.txt 2>/dev/null | head -1); [[ -n $f ]] && cat "$f" || echo "no saved reports yet"; return 0 ;;
        all) read -ra all <<<"$BENCH_GROUPS"; groups+=("${all[@]}") ;;
        *) if [[ " $BENCH_GROUPS " == *" $1 "* ]]; then groups+=("$1"); else echo "deck bench: unknown group or option '$1' (try: deck bench help)" >&2; return 1; fi ;;
        esac
        shift
    done
    ((${#groups[@]})) || read -ra groups <<<"$BENCH_GROUPS"
    if [[ ! -t 0 && ! -t 1 && -z ${DECK_NO_WINDOW:-} ]]; then   # started from a keybind: show it in a window
        exec kitty --class deck-note -o font_size=12 -e bash -c '"$0" bench "$@"; read -n1 -s -r -p "press any key to close"' "$0" "${groups[@]}" "$([[ $B_QUICK == 1 ]] && echo --quick)"
    fi
    mkdir -p "$B_DIR" "$report_dir" || return 1
    B_TMP=$(mktemp -d "${TMPDIR:-/tmp}/deck-bench.XXXXXX"); trap 'rm -rf "$B_TMP"' EXIT
    local file; file="$report_dir/bench-$(date +%Y-%m-%d_%H-%M-%S).txt"
    {
        printf '%sdeck bench%s  %s%s, %s%s\n' "$C_H" "$C_R" "$C_D" "$(date '+%Y-%m-%d %H:%M')" "$([[ $B_QUICK == 1 ]] && echo quick || echo full)" "$C_R"
        for a in "${groups[@]}"; do "bench_$a"; done
        printf '\n%ssmaller is faster for times, bigger is faster for MB/s and Mbit/s%s\n' "$C_D" "$C_R"
    } | tee >(sed 's/\x1b\[[0-9;]*m//g' >"$file")
    sleep 0.2
    printf '%ssaved: %s%s\n' "$C_D" "${file/#$HOME/\~}" "$C_R"
}
