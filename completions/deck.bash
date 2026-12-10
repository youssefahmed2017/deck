# bash completion for deck
_deck() {
    local cur=${COMP_WORDS[COMP_CWORD]} prev=${COMP_WORDS[COMP_CWORD-1]}
    if ((COMP_CWORD == 1)); then
        COMPREPLY=($(compgen -W "clip pick rec note notes stats menu cheatsheet emoji shot ocr qr scanqr dl timer go bench doctor config stop version help" -- "$cur"))
    elif [[ $prev == timer ]]; then
        COMPREPLY=($(compgen -W "list stop presets pomodoro focus break tea" -- "$cur"))
    elif [[ $prev == emoji ]]; then
        COMPREPLY=($(compgen -W "update" -- "$cur"))
    fi
}
complete -F _deck deck
