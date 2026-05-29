#!/bin/sh

type bc
if [ $? -ne 0 ];then
    echo bc is not find
    exit 1
fi

type md5sum
if [ $? -ne 0 ];then
    echo md5sum is not find
    exit 1
fi


echo Calculate PI for the first time
echo "scale=3000; 4*a(1)" | bc -l -q > test1

echo Calculate PI for the second time
echo "scale=3000; 4*a(1)" | bc -l -q > test2

result1=$(md5sum test1)
echo flagpi$result1

result2=$(md5sum test2)
echo flagpi$result2
