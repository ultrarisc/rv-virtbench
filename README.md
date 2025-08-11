# Introduction
`rv-virtbench` aims to verify the correctness of fundamental RISC-V system virtualization software stack (hypervisor, device emulation) and hardware implementation (Hypervisor Extension) and measure virtualization overhead of hypervisor primitives.
* Currently, only Type-2 kvm hypervisor is supported. Tests include starting/pausing/resuimg VMs, vCPU overbooking, scheduling fairness and live migration
* Overhead tests include basic compute-intensive programs
* Host Linux is required to have a kernel of 6.1 LTS/6.6 LTS/6.12 LTS (kvm is firstly supported from 5.18)
* Tested on Ubuntu 24.04 and Debian 13 host OS
* Supported hardware platforms: 1. UR-DP1000 evaluation board (EVB) 2. QEMU (emulated)

Below shows the technical roadmap of this benchmark:
* v1.0 (2025Q3 planned) releases kvmtool-based VM starting/pausing/resuming, vCPU overbooking as well as qemu-kvm-based live migration tests. Also, a kcov-based (host kernel) script measures the code coverage for the kvm module while executing all tests. Overhead tests include basic compute-intensive benchmarks (7zip, coremark, linpack)
* v1.1 plans to include overhead measurement for two-stage translation
* v1.2 plans to include tests for `perf kvm events`.

The benchmark is written in shell, with most utility (like kvmtool) statically linked, to minimize environmental dependency and be runnable in a busybox-based host rootfs for early stage chip bringup or verification.

# Scripts and Files
```
    guest_init.sh: prepare the rootfs for guests  
    overhead.sh: measure virtualization overheads  
    pause_resume.sh: validate VM pausing and resuming with kvmtool
    vcpu_overbooking.sh: create many guests to overbook phyiscal CPUs and test the scheduling fairness  
    pi_sandbox.sh: guest script, used by pause_resume.sh  
    sandbox.sh: guest script, used by benchmark.sh and vcpu_overbooking.sh
    sandbox_stress.sh: guest script, used by test_stress.sh
    test_stress.sh: stress an SMP guest
    qemu.sh：create a VM with qemu+kvm and run coremark
    coremark.exe，linpack，7za：guest test programs 
    Image: Linux Image needed by the guest
    rootfs.img: a slim rootfs for qemu guests
```
# Get started
* host preparation: modprobe kvm and install qemu-system-riscv64, libmpich and libopenblas. For instance, in an apt environment:
```bash
sudo modprobe kvm
sudo apt install qemu-system libmpich-dev libopenblas-dev
```
* create rootfs for guests `./guest_init.sh`
* run tests: 
  * 测试vcpu性能开销 `./overhead.sh`
  * 测试虚拟机暂停和恢复运行对策正确性 `./pause_resume.sh`
  * 测试多虚拟机下资源分配的公平性 `./vcpu_overbooking.sh`
  * 多虚拟机下压力测试 `./test_stress.sh`
  * 运行qemu `./qemu.sh`

# Configuration

# Example Result (on UR-DP1000 EVB)

