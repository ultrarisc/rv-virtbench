# 一、文件结构
    guest_init.sh：新建guest运行所需rootfs  
    overhead.sh：测试虚拟化的性能开销  
    pause_resume.sh：测试kvmtool上pause-resume后guest程序执行的正确性  
    vcpu_overbooking.sh：验证在多个guest下同时运行测试程序，vcpu资源分配的公平性  
    pi_sandbox.sh：guest中运行的脚本，在pause_resume.sh中调用  
    sandbox.sh：guest中运行的脚本，在benchmark.sh、vcpu_overbooking.sh中调用  
    sandbox_stress.sh：guest中运行的脚本，在test_stress.sh中调用  
    test_stress.sh：验证多guest多vcpu压力测试的正确性
    qemu.sh：qemu+kvm启动linux并运行coremark程序
    coremark.exe，linpack，7za：guest中运行的测试程序 
    Image：guest运行所需的Linux Image
    rootfs.img：qemu运行所需的基础rootfs镜像

# 二、linux版本要求
    kvmtool需linux5.18及以上版本，qemu+kvm需linux6.2及以上版本

# 三、运行脚本
## 1、准备工作
加载kvm驱动，安装qemu-system-riscv64，libmpich，libopenblas，以ubuntu为例，执行：<br>

    sudo modprobe kvm
    sudo apt install qemu-system libmpich-dev libopenblas-dev

## 2、创建guest运行所需的rootfs
    ./guest_init.sh
## 3、运行测试脚本
测试vcpu性能开销<br>
    
    ./overhead.sh
    
测试虚拟机暂停和恢复运行对策正确性<br>
    
    ./pause_resume.sh
    
测试多虚拟机下资源分配的公平性<br>

    ./vcpu_overbooking.sh
    
多虚拟机下压力测试<br>

    ./test_stress.sh

运行qemu<br>

    ./qemu.sh
