#!/bin/bash

# 检查必要命令和文件是否存在
required_cmds=("nohup" "sed" "bc" "./lkvm-static")
required_files=("./sandbox.sh" "./Image" "./coremark.exe")

for cmd in "${required_cmds[@]}"; do
    type "$cmd" >/dev/null 2>&1 || { echo "$cmd is not found"; exit 1; }
done

for file in "${required_files[@]}"; do
    [ -e "$file" ] || { echo "$file is not found"; exit 1; }
done

echo "--------------------------------------------------------------------------------"
echo "Start the test. The test program is coremark.exe"

# 单核guest测试
echo "Running one guest test..."
nohup ./lkvm-static run --name oneguest -d oneguest \
    -k ./Image -p "workdir=$(pwd)"  --sandbox sandbox.sh  > result/oneguest.txt 2>&1 &
wait

# 多核guest测试
echo "Running multiple guest tests..."
for i in {1..16}; do
    echo "Running guest$i..."
    nohup ./lkvm-static run --name test$i -d test$i -p "workdir=$(pwd)" \
        -k ./Image --sandbox sandbox.sh > "result/guest$i.txt" 2>&1 &
done
wait
# 检查文件是否存在且非空
for file in result/oneguest.txt result/guest{1..16}.txt; do
    if [ ! -s "$file" ]; then
        echo "Error: $file is missing or empty."
        exit 1
    fi
done

# 提取 CoreMark 分数函数
extract_coremark() {
    local file=$1
    sed -n 's/.*CoreMark .*: \([0-9.]*\) \/.*$/\1/p' "$file" | xargs
}

# 提取并计算 oneguest 的平均分
oneguest_scores=$(extract_coremark result/oneguest.txt)
if [ -z "$oneguest_scores" ]; then
    echo "Error: Failed to extract scores from oneguest.txt"
    exit 2
fi


# 计算 oneguest 平均值
oneguest=$(echo "$oneguest_scores" | awk '{sum=0; for(i=1;i<=NF;i++) sum+=$i; print sum/NF}')
if [ -z "$oneguest" ]; then
    echo "Error: Failed to calculate average for oneguest"
    exit 3
fi
echo "Oneguest average score: $oneguest"

# 初始化数组存储 16 个测试结果
declare -a results
declare -a percentages

# 提取每个 guest 的分数并计算平均值和百分比
for i in {1..16}; do
    test_scores=$(extract_coremark "result/guest$i.txt")
    if [ -z "$test_scores" ]; then
        echo "Error: Failed to extract scores from guest$i.txt"
        exit 4
    fi

    # 计算平均值
    result=$(echo "$test_scores" | awk '{sum=0; for(i=1;i<=NF;i++) sum+=$i; print sum/NF}')
    if [ -z "$result" ]; then
        echo "Error: Failed to calculate average for guest$i"
        exit 5
    fi
    results+=("$result")

    # 计算百分比
    percentage=$(awk -v test="$result" -v guest="$oneguest" 'BEGIN {printf "%.2f", (test / guest) * 100}')
    percentages+=("$percentage")
done

# 打印所有测试结果
for i in {1..16}; do
    echo "Guest$i average score: ${results[$((i-1))]}"
    echo "Guest$i percentage of Oneguest: ${percentages[$((i-1))]}%"
done


