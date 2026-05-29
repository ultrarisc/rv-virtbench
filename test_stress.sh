#!/bin/sh
#
# test_stress.sh -- concurrent guest stress test.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    require_cmds nohup
    require_files_exec "$LKVM"
    require_files ./Image ./sandbox_stress.sh ./linpack ./7za

    print_separator
    log_info "Concurrent guest stress test (HPL + 7-Zip, ${MAX_GUESTS} guests)"

    run_guests
    check_results
}

run_guests() {
    log_info "Starting $MAX_GUESTS concurrent stress guests..."
    local i=1
    while [ "$i" -le "$MAX_GUESTS" ]; do
        lkvm_run_bg "test$i" "test$i" sandbox_stress.sh             "$RESULT_DIR/stress_guest${i}.txt"             -m "$STRESS_MEMORY" -p "workdir=$SCRIPT_DIR nohz_full=1-7 rcu_nocbs=1-7"
        i=$((i + 1))
    done
    lkvm_await
}

check_results() {
    local i=1 failed=0
    while [ "$i" -le "$MAX_GUESTS" ]; do
        local file="$RESULT_DIR/stress_guest${i}.txt"
        check_result_file "$file"

        if grep -q '1 tests completed and passed residual checks' "$file" &&            grep -q 'Tot:' "$file" &&            grep -q 'Info: KVM session ended normally' "$file"; then
            log_pass "Guest$i stress test passed"
        else
            log_fail "Guest$i stress test failed"
            failed=$((failed + 1))
        fi
        i=$((i + 1))
    done

    if [ "$failed" -gt 0 ]; then
        die "$failed guest(s) failed the stress test"
    fi
    log_pass 'All guests passed the stress test'
}

main "$@"
