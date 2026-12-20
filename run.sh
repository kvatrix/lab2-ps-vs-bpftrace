#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

dir=$(mktemp -d ./lab2_XXXXXXXX)
trap 'rm -rf -- "$dir"' EXIT
name=${dir##*/}
cp /bin/sleep "$dir/$name"
echo "Имя нагрузки: $name"

# Первый тик — готовность, ещё десять тиков — измерение.
bpftrace -q -B line -e 'tracepoint:sched:sched_process_exec /comm == "'"$name"'" && @s >= 1 && @s < 11/ { @execs = count(); } interval:s:1 { @s++; if (@s == 1) { printf("START\n"); } if (@s == 11) { printf("STOP\n"); exit(); } } END { clear(@s); }' | {
    read -r signal
    [[ $signal == START ]]
    (
        sleep 0.3
        for ((i=0; i<300; i++)); do
            "$dir/$name" 0.015
        done
    ) &
    load=$!

    bash ps.sh "$name"
    if kill -0 "$load" 2>/dev/null; then
        kill "$load"
        echo "Нагрузка не уложилась в 10 секунд, замер недействителен." >&2
        exit 1
    fi
    wait "$load"
    cat  # bpftrace выводит @execs после STOP
}
