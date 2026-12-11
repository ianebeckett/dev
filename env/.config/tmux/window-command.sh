#!/bin/sh

# tmux may report the interpreter rather than the foreground application's name.
case "$2" in
    node) app=codex ;;
    python*) app=freehand ;;
    *) printf '%s\n' "$2"; exit ;;
esac

ps -t "${1#/dev/}" -o stat= -o comm= 2>/dev/null |
    awk -v app="$app" -v fallback="$2" '
        $1 ~ /\+/ && $2 ~ ("(^|/)" app "$") { found = 1 }
        END { print found ? app : fallback }
    '
