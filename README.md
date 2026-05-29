# rv-virtbench --- RISC-V KVMTool 虚拟化性能测试套件

## 目录结构

`rv-virtbench/` 是**完全自包含**的独立目录，所有脚本和运行依赖都在其中。

```
rv-virtbench/
├── README.md                 # 本文件
├── common.sh                 # 公共库: 日志、依赖检查、lkvm 封装
├── config.sh                 # 可调参数集中管理
│
├── run_all.sh                # 主入口，一键运行所有测试
├── guest_init.sh             # [阶段0] 初始化所有客户机磁盘
├── overhead.sh               # [阶段1] KVM 性能开销测试
├── pause_resume.sh           # [阶段1] 客户机暂停/恢复测试
├── qemu.sh                   # [阶段1] QEMU+KVM 启动验证
├── vcpu_overbooking.sh       # [阶段2] VCPU 超售测试 (16 客户机)
├── test_stress.sh            # [阶段2] 并发压力测试 (HPL+7-Zip x16)
│
├── sandbox.sh                # 客户机内脚本: CoreMark 基准
├── sandbox_stress.sh         # 客户机内脚本: HPL + 7-Zip
├── pi_sandbox.sh             # 客户机内脚本: PI 计算 (暂停/恢复用)
│
├── lkvm-static               # KVMTool 静态链接 (11 MB)
├── coremark.exe              # CoreMark 基准 (3.4 MB, 静态链接)
├── Image                     # 客户机内核 (27 MB)
├── rootfs.img                # QEMU rootfs 磁盘镜像 (30 MB)
├── 7za                       # 7-Zip 基准 (1.6 MB, 静态链接)
│
└── linpack/
    ├── HPL.dat               # HPL 输入参数
    └── xhpl                  # HPL Linpack (40 MB, 完整静态链接)
```

---

## 前置条件

### 1. 系统命令
```
bc  nohup  sed  awk  md5sum  qemu-system-riscv64
```

### 2. 磁盘空间
每个客户机需要约 30--50 MB 磁盘镜像空间。16 个客户机约需 800 MB。

### 3. KVM 权限
```sh
ls -la /dev/kvm                # 检查权限
sudo chmod 666 /dev/kvm        # 如果权限不足
```

---

## 快速开始

```sh
cd rv-virtbench

# 完整套件 (初始化 + 轻量测试 + 重量测试)
./run_all.sh

# 跳过初始化 (已初始化过时)
SKIP_INIT=1 ./run_all.sh

# 只跑轻量测试 (跳过耗时的压力和超售)
SKIP_HEAVY=1 ./run_all.sh

# 最轻量 (跳过初始化+重量)
SKIP_INIT=1 SKIP_HEAVY=1 ./run_all.sh
```

---

## 逐个测试详解

### 0. guest_init.sh --- 初始化客户机磁盘

**功能**: 清理旧 lkvm 状态，为每个客户机名创建磁盘镜像。


**影响**: 会清空 `~/.lkvm/`，影响之前创建的客户机状态。

```sh
cd rv-virtbench
./guest_init.sh
```

**典型输出**:
```
[14:01:02] [INFO] Result directory: ./result
[14:01:02] [INFO] Cleaning lkvm state
[14:01:02] [INFO] Setting up guest images
[14:01:02] [INFO]   lkvm setup oneguest
[14:01:03] [INFO]   lkvm setup pause_resume
[14:01:03] [INFO]   lkvm setup test1
...
[14:01:20] [INFO]   lkvm setup test16
[14:01:20] [INFO] Guest initialisation complete
```

**创建的客户机名**: oneguest, pause_resume, test1, test2, ..., test16

**注意**: 如果只是重新运行测试（不修改客户机名列表），可跳过此步骤。

---

### 1. overhead.sh --- KVM 性能开销测试

**功能**: 分别在客户机和宿主机上运行 CoreMark，计算性能比值。

**通过标准**: 客户机 / 宿主机 >= 90% (可配)


```sh
cd rv-virtbench
./overhead.sh
```

**执行流程**:
1. 启动 1 个客户机 (`oneguest`)，在客户机内跑 CoreMark 3 次
2. 在宿主机上跑 CoreMark 3 次
3. 分别计算平均值，算出比值

