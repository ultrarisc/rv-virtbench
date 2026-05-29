#!/bin/sh
#
# sandbox.sh -- guest-side CoreMark benchmark.
#
# Invoked by lkvm inside the guest.  Runs CoreMark three times in
# succession.  Workdir is passed via the kernel command-line.

set -eu

HOSTWORKDIR="$(cat /proc/cmdline | tr ' ' '\n' | grep 'workdir=' | cut -d= -f2)"

if [ -z "$HOSTWORKDIR" ]; then
    echo 'ERROR: workdir= not found on kernel command line' >&2
    exit 1
fi

COREMARK="/host${HOSTWORKDIR}/coremark.exe"

echo '=== CoreMark (sandbox) ==='
"$COREMARK"
"$COREMARK"
"$COREMARK"
