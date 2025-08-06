#!/bin/bash
#guest中执行的脚本文件

HOSTWORKDIR=$(cat /proc/cmdline | tr ' ' '\n' | grep 'workdir=' | cut -d= -f2)

/host$HOSTWORKDIR/coremark.exe

/host$HOSTWORKDIR/coremark.exe

/host$HOSTWORKDIR/coremark.exe

