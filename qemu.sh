#!/bin/sh
#
# qemu.sh -- QEMU+KVM boot validation test.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

. "$SCRIPT_DIR/common.sh"
. "$SCRIPT_DIR/config.sh"

readonly SUCCESS_MARKER='Correct operation validated'

main() {
    ensure_result_dir
    log_info "Result directory: $RESULT_DIR"
    require_cmds qemu-system-riscv64

    print_separator
    log_info 'QEMU+KVM boot test'

    log_info 'Booting guest via QEMU...'
    qemu-system-riscv64         --accel kvm         -cpu host         -M virt         -nographic         -m "$QEMU_MEMORY"         -smp "$QEMU_SMP"         -kernel ./Image         -drive "file=${QEMU_IMAGE},format=raw,if=virtio"         -append 'console=ttyS0 rw root=/dev/vda'         > "$RESULT_DIR/qemu.txt" 2>&1

    if grep -qF "$SUCCESS_MARKER" "$RESULT_DIR/qemu.txt"; then
        log_pass 'QEMU+KVM boot test passed'
    else
        log_fail 'QEMU+KVM boot test failed'
        exit 1
    fi
}

main "$@"
