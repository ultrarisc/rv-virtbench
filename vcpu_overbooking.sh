#!/bin/sh

for cmd in nohup sed bc ./lkvm-static; do
    type "$cmd" >/dev/null 2>&1 || { echo "$cmd is not found"; exit 1; }
done

for file in ./sandbox.sh ./Image ./coremark.exe; do
    [ -e "$file" ] || { echo "$file is not found"; exit 1; }
done

echo "--------------------------------------------------------------------------------"
echo "Start the test. The test program is coremark.exe"

echo "Running one guest test..."
nohup ./lkvm-static run --name oneguest -d oneguest \
    -k ./Image -p "workdir=$(pwd)"  --sandbox sandbox.sh  > result/oneguest.txt 2>&1 &
wait

echo "Running multiple guest tests..."
i=1
while [ "$i" -le 16 ]; do
    echo "Running guest$i..."
    nohup ./lkvm-static run --name test$i -d test$i -p "workdir=$(pwd)" \
        -k ./Image --sandbox sandbox.sh > "result/guest$i.txt" 2>&1 &
    i=$((i + 1))
done
wait

for file in result/oneguest.txt result/guest1.txt result/guest2.txt result/guest3.txt result/guest4.txt result/guest5.txt result/guest6.txt result/guest7.txt result/guest8.txt result/guest9.txt result/guest10.txt result/guest11.txt result/guest12.txt result/guest13.txt result/guest14.txt result/guest15.txt result/guest16.txt; do
    if [ ! -s "$file" ]; then
        echo "Error: $file is missing or empty."
        exit 1
    fi
done

extract_coremark() {
    file=$1
    sed -n 's/.*CoreMark .*: \([0-9.]*\) \/.*$/\1/p' "$file" | xargs
}

oneguest_scores=$(extract_coremark result/oneguest.txt)
if [ -z "$oneguest_scores" ]; then
    echo "Error: Failed to extract scores from oneguest.txt"
    exit 2
fi

oneguest=$(echo "$oneguest_scores" | awk '{sum=0; for(i=1;i<=NF;i++) sum+=$i; print sum/NF}')
if [ -z "$oneguest" ]; then
    echo "Error: Failed to calculate average for oneguest"
    exit 3
fi
echo "Oneguest average score: $oneguest"

i=1
while [ "$i" -le 16 ]; do
    test_scores=$(extract_coremark "result/guest$i.txt")
    if [ -z "$test_scores" ]; then
        echo "Error: Failed to extract scores from guest$i.txt"
        exit 4
    fi

    result=$(echo "$test_scores" | awk '{sum=0; for(i=1;i<=NF;i++) sum+=$i; print sum/NF}')
    if [ -z "$result" ]; then
        echo "Error: Failed to calculate average for guest$i"
        exit 5
    fi

    percentage=$(awk -v test="$result" -v guest="$oneguest" 'BEGIN {printf "%.2f", (test / guest) * 100}')

    echo "Guest$i average score: $result"
    echo "Guest$i percentage of Oneguest: $percentage%"

    i=$((i + 1))
done
