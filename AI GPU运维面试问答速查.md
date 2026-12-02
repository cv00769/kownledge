# AI GPU 集群运维工程师 - 面试问答速查

> 本文档汇总 GPU 运维岗位高频面试题及标准答案。

---

## 一、GPU 基础概念

### Q1: nvidia-smi 显示的 CUDA 版本和实际 CUDA Toolkit 版本是什么关系？

**标准答案：**

```
nvidia-smi 显示的 CUDA Version 是 Driver 支持的最高 CUDA Runtime 版本，
不是已安装的 CUDA Toolkit 版本。

它们的关系：
1. NVIDIA Driver 是操作系统内核模块，决定能使用的最高 CUDA Runtime 版本
2. CUDA Toolkit 包含 nvcc 编译器和运行时库，编译期使用
3. CUDA Runtime 是应用程序运行时依赖

查看方式：
- nvidia-smi 左上角: Driver Version 和支持的 CUDA Version
- nvcc --version: 实际安装的 CUDA Toolkit 版本
- torch.version.cuda: PyTorch 使用的 CUDA Runtime 版本

兼容规则：
Driver Version >= CUDA Toolkit Version >= PyTorch 需要的 CUDA Version
```

### Q2: GPU 利用率和显存使用率是什么关系？

**标准答案：**

```
GPU 利用率和显存使用率是两个独立的指标：

GPU 利用率（GPU Utilization）：
- 表示 SM（Streaming Multiprocessor）计算单元的繁忙程度
- 100% 表示 GPU 在全力计算
- 很低可能表示：CPU 瓶颈、数据加载慢、IO 阻塞

显存使用率（Memory Utilization）：
- 表示 GPU 内存的占用情况
- 存放模型权重、激活值、KV Cache 等
- 100% 会导致 OOM

常见组合：
- 利用率高 + 显存高: 正常计算状态
- 利用率低 + 显存高: 模型已加载，等待请求
- 利用率高 + 显存低: 小 batch 训练
- 利用率低 + 显存低: GPU 空闲
```

### Q3: 什么是 Tensor Core？比 CUDA Core 快多少？

**标准答案：**

```
Tensor Core 是专门用于矩阵乘法累加运算的硬件单元。

A100 上的性能对比：
┌────────────────┬─────────────────────┐
│ 精度格式       │ 每 SM 每时钟周期      │
├────────────────┼─────────────────────┤
│ FP32 CUDA Core │ 64 FLOPs           │
│ FP16 Tensor    │ 512 FLOPs (8x)     │
│ TF32 Tensor    │ 1024 FLOPs (16x)  │
│ INT8 Tensor    │ 2048 FLOPs (32x)  │
└────────────────┴─────────────────────┘

整体 GPU 性能（A100）：
- FP32 CUDA Core: 19.5 TFLOPS
- FP16 Tensor Core: 312 TFLOPS (16倍)

Tensor Core 特别适合深度学习的矩阵运算，是 Transformer 模型训练和推理的关键加速硬件。
```

### Q4: 解释一下 CUDA 版本和驱动版本的关系？

**标准答案：**

```
三者的层次关系：

1. NVIDIA Driver (驱动)
   ↓ 支持
2. CUDA Runtime (运行时)
   ↓ 被调用
3. 应用程序 (PyTorch/TensorFlow)

重要规则：
- Driver 版本决定了能支持的最高 CUDA Runtime 版本
- 新驱动可以运行旧 CUDA Runtime 的程序
- 旧驱动无法运行需要新 CUDA Runtime 的程序

举例：
Driver 535 支持 CUDA 12.x 及以下
如果 PyTorch 12.1 编译，需要 Driver 535+
如果 PyTorch 11.8 编译，Driver 535 可以运行

升级建议：
- 生产环境: 先测试新版本兼容性
- 不要轻易升级 Driver
- 使用 GPU Operator 自动管理驱动版本
```

---

## 二、Kubernetes GPU 调度

### Q5: Kubernetes 如何把 GPU 给 Pod 使用？

**标准答案：**

```
完整的流程：

1. 安装 nvidia-gpu-operator（生产标准方案）
   - 部署 nvidia-driver-daemonset 安装驱动
   - 部署 nvidia-container-toolkit-daemonset 配置容器
   - 部署 nvidia-device-plugin 暴露 GPU 资源

2. device-plugin 将 GPU 暴露为 nvidia.com/gpu 资源
   - 每个 GPU 对应 1 个 nvidia.com/gpu
   - Kubelet 注册到 API Server

3. 用户请求 GPU 资源
   apiVersion: v1
   kind: Pod
   spec:
     containers:
     - resources:
         limits:
           nvidia.com/gpu: 1

4. 调度器将 Pod 调度到有 GPU 的节点

5. kubelet 调用 device-plugin 分配具体 GPU

6. nvidia-container-toolkit 注入 GPU 设备到容器
```

