# fish completion for deck
complete -c deck -f
complete -c deck -n '__fish_use_subcommand' -a 'clip pick rec note notes stats menu cheatsheet emoji shot ocr qr scanqr dl timer go bench doctor config stop version help'
complete -c deck -n '__fish_seen_subcommand_from timer' -a 'list stop presets pomodoro focus break tea'
complete -c deck -n '__fish_seen_subcommand_from emoji' -a 'update'
