#compdef deck
_deck() {
    local -a cmds=(clip pick rec note notes stats menu cheatsheet emoji shot ocr qr scanqr dl timer go bench doctor config stop version help)
    if (( CURRENT == 2 )); then _describe 'command' cmds
    elif [[ $words[2] == timer ]]; then compadd list stop presets pomodoro focus break tea
    elif [[ $words[2] == emoji ]]; then compadd update
    fi
}
_deck "$@"
