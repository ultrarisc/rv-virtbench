#!/bin/sh
#
# sandbox_stress.sh -- guest-side stress benchmark.
#
# Runs HPL (linpack) followed by 7zip benchmark inside the guest.
# Workdir is passed via the kernel command-line.

set -eu

HOSTWORKDIR="$(cat /proc/cmdline | tr ' ' '\n' | grep 'workdir=' | cut -d= -f2)"

if [ -z "$HOSTWORKDIR" ]; then
    echo 'ERROR: workdir= not found on kernel command line' >&2
    exit 1
fi

HOST="/host${HOSTWORKDIR}"

# Create tmpfs for shared memory (required by HPL).
mkdir -p /dev/shm
mount -t tmpfs shm /dev/shm 2>/dev/null || true

echo '=== HPL Linpack ==='
cd "${HOST}/linpack"
./xhpl

echo '=== 7-Zip ==='
"${HOST}/7za" b
