#!/bin/sh
#
# common.sh -- shared utilities for rv-virtbench
#
# Source this file from other scripts.  All scripts run from the
# rv-virtbench/ directory, which is self-contained with all
# required binaries.

set -u

# Capture the directory from which the user invoked the script.
INVOCATION_DIR="${PWD:-$(pwd)}"
RESULT_DIR="${INVOCATION_DIR}/result"

# --- logging ---
log_info()  { printf '[%s] [INFO] %s\n' "$(date '+%H:%M:%S')" "$*"; }
log_warn()  { printf '[%s] [WARN] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }
log_error() { printf '[%s] [ERROR] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }
log_pass()  { printf '[%s] [PASS] %s\n' "$(date '+%H:%M:%S')" "$*"; }
log_fail()  { printf '[%s] [FAIL] %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }

die() {
    log_error "$*"
    exit 1
}

# --- dependency checks ---
require_cmds() {
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || die "required command not found: $cmd"
    done
}

require_files() {
    for file in "$@"; do
        [ -e "$file" ] || die "required file not found: $file"
    done
}

require_files_exec() {
    for file in "$@"; do
        [ -x "$file" ] || die "required executable not found: $file"
    done
}

# --- result helpers ---
ensure_result_dir() {
    mkdir -p "$RESULT_DIR"
}

# Safely check that a result file is non-empty, die if not.
check_result_file() {
    local file="$1"
    if [ ! -s "$file" ]; then
        die "result file missing or empty: $file"
    fi
}

# --- numeric helpers ---
# Average a list of numbers from stdin (one per line).
avg() {
    awk '{sum+=$1; n++} END {if(n>0) printf "%.6f", sum/n}'
}

# Percentage: (numerator / denominator) * 100, formatted.
pct() {
    awk -v a="$1" -v b="$2" 'BEGIN {printf "%.2f", (a / b) * 100}'
}

# --- lkvm helpers ---
LKVM="./lkvm-static"

lkvm_run_bg() {
    local name="$1" disk="$2" sandbox="$3" outfile="$4"
    shift 4
    nohup "$LKVM" run         -k ./Image         -d "$disk"         --sandbox "$sandbox"         --name "$name"         "$@"         > "$outfile" 2>&1 &
}

lkvm_await() {
    wait
}

# --- summary ---
print_separator() {
    printf '%s\n' '----------------------------------------------------------------------'
}
