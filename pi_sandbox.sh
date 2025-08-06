#该脚本用于测试kvm的pause-resume的正确性，该脚本运行在guest linux中，通过pause_resume.sh调用
#该脚本依赖于bc、md5sum。运行前请保证运行环境完整。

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

result1=`md5sum test1`
echo flagpi$result1

result2=`md5sum test2`
echo flagpi$result2