### Q6: GPU Operator 做了什么？

**标准答案：**

```
GPU Operator 是 NVIDIA 官方提供的 K8s GPU 管理解决方案，包含以下组件：

1. nvidia-driver-daemonset
   - 在每个 GPU 节点安装 NVIDIA 驱动
   - 自动管理驱动版本

2. nvidia-container-toolkit-daemonset
   - 配置容器 runtime 支持 GPU
   - 设置 nvidia-ctk runtime configure

3. nvidia-device-plugin-daemonset
   - 将 GPU 暴露为 K8s 可调度的资源
   - 支持 MIG 模式

4. nvidia-dcgm-exporter
   - 采集 GPU 指标
   - 暴露给 Prometheus

5. node-feature-discovery
   - 自动发现节点 GPU 特性
   - 添加节点标签

部署命令：
helm install nvidia/gpu-operator -n gpu-operator --create-namespace
```

### Q7: 什么是 Gang Scheduling？为什么需要？

**标准答案：**

```
Gang Scheduling 是所有相关 Pod 同时调度，要么全部成功，要么全部失败的调度策略。

为什么需要：
分布式训练场景（如 DeepSpeed、Megatron-LM）需要多个 GPU 同时工作：
- 4 卡训练需要 4 个 Worker Pod
- 如果只有 3 个 GPU 调度成功，训练无法进行
- 3 个 GPU 会一直等待，浪费资源

解决方案：Volcano 调度器
- 配置 minAvailable 字段
- 只有当所有 Pod 都能调度时，才开始调度

yaml 示例：
apiVersion: batch.volcano.sh/v1alpha1
kind: Job
spec:
  minAvailable: 4  # 至少 4 个 Pod 同时成功
  tasks:
  - replicas: 4
    name: worker
```

---

## 三、MIG 虚拟化

### Q8: MIG 原理和适用场景？

**标准答案：**

```
MIG (Multi-Instance GPU) 是 NVIDIA Ampere 架构引入的硬件级 GPU 分区技术。

原理：
- 将物理 GPU 按 SM（计算单元）和显存分成多个独立实例
- 每个实例有独立的内存子系统、计算单元
- 实例间相互隔离，互不影响

A100 80GB 分区方案：
- 7 × 1g.10gb: 7 个实例，每个 1 个 SM，10GB
- 3 × 2g.20gb: 3 个实例，每个 2 个 SM，20GB
- 1 × 4g.40gb: 1 个实例，4 个 SM，40GB

适用场景：
1. 多租户场景，每个租户一个 MIG 实例隔离
2. 小模型推理，充分利用大 GPU 资源
3. 开发测试，避免资源浪费
4. 推理服务，一个服务一个实例

限制：
- 目前只有 A100/A30/H100 支持
- 分区后不能动态调整
- 需要 K8s device-plugin 支持
```

### Q9: MIG 和 vGPU 有什么区别？

**标准答案：**

```
┌──────────────┬─────────────────┬─────────────────┐
│ 特性         │ MIG            │ vGPU           │
├──────────────┼─────────────────┼─────────────────┤
│ 技术层次      │ 硬件级分区      │ 软件虚拟化       │
│ 隔离程度      │ 完全隔离        │ 共享资源         │
│ 性能损失      │ 几乎无损耗      │ 10-20% 损耗     │
│ 灵活性        │ 固定分区方案    │ 可动态调整       │
│ 支持 GPU      │ A100/A30/H100  │ 所有数据中心 GPU │
│ 适用场景      │ 计算/推理       │ 虚拟桌面/图形    │
│ 供应商        │ 仅 NVIDIA       │ VMware/Citrix   │
└──────────────┴─────────────────┴─────────────────┘

选择建议：
- AI 训练/推理: 使用 MIG
- 虚拟桌面: 使用 vGPU
```

---

## 四、大模型部署 (vLLM)

### Q10: vLLM 的 Paged Attention 原理？

**标准答案：**

