#!/bin/bash

# 检查必要命令和文件是否存在
required_cmds=("nohup" "sed" "bc" "./lkvm-static")
required_files=("./sandbox.sh" "./Image" "./coremark-rv64gb-O3-static-unroll.exe")

for cmd in "${required_cmds[@]}"; do
    type "$cmd" >/dev/null 2>&1 || { echo "$cmd is not found"; exit 1; }
done

for file in "${required_files[@]}"; do
    [ -e "$file" ] || { echo "$file is not found"; exit 1; }
done

echo "--------------------------------------------------------------------------------"
echo "Start the test. The test program is coremark"

# 多核guest测试
echo "Running multiple guest tress tests..."
for i in {1..16}; do
    echo "Running guest$i..."
    nohup ./lkvm-static run --name test$i -d test$i -p "workdir=$(pwd)" \
        -k ./Image --sandbox sandbox_stress.sh > "result/stress_guest$i.txt" 2>&1 &
done

wait

# 检查每个 guest 的日志是否符合通过条件
all_passed=true
for i in {1..16}; do
    logfile="result/stress_guest$i.txt"
    echo "Checking $logfile..."

    if grep -q "1 tests completed and passed residual checks" "$logfile" &&
       grep -q "Tot:" "$logfile" &&
       grep -q "Info: KVM session ended normally" "$logfile"; then
        echo "Guest$i: ✅ Passed"
    else
        echo "Guest$i: ❌ Failed"
        all_passed=false
    fi
done

# 最终汇总
if $all_passed; then
    echo "🎉 All guests passed the stress test."
    exit 0
else
    echo "❌ Some guests failed the stress test."
    exit 1
fi
