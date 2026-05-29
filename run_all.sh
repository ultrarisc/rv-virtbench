#!/bin/sh
#
# run_all.sh -- master entry point for the rv-virtbench suite.
#
# Usage:  cd rv-virtbench && ./run_all.sh
#
# Environment variables:
#   SKIP_INIT=1   Skip guest-init (if already initialized).
#   SKIP_HEAVY=1  Skip long-running tests (stress, overbooking).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    print_separator
    log_info 'rv-virtbench suite started'

    run_phase1

    if [ "${SKIP_HEAVY:-0}" -ne 1 ]; then
        run_phase2
    else
        log_info 'SKIP_HEAVY=1, skipping heavy tests'
    fi

    print_separator
    log_info 'rv-virtbench suite finished'
}

run_phase1() {
    if [ "${SKIP_INIT:-0}" -ne 1 ]; then
        run_test 'guest_init' 'guest_init.sh'
    fi
    run_test 'overhead'     'overhead.sh'
    run_test 'pause_resume' 'pause_resume.sh'
    run_test 'qemu'         'qemu.sh'
}

run_phase2() {
    run_test 'vcpu_overbooking' 'vcpu_overbooking.sh'
    run_test 'test_stress'      'test_stress.sh'
}

run_test() {
    local label="$1" script="$2"
    print_separator
    log_info "Running: $label ($script)"

    local rc=0
    sh "$SCRIPT_DIR/$script" || rc=$?

    if [ "$rc" -eq 0 ]; then
        log_pass "$label finished successfully"
    else
        log_error "$label failed with exit code $rc"
    fi
}

main "$@"
