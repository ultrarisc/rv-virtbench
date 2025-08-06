#!/bin/bash
#guest中执行的脚本文件
mkdir -p /dev/shm
mount -t tmpfs shm /dev/shm
HOSTWORKDIR=$(cat /proc/cmdline | tr ' ' '\n' | grep 'workdir=' | cut -d= -f2)

cd /host/$HOSTWORKDIR/linpack
LD_PRELOAD=./libopenblas.so ./xhpl

/host$HOSTWORKDIR/7za b

