#!/bin/sh
#
# pause_resume.sh -- test KVMTool guest pause / resume.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    require_cmds nohup sed
    require_files_exec "$LKVM"
    require_files ./Image ./pi_sandbox.sh

    print_separator
    log_info 'Pause / Resume test'

    log_info 'Starting guest pause_resume...'
    lkvm_run_bg pause_resume pause_resume pi_sandbox.sh         "$RESULT_DIR/pause_resume.txt"

    sleep 5

    log_info 'Pausing guest...'
    "$LKVM" pause -n pause_resume
    sleep 5

    log_info 'Resuming guest...'
    "$LKVM" resume -n pause_resume
    lkvm_await

    check_result_file "$RESULT_DIR/pause_resume.txt"

    local checksums
    checksums="$(sed -n '/flagpi/ s/flagpi//p' "$RESULT_DIR/pause_resume.txt"         | awk '{print $1}')"

    local sum1 sum2
    sum1="$(echo "$checksums" | sed -n '1p')"
    sum2="$(echo "$checksums" | sed -n '2p')"

    if [ -z "$sum1" ] || [ -z "$sum2" ]; then
        die 'failed to extract PI checksums from guest output'
    fi

    log_info "Checksum 1: $sum1"
    log_info "Checksum 2: $sum2"

    if [ "$sum1" = "$sum2" ]; then
        log_pass 'Pause/resume test passed (checksums match)'
    else
        log_fail 'Pause/resume test failed (checksums differ)'
        exit 1
    fi
}

main "$@"