**典型输出**:
```
[14:02:00] [INFO] Result directory: ./result
[14:02:00] [INFO] Overhead test (CoreMark, guest vs host)
[14:02:00] [INFO] Running CoreMark on single guest...
[14:02:45] [INFO] Running CoreMark on host...
[14:02:50] [INFO] Guest avg : 45678.123000
[14:02:50] [INFO] Host  avg : 47890.456000
[14:02:50] [INFO] Ratio     : 95.38%
[14:02:50] [PASS] Overhead within threshold (0.90 - 1.00)
```

**结果文件**: `result/oneguest.txt`, `result/host_coremark.txt`

**阈值调整**: 编辑 `config.sh` 中 `OVERHEAD_THRESHOLD` 变量 (默认 0.90)

**可能失败原因**:
- `/dev/kvm` 不可访问
- CoreMark 在客户机内崩溃：检查客户机内核 Image 与 CPU 匹配
- 结果 < 90%：KVM 性能损失偏大，检查内核 KVM 配置

---

### 2. pause_resume.sh --- 客户机暂停/恢复测试

**功能**: 启动客户机跑 PI 计算，中途暂停后恢复，验证计算一致性。

**通过标准**: 两次 PI 计算的 MD5 完全一致。


```sh
cd rv-virtbench
./pause_resume.sh
```

**执行流程**:
1. 启动客户机 `pause_resume`，运行 `pi_sandbox.sh` (计算 3000 位 PI 两次)
2. 睡眠 5 秒让客户机部分完成计算
3. 执行 `lkvm pause` 暂停客户机
4. 睡眠 5 秒
5. 执行 `lkvm resume` 恢复客户机
6. 等待客户机完成，比较两次 PI 的 MD5 值

**典型输出**:
```
[14:03:00] [INFO] Result directory: ./result
[14:03:00] [INFO] Pause / Resume test
[14:03:00] [INFO] Starting guest pause_resume...
[14:03:05] [INFO] Pausing guest...
[14:03:10] [INFO] Resuming guest...
[14:03:20] [INFO] Checksum 1: d41d8cd98f00b204e9800998ecf8427e
[14:03:20] [INFO] Checksum 2: d41d8cd98f00b204e9800998ecf8427e
[14:03:20] [PASS] Pause/resume test passed (checksums match)
```

**结果文件**: `result/pause_resume.txt`

**可能失败原因**:
- 两次 MD5 不一致：KVMTool 暂停/恢复机制有 bug
- 客户机超时：PI 计算时间超过预期

---

### 3. qemu.sh --- QEMU+KVM 启动验证

**功能**: 用 QEMU+KVM 启动 rootfs，检查是否达到预期状态标记。

**通过标准**: 客户机输出包含 `Correct operation validated`


```sh
cd rv-virtbench
./qemu.sh
```

**QEMU 参数** (可在 `config.sh` 中修改):

| 变量           | 默认值        | 说明               |
|----------------|---------------|--------------------|
| `QEMU_MEMORY`  | 4G            | 客户机内存          |
| `QEMU_SMP`     | 4             | 客户机 CPU 核数     |
| `QEMU_IMAGE`   | ./rootfs.img  | rootfs 路径         |

**典型输出**:
```
[14:04:00] [INFO] Result directory: ./result
[14:04:00] [INFO] QEMU+KVM boot test
[14:04:00] [INFO] Booting guest via QEMU...
[14:04:45] [PASS] QEMU+KVM boot test passed
```

**结果文件**: `result/qemu.txt`

**可能失败原因**:
- rootfs.img 缺失
- CPU 不支持 `-cpu host`：尝试 `-cpu rv64`
- KVM 不可用

---

### 4. vcpu_overbooking.sh --- VCPU 超售测试

**功能**: 先跑 1 个客户机作为基准，再同时跑 16 个客户机，输出每客户机相对基准的性能百分比。

**通过标准**: 虚拟化下资源调度合理,各guest CoreMark分数接近


```sh
cd rv-virtbench
./vcpu_overbooking.sh
```

