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

type ./lkvm-static
if [ $? -ne 0 ];then
    echo ./lkvm-static is not find
    exit 1
fi

if [ ! -e "./pi_sandbox.sh" ];then
    echo ./pi_sandbox.sh is not find
    exit 1
fi
if [ ! -e "./Image" ];then
    echo ./Image is not find
    exit 1
fi
echo ---------------------------------------------------------
echo Start the guest pause_resume
nohup ./lkvm-static run -k ./Image -d pause_resume --sandbox pi_sandbox.sh --name pause_resume > result/pause_resume.txt 2>&1 &

sleep 5

echo Pause guest
./lkvm-static pause -n pause_resume
sleep 5
echo Resume guest
./lkvm-static resume -n pause_resume

wait

result=$(sed '/flagpi/!d;s/flagpi//;s/ test.*//1g' result/pause_resume.txt)

result1=$(echo $result | cut -d " " -f 1)
result2=$(echo $result | cut -d " " -f 2)

if [ -z "$result1" ] || [ -z "$result2" ]; then
  echo The running result of the test program is wrong, and no valid score is obtained!
fi


echo "$result1"
echo "$result2"

if [ "$result1" != "$result2" ];then
        printf 'Guest pause-resume \033[31m error \033[0m\n'
else
	echo Guest pause-resume is normal
fi
