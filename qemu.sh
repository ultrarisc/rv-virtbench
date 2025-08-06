#!/bin/bash

#运行前需先安装qemu-system-riscv64
echo "Running qemu+kvm"
qemu-system-riscv64  --accel kvm -cpu host -M virt -nographic -m 4G -smp 4 -kernel ./Image  -drive file=./rootfs.img,format=raw,if=virtio  -append "console=ttyS0 rw root=/dev/vda" > result/qemu.txt 2>&1 

LOGFILE="result/qemu.txt"

if grep -q 'Correct operation validated' "$LOGFILE"; then
    echo "✅ Test Passed: found 'Correct operation validated' in $LOGFILE"
    exit 0
else
    echo "❌ Test Failed: 'Correct operation validated' not found in $LOGFILE"
    exit 1
fi
