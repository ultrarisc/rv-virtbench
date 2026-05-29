#!/bin/sh
#
# pi_sandbox.sh -- guest-side PI calculation for pause/resume test.
#
# Calculates PI (3000 digits) twice, recording MD5 checksums.
# The caller (pause_resume.sh) compares the two results to verify
# that pause+resume did not corrupt guest compute state.

set -eu

require_cmds() {
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || {
            echo "ERROR: required command not found: $cmd" >&2
            exit 1
        }
    done
}

require_cmds bc md5sum

SCALE=3000


calc_pi() {
    echo "scale=${SCALE}; 4*a(1)" | bc -l -q
}

log_pi_result() {
    local label="$1" data="$2"
    local checksum
    checksum="$(echo "$data" | md5sum | cut -d' ' -f1)"
    echo "flagpi ${checksum} ${label}"
}

echo 'Calculating PI (first pass)...'
result1="$(calc_pi)"
log_pi_result 'test1' "$result1"

echo 'Calculating PI (second pass)...'
result2="$(calc_pi)"
log_pi_result 'test2' "$result2"