```
Paged Attention 是 vLLM 核心优化技术，灵感来自操作系统内存分页。

传统方式的问题：
- 每个请求预分配连续显存（最大序列长度）
- 例如 max_len=8192，即使只用到 100 个 Token
- 显存利用率低，大量浪费

Paged Attention 原理：
1. 将 KV Cache 分为固定大小的块（如 16 个 Token）
2. 块可以非连续存储在显存中
3. 块可以在不同请求间共享和复用
4. 通过块表（Block Table）追踪每个请求的块位置

优势：
- 显存利用率接近 100%
- 支持更大的并发请求数
- 支持前缀缓存（Prefix Caching）

举例：
Block 0: [Req1:0-15, Req2:0-15, Req3:0-15]
Block 1: [Req1:16-31, Req2:16-31]
```

### Q11: vLLM OOM 怎么排查优化？

**标准答案：**

```
OOM 原因分析：

1. max_model_len 过大
   - 模型上下文长度设置过长
   - 例如 LLaMA-2 支持 4096，但设置了 8192

2. gpu_memory_utilization 过高
   - 默认 0.9（90%）
   - 太高导致请求处理时空间不足

3. max_num_batched_tokens 过大
   - 单批次处理 Token 数过多

排查步骤：
1. 查看日志确认 OOM 发生位置
2. 检查 nvidia-smi 显存使用
3. 分析请求特征

优化方案：
1. 减小 max_model_len
   --max-model-len 2048

2. 减小 gpu_memory_utilization
   --gpu-memory-utilization 0.85

3. 限制并发请求数
   --max-num-batched-tokens 4096

4. 使用量化模型
   - INT8/INT4 量化减少显存占用

5. 增大 tensor_parallel_size
   - 多卡分摊显存
```

### Q12: vLLM 和 TGI 怎么选？

**标准答案：**

```
┌──────────────┬─────────────────┬─────────────────┐
│ 特性         │ vLLM           │ TGI             │
├──────────────┼─────────────────┼─────────────────┤
│ 吞吐量        │ 极高            │ 高              │
│ 延迟          │ 低              │ 较低            │
│ HuggingFace  │ 支持            │ 原生支持        │
│ 自定义模型    │ 需要适配        │ 支持更多         │
│ 生态          │ 活跃            │ 成熟稳定        │
│ 适合场景      │ 高并发推理      │ 灵活部署        │
└──────────────┴─────────────────┴─────────────────┘

选择建议：

选择 vLLM：
- 追求高吞吐量
- 高并发场景
- 生产环境大规模部署

选择 TGI：
- 需要 HuggingFace 原生支持
- 需要自定义推理逻辑
- 实验/研究场景
- 需要更多模型支持

实际生产中：
- 简单推理: vLLM
- 复杂推理: TGI
- 可以考虑两者结合使用
```

---

## 五、监控与故障排查

### Q13: DCGM 能监控哪些硬件故障？

**标准答案：**

```
DCGM (Data Center GPU Manager) 是专业 GPU 监控工具：

监控指标：
1. Xid 错误
   - GPU 计算过程中的错误
   - 代码 13: 计算错误
   - 代码 31: GPU 掉卡

2. ECC 错误
   - ECC (Error Correcting Code) 内存错误
   - 单比特错误: 可自动纠正
   - 双比特错误: 不可纠正，需更换 GPU

3. 温度监控
   - 超过 85°C: 降频
   - 超过 90°C: 可能关机保护

4. 功率监控
   - 超过功率墙: 降频

5. 时钟频率
   - 自动降频: 热节流或功率限制

6. NVLink/PCIe 状态
   - 链路断开或降级

7. 内存使用
   - 显存占用百分比

8. GPU 利用率
   - SM 计算单元使用情况
```

### Q14: GPU 利用率很低但延迟高是什么原因？

**标准答案：**

```
这种情况说明 GPU 在等待某些资源，不是计算瓶颈：

1. IO 瓶颈
   - 模型在从磁盘/网络加载
   - 请求数据还没到达
   排查: iostat 查看磁盘，tcpdump 查看网络

2. CPU 瓶颈
   - 数据预处理在 CPU
   - Python GIL 锁
   排查: top 查看 CPU 使用

3. 数据传输瓶颈
   - CPU-GPU 数据拷贝慢
   排查: nvidia-smi 查看 PCIe 带宽

4. 请求串行
   - 没有批处理
   - 单请求处理
   排查: 查看日志是否有批处理

5. 锁等待
   - 多线程访问共享资源
   排查: profiler 分析

6. 外部依赖
   - API 调用外部服务
   排查: 查看请求日志时间戳

定位方法：
使用 profiler（如 PyTorch Profiler）分析每个步骤耗时
```

### Q15: NCCL 报错排查思路？

**标准答案：**

