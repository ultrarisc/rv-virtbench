#!/bin/sh

for cmd in nohup sed bc ./lkvm-static; do
    type "$cmd" >/dev/null 2>&1 || { echo "$cmd is not found"; exit 1; }
done

for file in ./sandbox_stress.sh ./Image ./linpack ./7za; do
    [ -e "$file" ] || { echo "$file is not found"; exit 1; }
done

echo "--------------------------------------------------------------------------------"

echo "Running multiple guest tress tests..."
i=1
while [ "$i" -le 16 ]; do
    echo "Running guest$i..."
    nohup ./lkvm-static run -m 300 --name test$i -d test$i -p "workdir=$(pwd) nohz_full=1-7 rcu_nocbs=1-7" \
        -k ./Image --sandbox sandbox_stress.sh > "result/stress_guest$i.txt" 2>&1 &
    i=$((i + 1))
done

wait

all_passed=true
i=1
while [ "$i" -le 16 ]; do
    logfile="result/stress_guest$i.txt"
    echo "Checking $logfile..."

    if grep -q "1 tests completed and passed residual checks" "$logfile" &&
       grep -q "Tot:" "$logfile" &&
       grep -q "Info: KVM session ended normally" "$logfile"; then
        echo "Guest$i: Passed"
    else
        echo "Guest$i: Failed"
        all_passed=false
    fi
    i=$((i + 1))
done

if $all_passed; then
    echo "All guests passed the stress test."
    exit 0
else
    echo "Some guests failed the stress test."
    exit 1
fi
