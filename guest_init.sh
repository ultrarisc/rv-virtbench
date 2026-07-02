#!/bin/sh
#
# guest_init.sh -- initialise all KVMTool guest images.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

build_guest_names() {
    local names='oneguest pause_resume'
    local i=1
    while [ "$i" -le "$MAX_GUESTS" ]; do
        names="$names test$i"
        i=$((i + 1))
    done
    echo "$names"
}

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    log_info 'Cleaning lkvm state'
    rm -rf ~/.lkvm/*

    GUEST_NAMES="$(build_guest_names)"
    log_info "Setting up guest images (MAX_GUESTS=$MAX_GUESTS)"
    for guest in $GUEST_NAMES; do
        log_info "  lkvm setup $guest"
        "$LKVM" setup "$guest"
    done
    log_info 'Syncing data to disk...'
    sync
    log_info 'Guest initialisation complete'
}

main "$@"
