#!/bin/sh

mkdir -p /dev/shm
mount -t tmpfs shm /dev/shm
HOSTWORKDIR=$(cat /proc/cmdline | tr ' ' '\n' | grep 'workdir=' | cut -d= -f2)

cd /host/$HOSTWORKDIR/linpack
./xhpl  

/host$HOSTWORKDIR/7za b
