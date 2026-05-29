#!/bin/sh
#
# vcpu_overbooking.sh -- VCPU overbooking test.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    require_cmds nohup sed
    require_files_exec "$LKVM" ./coremark.exe
    require_files ./Image ./sandbox.sh

    print_separator
    log_info "VCPU overbooking test (CoreMark, up to ${MAX_GUESTS} guests)"

    run_baseline
    run_parallel

    local baseline="$(extract_scores "$RESULT_DIR/oneguest.txt")"
    [ -n "$baseline" ] || die 'failed to extract baseline CoreMark score'

    log_info "Baseline (1 guest): $baseline"

    local i=1
    while [ "$i" -le "$MAX_GUESTS" ]; do
        local file="$RESULT_DIR/guest${i}.txt"
        check_result_file "$file"

        local score="$(extract_scores "$file")"
        [ -n "$score" ] || die "failed to extract score from $file"

        local ratio="$(pct "$score" "$baseline")"
        log_info "Guest$i  score: $score  (${ratio}% of baseline)"

        i=$((i + 1))
    done

    log_pass 'VCPU overbooking test complete'
}

run_baseline() {
    log_info 'Running single-guest baseline...'
    lkvm_run_bg oneguest oneguest sandbox.sh "$RESULT_DIR/oneguest.txt"         -p "workdir=$SCRIPT_DIR"
    lkvm_await
    check_result_file "$RESULT_DIR/oneguest.txt"
}

run_parallel() {
    log_info "Starting $MAX_GUESTS concurrent guests..."
    local i=1
    while [ "$i" -le "$MAX_GUESTS" ]; do
        lkvm_run_bg "test$i" "test$i" sandbox.sh             "$RESULT_DIR/guest${i}.txt" -p "workdir=$SCRIPT_DIR"
        i=$((i + 1))
    done
    lkvm_await
}

extract_scores() {
    local file="$1"
    sed -n 's/.*CoreMark .*: \([0-9.]*\) \/.*$/\1/p' "$file" | avg
}

main "$@"
