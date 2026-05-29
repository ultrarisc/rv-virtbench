#!/bin/sh
#
# overhead.sh -- measure KVM overhead using CoreMark.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

readonly HOST_RUNS=3

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    require_cmds nohup sed bc
    require_files_exec "$LKVM" ./coremark.exe
    require_files ./Image ./sandbox.sh

    print_separator
    log_info 'Overhead test (CoreMark, guest vs host)'

    run_guest
    local guest_avg="$(extract_scores "$RESULT_DIR/oneguest.txt")"

    run_host
    local host_avg="$(extract_scores "$RESULT_DIR/host_coremark.txt")"

    if [ -z "$guest_avg" ] || [ -z "$host_avg" ]; then
        die 'failed to extract CoreMark scores'
    fi

    local ratio
    ratio="$(awk -v g="$guest_avg" -v h="$host_avg"         'BEGIN {printf "%.6f", g / h}')"

    local pct_val
    pct_val="$(awk -v r="$ratio" 'BEGIN {printf "%.2f", r * 100}')"

    log_info "Guest avg : $guest_avg"
    log_info "Host  avg : $host_avg"
    log_info "Ratio     : ${pct_val}%"

    if awk -v r="$ratio" -v t="$OVERHEAD_THRESHOLD"         'BEGIN {exit (r >= t && r <= 1.0) ? 0 : 1}'; then
        log_pass "Overhead within threshold (${OVERHEAD_THRESHOLD} - 1.00)"
    else
        log_fail "Overhead outside threshold (${pct_val}%)"
        exit 1
    fi
}

run_guest() {
    log_info 'Running CoreMark on single guest...'
    lkvm_run_bg oneguest oneguest sandbox.sh "$RESULT_DIR/oneguest.txt"         -p "workdir=$SCRIPT_DIR"
    lkvm_await
    check_result_file "$RESULT_DIR/oneguest.txt"
}

run_host() {
    log_info 'Running CoreMark on host...'
    > "$RESULT_DIR/host_coremark.txt"
    local i=1
    while [ "$i" -le "$HOST_RUNS" ]; do
        ./coremark.exe >> "$RESULT_DIR/host_coremark.txt"
        i=$((i + 1))
    done
}

extract_scores() {
    local file="$1"
    sed -n 's/.*CoreMark .*: \([0-9.]*\) \/.*$/\1/p' "$file" | avg
}

main "$@"
