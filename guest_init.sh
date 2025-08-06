#!/bin/bash

# 新建result目录，用于存放guest的输出
mkdir result
# 定义所有虚拟机名称数组
guests=(
    oneguest
    pause_resume
    test{1..16}
)

# 循环处理每个虚拟机
for guest in "${guests[@]}"; do
    # 打印要执行的命令
    echo "./lkvm-static setup $guest"
    
    # 实际执行命令
    ./lkvm-static setup "$guest"
done
