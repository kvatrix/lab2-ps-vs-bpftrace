#!/usr/bin/env bash
set -euo pipefail

# В обычной Debian VM PID 2 — kthreadd, его дети — потоки ядра.
while :; do
    ps -e -o pid=,ppid=,comm=
    if read -r -t 0.05 signal; then
        [[ $signal == STOP ]] || exit 1
        break
    else
        (( $? > 128 )) || exit 1  # продолжаем только при тайм-ауте
    fi
done | awk -v name="$1" '
    $1 != 2 && $2 != 2 {
        users[$1] = 1
        if ($3 == name) seen[$1] = 1
    }
    END {
        print "ps (все пользовательские PID):", length(users)
        print "ps (только нагрузка):", length(seen)
    }
'
