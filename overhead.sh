#!/bin/sh

type nohup
if [ $? -ne 0 ];then
    echo nohup is not find
    exit 0
fi

type sed
if [ $? -ne 0 ];then
    echo sed is not find
    exit 1
fi

type bc
if [ $? -ne 0 ];then
    echo bc is not find
    exit 1
fi

type ./lkvm-static
if [ $? -ne 0 ];then
    echo ./lkvm-static is not find
    exit 1
fi


if [ ! -e "./sandbox.sh" ];then
    echo ./sandbox.sh is not find
    exit 1
fi
if [ ! -e "./Image" ];then
    echo ./Image is not find
    exit 1
fi
if [ ! -e "./coremark.exe" ];then
    echo ./coremark.exe is not find
    exit 1
fi

standard=0.90

echo --------------------------------------------------------------------------------
echo Start the test. The test program is coremark


echo Running coremark on guest...
nohup ./lkvm-static run -k ./Image -p "workdir=$(pwd)" -d oneguest --sandbox sandbox.sh --name oneguest > result/oneguest.txt 2>&1 &

wait

echo Running coremark on host...
./coremark.exe > result/host_coremark.txt
host1=$(sed '/CoreMark ... : /!d;s/.* : //;s/ \/.*//1g' result/host_coremark.txt)
./coremark.exe > result/host_coremark.txt
host2=$(sed '/CoreMark ... : /!d;s/.* : //;s/ \/.*//1g' result/host_coremark.txt)
./coremark.exe > result/host_coremark.txt
host3=$(sed '/CoreMark ... : /!d;s/.* : //;s/ \/.*//1g' result/host_coremark.txt)

oneguest=$(sed '/CoreMark ... : /!d;s/.* : //;s/ \/.*//1g' result/oneguest.txt)


oneguest1=$(echo $oneguest | cut -d " " -f 1)
oneguest2=$(echo $oneguest | cut -d " " -f 2)
oneguest3=$(echo $oneguest | cut -d " " -f 3)


if [ -z "$host1" ] || [ -z "$host2" ] || [ -z "$host3" ] || [ -z "$oneguest1" ] || [ -z "$oneguest2" ] || [ -z "$oneguest3" ]; then
  echo Coremark runs incorrectly and does not get a valid score!
  exit 2
fi


oneguest=$(echo "scale=6;($oneguest1 + $oneguest2 + $oneguest3)/3"|bc)
host=$(echo "scale=6;($host1 + $host2 + $host3)/3"|bc)


result=$(printf "%.6f" $(echo "scale=6;$oneguest/$host"|bc))

if [ $(echo "scale=6;(1 > $result) && ($result > $standard)"|bc) -eq 1 ];then
        printf 'The output is as expected : Threshold is\033[4;36m 90%% - 100%% \033[0m\n'
else
	printf '\033[31m Warning \033[0m  The result is outside the threshold range : Threshold is\033[4;36m 90%% - 100%% \033[0m\n'
fi
echo result is $(echo "scale=6;$result*100"|bc)%