**执行流程**:
1. 启动 1 个客户机 (`oneguest`)，跑 CoreMark 3 次
2. 同时启动 16 个客户机 (`test1` .. `test16`)，每个跑 CoreMark 3 次
3. 分别计算每个客户机的 CoreMark 平均值
4. 输出每客户机相对基准的百分比

**典型输出**:
```
[14:05:00] [INFO] Result directory: ./result
[14:05:00] [INFO] VCPU overbooking test (CoreMark, up to 16 guests)
[14:05:00] [INFO] Running single-guest baseline...
[14:05:30] [INFO] Starting 16 concurrent guests...
[14:06:30] [INFO] Baseline (1 guest): 45678.123000
[14:06:30] [INFO] Guest1  score: 43987.456000  (96.30% of baseline)
[14:06:30] [INFO] Guest2  score: 44102.789000  (96.55% of baseline)
...
[14:06:30] [INFO] Guest16 score: 43850.111000  (96.00% of baseline)
[14:06:30] [PASS] VCPU overbooking test complete
```

**结果文件**: `result/oneguest.txt`, `result/guest1.txt` .. `result/guest16.txt`

**调优参数** (在 `config.sh` 中): `MAX_GUESTS=16`

**注意事项**:
- 8 核物理机跑 16 个客户机 = 2 倍超售，单客户机性能预期为基础值的 45--55%
- 性能下降是物理核共享的预期行为，不视为测试失败

---

### 5. test_stress.sh --- 并发压力测试

**功能**: 同时运行 16 个客户机，每个执行 HPL (Linpack 浮点密集) + 7-Zip (整数密集)。

**通过标准**: 每个客户机日志必须同时满足:
1. 包含 `1 tests completed and passed residual checks` (HPL 通过)
2. 包含 `Tot:` (7-Zip 输出了总分)
3. 包含 `Info: KVM session ended normally` (客户机正常退出)


```sh
cd rv-virtbench
./test_stress.sh
```

**执行流程**:
1. 同时启动 16 个客户机，每客户机分配 300 MB 内存
2. 客户机内依次执行 HPL Linpack 和 7-Zip 基准
3. 校验每个客户机的 HPL 残差检查是否通过

**典型输出 (全部通过)**:
```
[14:07:00] [INFO] Result directory: ./result
[14:07:00] [INFO] Concurrent guest stress test (HPL + 7-Zip, 16 guests)
[14:07:00] [INFO] Starting 16 concurrent stress guests...
[14:25:00] [PASS] Guest1  stress test passed
[14:25:00] [PASS] Guest2  stress test passed
...
[14:25:00] [PASS] Guest16 stress test passed
[14:25:00] [PASS] All guests passed the stress test
```

**典型输出 (部分失败)**:
```
[14:20:00] [PASS] Guest1  stress test passed
[14:20:00] [PASS] Guest2  stress test passed
[14:20:00] [FAIL] Guest7  stress test failed
[14:20:00] [ERROR] 1 guest(s) failed the stress test
```

**结果文件**: `result/stress_guest1.txt` .. `result/stress_guest16.txt`

**调优参数** (在 `config.sh` 中):

| 变量            | 默认值 | 说明                                    |
|-----------------|--------|-----------------------------------------|
| `MAX_GUESTS`    | 16     | 并发客户机数量                           |
| `STRESS_MEMORY` | 300    | 每客户机内存 (MB)。影响 HPL 矩阵大小     |

**可能失败原因**:
- 宿主机内存不足 (16 x 300 MB = 4.8 GB + 宿主机开销)
  → 减少 `STRESS_MEMORY` 或 `MAX_GUESTS`
- HPL 矩阵过大导致超时
  → 减小 `linpack/HPL.dat` 中的 `N` 值
- 某客户机被 OOM Killer 杀掉
  → 增大 `STRESS_MEMORY` 或减少 `MAX_GUESTS`

---

## 自定义配置

编辑 `config.sh` 修改以下参数:

