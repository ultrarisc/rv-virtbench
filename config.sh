#!/bin/sh
#
# config.sh -- shared configuration for rv-virtbench
#
# All values use ${VAR:-default} so they can be overridden at runtime:
#   MAX_GUESTS=4 ./vcpu_overbooking.sh

# Number of guests for parallel tests.
MAX_GUESTS="${MAX_GUESTS:-16}"

# Coremark overhead threshold (0.0 - 1.0).
OVERHEAD_THRESHOLD="${OVERHEAD_THRESHOLD:-0.90}"

# Guest memory for stress tests (MB).
STRESS_MEMORY="${STRESS_MEMORY:-300}"

# QEMU configuration.
QEMU_MEMORY="${QEMU_MEMORY:-4G}"
QEMU_SMP="${QEMU_SMP:-4}"
QEMU_IMAGE="${QEMU_IMAGE:-./rootfs.img}"