```
NCCL (NVIDIA Collective Communications Library) 报错排查流程：

1. 开启调试日志
   export NCCL_DEBUG=INFO
   export NCCL_DEBUG_SUBSYS=ALL

2. 常见错误及解决方案：

   NCCL timeout:
   - 检查网络连通性: ping <节点IP>
   - 检查 IB/RoCE 状态: ibstat
   - 同步节点时间: ntpdate <ntp-server>

   NCCL invalid rank:
   - 检查 WORLD_SIZE 与实际 GPU 数
   - 检查 RANK/MASTER_ADDR 环境变量

   NCCL connection refused:
   - 检查防火墙: iptables -L
   - 检查端口是否开放

   NCCL broadcast error:
   - 检查 GPU 是否有故障
   - 重启相关进程

3. 带宽测试验证：
   # 编译 NCCL tests
   cd nccl && make build
   
   # 单机多卡测试
   ./build/tests/perf/cuda/all_reduce_perf -b 8 -e 256MB -f 2 -g 4

   # 多机测试
   ./build/tests/perf/cuda/all_reduce_perf -b 8 -e 256MB -f 2 -g 4 -h hostfile
```

### Q16: GPU 显存泄漏怎么定位？

**标准答案：**

```
GPU 显存泄漏：进程申请显存后未正确释放

排查步骤：

1. 观察显存使用趋势
   watch -n 1 nvidia-smi
   # 如果显存只涨不降，说明有泄漏

2. 定位问题进程
   nvidia-smi
   # 找到占用显存最高的进程
   
   # 逐个 kill 测试
   kill -9 <PID>
   nvidia-smi  # 观察显存是否释放

3. 常见泄漏场景：
   - PyTorch DataLoader 多次创建未关闭
   - 模型重复创建但没 del
   - 梯度累积未清理
   - 异常处理时未释放资源

4. 代码层面检查：
   # 使用 PyTorch 内存 API
   import torch
   torch.cuda.memory_summary(device=0)
   torch.cuda.empty_cache()

5. 常见修复：
   - 使用 with torch.no_grad(): 减少梯度占用
   - 及时 del 不需要的 tensor
   - 显式调用 torch.cuda.empty_cache()
   - 使用单例模式避免重复创建模型
```

### Q17: CUDA error 类报错通用排查思路？

**标准答案：**

```
CUDA 报错通用排查流程：

1. 查看具体错误码
   错误信息通常会显示：CUDA error: xxx means yyy
   搜索具体错误码含义

2. 检查驱动
   nvidia-smi
   systemctl status nvidia-driver
   # 确认驱动正常加载

3. 检查 CUDA 版本兼容性
   nvidia-smi | grep CUDA
   nvcc --version
   python -c "import torch; print(torch.version.cuda)"

4. 检查显存
   nvidia-smi
   # 确认有足够显存
   # 是否有其他进程占用

5. 检查权限
   ls -la /dev/nvidia*
   # 容器是否加了 --privileged 或 --cap-add=SYS_ADMIN

6. 查看 dmesg
   dmesg | grep -i nvidia
   dmesg | grep -i xid
   # 查找内核级错误

7. 常见错误：
   - no CUDA-capable device: 驱动问题或 GPU 不可见
   - out of memory: 显存不足
   - illegal memory access: 越界访问
   - initialization error: 初始化失败
```

---

## 六、综合问题

### Q18: 描述一下大模型推理服务的完整架构？

**标准答案：**

```
┌─────────────────────────────────────────────────────────────────┐
│                    LLM 推理服务架构                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                      │
│  请求入口                                                        │
│      ↓                                                           │
│  ┌──────────────┐                                               │
│  │  Load Balancer │  (多实例负载均衡)                            │
│  └──────┬───────┘                                               │
│         ↓                                                        │
│  ┌──────────────┐                                               │
│  │  API Gateway │  (认证、限流、日志)                            │
│  └──────┬───────┘                                               │
│         ↓                                                        │
│  ┌──────────────────────────────────────────┐                    │
│  │           推理服务集群                    │                    │
│  │  ┌─────────┐  ┌─────────┐  ┌─────────┐│                    │
│  │  │ vLLM 1  │  │ vLLM 2  │  │ vLLM 3  ││                    │
│  │  │ (GPU 0) │  │ (GPU 1) │  │ (GPU 2) ││                    │
│  │  └─────────┘  └─────────┘  └─────────┘│                    │
│  └──────────────────────────────────────────┘                    │
│         ↓                                                        │
│  ┌──────────────────────────────────────────┐                    │
│  │           监控告警层                      │                    │
│  │  Prometheus + Grafana + DCGM Exporter   │                    │
│  └──────────────────────────────────────────┘                    │
│                                                                      │
└─────────────────────────────────────────────────────────────────┘

关键组件：
1. 负载均衡: 分发请求到多个实例
2. API Gateway: 认证、限流、监控
3. 推理引擎: vLLM/TGI/TensorRT
4. 模型存储: 本地 SSD 或分布式存储
5. 监控: GPU 指标、请求延迟、吞吐量
```