| 变量                 | 默认值        | 说明                           |
|----------------------|---------------|--------------------------------|
| `MAX_GUESTS`         | 16            | 并发客户机最大数量              |
| `OVERHEAD_THRESHOLD` | 0.90          | 性能开销通过阈值 (90%)          |
| `STRESS_MEMORY`      | 300           | 压力测试每客户机内存 (MB)       |
| `PI_SCALE`           | 3000          | PI 计算精度 (位数)              |
| `QEMU_MEMORY`        | 4G            | QEMU 客户机内存                 |
| `QEMU_SMP`           | 4             | QEMU 客户机 CPU 核数            |
| `QEMU_IMAGE`         | ./rootfs.img  | QEMU rootfs 路径                |

**运行时覆盖示例**:
```sh
# 只用 4 个客户机、每客户机 200MB 内存跑压力测试
MAX_GUESTS=4 STRESS_MEMORY=200 ./test_stress.sh

# 低配置机器: 减少客户机数但保持每客户机内存
MAX_GUESTS=4 STRESS_MEMORY=512 ./test_stress.sh

# 调整开销阈值到 85%
OVERHEAD_THRESHOLD=0.85 ./overhead.sh
```

---

## 输出结果

结果文件写入**运行脚本时的当前目录**下的 `result/` 目录:

```sh
# 从 rv-virtbench/ 目录运行
cd rv-virtbench
./overhead.sh               # 结果 → ./result/oneguest.txt

# 从其他目录运行
cd /tmp
/path/to/rv-virtbench/overhead.sh   # 结果 → /tmp/result/oneguest.txt
```

结果目录结构:
```
result/
├── oneguest.txt                    # overhead / vcpu_overbooking 基准
├── host_coremark.txt               # 宿主机 CoreMark 结果
├── pause_resume.txt                # 暂停/恢复 PI 校验结果
├── qemu.txt                        # QEMU 启动日志
├── guest1.txt .. guest16.txt       # 各客户机 CoreMark 结果
└── stress_guest1.txt .. stress_guest16.txt  # 各客户机压力测试日志
```

**手动分析示例**:
```sh
# 查看某客户机 CoreMark 成绩
grep CoreMark result/oneguest.txt

# 批量检查压力测试 HPL 是否全部通过
grep 'tests completed' result/stress_guest*.txt

# 查看 QEMU 启动完整日志
less result/qemu.txt

# 统计未正常结束的客户机
grep -L 'KVM session ended' result/stress_guest*.txt
```

---

## 故障排查

### 1. 所有测试失败: KVM 权限
```sh
ls -la /dev/kvm
# crw------- 1 root root ...
sudo chmod 666 /dev/kvm
```

### 2. 客户机启动失败: lkvm 状态损坏
```sh
rm -rf ~/.lkvm/*
./guest_init.sh
```

### 3. 内存不足 (OOM)
```sh
# 减少并发数
MAX_GUESTS=4 STRESS_MEMORY=200 ./test_stress.sh

# 或减少超售测试客户机数
MAX_GUESTS=4 ./vcpu_overbooking.sh
```

### 4. 查看完整客户机日志
测试脚本只输出摘要。完整客户机输出在 `result/*.txt`:
```sh
cat result/stress_guest7.txt        # 查看客户机日志
less result/qemu.txt                # 查看 QEMU 引导过程
```

### 5. 调试单个脚本
```sh
# 用 -x 查看每条命令的执行
sh -x ./test_stress.sh

# 只跑单项
./overhead.sh
```

### 6. 清理并重来
```sh
rm -rf result/*.txt
rm -rf ~/.lkvm/*
./guest_init.sh
./run_all.sh
```

---

## 脚本间关系图

```
run_all.sh
  |
  +--[阶段0] guest_init.sh          # 初始化磁盘 (一次性)
  |
  +--[阶段1: 轻量测试]
  |     overhead.sh                 # 客户机 vs 宿主机 CoreMark
  |     pause_resume.sh             # 暂停/恢复的 PI 一致性
  |     qemu.sh                     # QEMU+KVM 启动
  |
  +--[阶段2: 重量测试]
        vcpu_overbooking.sh         # 多客户机并发 CoreMark
        test_stress.sh              # 多客户机并发 HPL+7-Zip

客户机内脚本 (由 lkvm 调用):
  sandbox.sh           <-- overhead.sh, vcpu_overbooking.sh
  pi_sandbox.sh        <-- pause_resume.sh
  sandbox_stress.sh    <-- test_stress.sh
```