### Q19: 如何设计一个高可用的 GPU 推理集群？

**标准答案：**

```
高可用 GPU 推理集群设计要点：

1. 冗余架构
   - 多副本部署，自动故障转移
   - 使用 K8s Deployment 管理副本数
   apiVersion: apps/v1
   kind: Deployment
   spec:
     replicas: 3
     strategy:
       type: RollingUpdate

2. 健康检查
   - livenessProbe: 检测进程存活
   - readinessProbe: 检测服务就绪
   resources:
     limits:
       nvidia.com/gpu: 1
     livenessProbe:
       exec:
         command: [curl, http://localhost:8000/health]
       initialDelaySeconds: 30
       periodSeconds: 10

3. 资源配额
   - 请求限流，避免过载
   - PodDisruptionBudget 确保最小副本数

4. 监控告警
   - DCGM 监控 GPU 健康
   - Prometheus 监控服务指标
   - 告警通知（钉钉/Slack）

5. 容量规划
   - 预留一定比例的空闲 GPU
   - 支持弹性扩缩容

6. 故障自愈
   - K8s 自动重启失败 Pod
   - 异常节点自动标记
```

### Q20: 如果让你负责一个新的大模型推理服务项目，你的第一步是什么？

**标准答案：**

```
第一步：需求分析和现状调研

1. 了解业务需求
   - 模型类型和大小
   - QPS 和延迟要求
   - 并发用户数
   - 可用性要求（SLA）

2. 评估现有资源
   - 现有 GPU 集群规模
   - 网络架构（是否有 RDMA）
   - 存储能力
   - K8s 集群状态

3. 制定方案
   - 选择推理框架（vLLM/TGI）
   - 评估 GPU 数量需求
   - 设计部署架构
   - 制定监控方案

4. POC 验证
   - 小规模部署测试
   - 性能基准测试
   - 压力测试

5. 输出文档
   - 架构设计文档
   - 容量规划文档
   - 部署手册
   - 运维手册
```

---

## 七、场景题

### Q21: 凌晨 2 点告警 GPU 温度超过 85°C，你怎么处理？

**标准答案：**

```
处理流程：

1. 确认告警（5 分钟内响应）
   - 查看 Grafana 确认告警真实
   - 检查是否误报

2. 紧急处理
   - 降低 GPU 负载
   kubectl scale deployment <name> --replicas=0
   - 或者将任务调度到其他节点

3. 排查原因
   - 检查机房空调/制冷系统
   - 检查 GPU 风扇状态
   nvidia-smi -q -l SUPPORTED_CLOCKS
   - 检查是否有异常进程
   nvidia-smi

4. 长期方案
   - 增加散热设备
   - 优化任务分布
   - 设置温度告警阈值

5. 复盘总结
   - 记录事件
   - 制定预防措施
```

### Q22: 模型推理延迟突然增加，如何定位问题？

**标准答案：**

```
排查步骤：

1. 确认问题范围
   - 单个请求慢还是所有请求都慢
   - 是延迟高还是吞吐量低

2. 分层排查
   ┌────────────────────────────────────┐
   │ 应用层: 模型推理耗时              │
   │ 排查: profiler、vLLM 日志         │
   ├────────────────────────────────────┤
   │ 框架层: 批处理、调度              │
   │ 排查: 请求队列长度、batch size     │
   ├────────────────────────────────────┤
   │ GPU 层: 算力、显存                │
   │ 排查: nvidia-smi、DCGM            │
   ├────────────────────────────────────┤
   │ 网络层: 请求到达、响应发出        │
   │ 排查: 延迟分布、带宽              │
   └────────────────────────────────────┘

3. 常见原因
   - GPU 显存不足导致频繁换页
   - 请求堆积，队列等待
   - 网络抖动
   - 依赖服务延迟

4. 工具
   - vLLM 日志: 查看处理时间
   - Prometheus: 查看请求队列
   - nvidia-smi: 查看 GPU 状态
```

---

*以上为高频面试题，建议结合实际项目经验准备答案。*
