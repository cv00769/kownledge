# GPU 全栈运维学习路径

本指南帮助你系统学习 GPU 全栈运维技能，从基础到进阶，最终达到高级运维工程师水平。

---

## 学习路径概览

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GPU 运维学习路径                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  阶段一：基础入门        阶段二：监控运维       阶段三：高级调优      │
│  (1-2 周)              (2-3 周)              (2-4 周)              │
│  ┌─────────┐          ┌─────────┐          ┌─────────┐           │
│  │ GPU 基础│          │ DCGM    │          │ 性能    │           │
│  │ 架构    │          │ 监控    │          │ 调优    │           │
│  └────┬────┘          └────┬────┘          └────┬────┘           │
│       │                    │                    │                   │
│       ▼                    ▼                    ▼                   │
│  ┌─────────┐          ┌─────────┐          ┌─────────┐           │
│  │ CUDA    │          │Prometheus│          │ 分布式  │           │
│  │ 编程    │          │+Grafana │          │ 训练    │           │
│  └────┬────┘          └────┬────┘          └────┬────┘           │
│       │                    │                    │                   │
│       └────────┬───────────┴─────────────────────┘                   │
│                ▼                                                     │
│         ┌─────────┐                                                │
│         │ Kubernetes│                                               │
│         │ GPU 调度 │                                                │
│         └────┬────┘                                                │
│              │                                                      │
│              ▼                                                      │
│         ┌─────────┐                                                │
│         │ 故障    │                                                │
│         │ 诊断    │                                                │
│         └─────────┘                                                │
│                                                                      │
│  阶段四：生产实战        阶段五：专项深入                            │
│  (4-8 周)              (持续学习)                                   │
│  ┌─────────┐          ┌─────────┐                                   │
│  │ 大规模  │          │ 国产 GPU│                                   │
│  │ 集群运维│          │ 异构运维│                                   │
│  └─────────┘          └─────────┘                                   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 阶段一：GPU 基础入门 (1-2 周)

### 目标
- 理解 GPU 架构与 CPU 的区别
- 掌握 nvidia-smi 常用命令
- 了解 CUDA 编程模型（可选）

### 学习内容

#### 1.1 GPU 硬件基础

**必读内容：**
- [GPU 全栈运维指南.md - 第 1 章 GPU 基础知识](../GPU 全栈运维指南.md#1-gpu-基础知识)
- [GPU 全栈运维指南.md - 第 2 章 NVIDIA GPU 架构](../GPU 全栈运维指南.md#2-nvidia-gpu-架构)

**实践任务：**
```bash
# 1. 查看当前 GPU 信息
nvidia-smi

# 2. 查询详细配置
nvidia-smi -q

# 3. 实时监控
nvidia-smi dmon -s umt

# 4. 监控特定 GPU
nvidia-smi -l 1 -g 0

# 5. 查看 GPU 拓扑
nvidia-smi topo -m

# 6. 查看 NVLink 状态
nvidia-smi nvlink -s
```

#### 1.2 GPU 型号与选型

| 应用场景 | 推荐 GPU | 显存需求 | 说明 |
|----------|----------|----------|------|
| 开发测试 | RTX 4090 / A6000 | 24-48GB | 性价比高 |
| 小规模训练 | A100 40GB | 40GB | 主流选择 |
| 大模型训练 | A100 80GB / H100 | 80GB+ | 高端配置 |
| 推理部署 | L40 / A10 | 24-48GB | 推理优化 |

### 阶段一自测

- [ ] 能说出 GPU 与 CPU 的主要区别
- [ ] 能解释 SM、CUDA Core、Tensor Core 的概念
- [ ] 熟练使用 nvidia-smi 查看 GPU 状态
- [ ] 了解主流 GPU 型号的定位和特点

---

## 阶段二：监控体系建设 (2-3 周)

### 目标
- 掌握 DCGM 监控工具
- 搭建 Prometheus + Grafana 监控平台
- 理解 GPU 关键指标和告警规则

### 学习内容

#### 2.1 DCGM 监控

**必读内容：**
- [GPU 全栈运维指南.md - 第 3 章 DCGM 监控体系](../GPU 全栈运维指南.md#3-dcgm-监控体系)

**实践任务：**

```bash
# 1. 安装 DCGM（如果没有权限，跳过此步骤）
# sudo apt-get install datacenter-gpu-manager

# 2. 使用 Docker 运行 DCGM Exporter
docker run -d --gpus all \
    --rm -p 9400:9400 \
    -n dcgm-exporter \
    nvcr.io/nvidia/k8s/dcgm-exporter:3.3.0-3.1.1-ubuntu22.04

# 3. 验证指标端点
curl localhost:9400/metrics

# 4. 查看关键指标
# DCGM_FI_DEV_GPU_UTIL      - GPU 利用率
# DCGM_FI_DEV_FB_USED       - 显存使用
# DCGM_FI_DEV_GPU_TEMP      - GPU 温度
# DCGM_FI_DEV_POWER_USAGE   - 功率使用
# DCGM_FI_DEV_XID_ERRORS    - Xid 错误
```

#### 2.2 Prometheus + Grafana 集成

**部署架构：**
```
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  dcgm-exporter :9400 ──→ Prometheus :9090 ──→ Grafana :3000│
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

**docker-compose.yml：**
```yaml
version: '3.8'
services:
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'

  grafana:
    image: grafana/grafana:latest
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    volumes:
      - grafana_data:/var/lib/grafana

volumes:
  grafana_data:
```

#### 2.3 告警规则配置

**关键告警：**
- GPU 温度 > 85°C
- GPU 利用率 < 30%（持续 10 分钟）
- 显存使用 > 95%
- Xid 错误非零
- ECC 双比特错误

### 阶段二自测

- [ ] 能部署 DCGM Exporter
- [ ] 能配置 Prometheus 抓取 GPU 指标
- [ ] 能创建 Grafana Dashboard
- [ ] 能配置关键告警规则

---

## 阶段三：Kubernetes GPU 调度 (2-3 周)

### 目标
- 掌握 Kubernetes GPU 调度配置
- 理解 GPU Operator 工作原理
- 能配置 GPU 亲和性和配额

### 学习内容

#### 3.1 GPU Operator 部署

**必读内容：**
- [GPU 全栈运维指南.md - 第 5 章 Kubernetes GPU 调度](../GPU 全栈运维指南.md#5-kubernetes-gpu-调度)

**实践任务：**

```bash
# 1. 添加 NVIDIA Helm 仓库
helm repo add nvidia https://helm.ngc.nvidia.com/nvidia
helm repo update

# 2. 安装 GPU Operator
helm install nvidia/gpu-operator \
    --namespace gpu-operator \
    --create-namespace

# 3. 验证安装
kubectl get pods -n gpu-operator

# 4. 检查节点 GPU 标签
kubectl get nodes -l nvidia.com/gpu

# 5. 运行测试 Pod
kubectl run gpu-test --restart=Never \
    --image=nvidia/cuda:11.8.0-base-ubuntu22.04 \
    -- nvidia-smi
kubectl logs gpu-test
```

#### 3.2 GPU 调度配置

```yaml
# GPU 基础请求
apiVersion: v1
kind: Pod
metadata:
  name: gpu-pod
spec:
  containers:
    - name: gpu
      image: pytorch/pytorch:2.0.1-cuda11.7
      resources:
        limits:
          nvidia.com/gpu: 1

# 指定 GPU 型号
spec:
  nodeSelector:
    nvidia.com/gpu.product: NVIDIA-A100-SXM4-80GB
```

#### 3.3 Volcano 调度（高级）

```bash
# 安装 Volcano
kubectl apply -f https://raw.githubusercontent.com/volcano-sh/volcano/master/installer/volcano-development.yaml

# 创建 Gang Scheduling Job
# 参考: GPU 全栈运维指南.md 5.4 节
```

### 阶段三自测

- [ ] 能部署 GPU Operator
- [ ] 能在 Kubernetes 中调度 GPU Pod
- [ ] 能配置 GPU 亲和性
- [ ] 理解 Volcano Gang Scheduling

---

## 阶段四：虚拟化技术 (1-2 周)

### 目标
- 理解 MIG 原理和配置
- 了解 vGPU 技术
- 能配置 GPU 分区

### 学习内容

**必读内容：**
- [GPU 全栈运维指南.md - 第 4 章 GPU 虚拟化技术](../GPU 全栈运维指南.md#4-gpu-虚拟化技术)

### 阶段四自测

- [ ] 理解 MIG 与 vGPU 的区别
- [ ] 能配置 A100 MIG 分区
- [ ] 能在 Kubernetes 中使用 MIG

---

## 阶段五：分布式训练通信 (2-3 周)

### 目标
- 理解 NCCL 集合通信原理
- 掌握多机多卡配置
- 能排查通信故障

### 学习内容

#### 5.1 NCCL 基础

**必读内容：**
- [GPU 全栈运维指南.md - 6.2 NCCL 分布式通信](../GPU 全栈运维指南.md#62-nccl-分布式通信)

```bash
# NCCL 测试
# 1. 单机多卡测试
./build/all_reduce_perf -b 8 -e 256MB -f 2 -g 4

# 2. 多机测试（需要配置 hostfile）
# hostfile 内容：
# 192.168.1.10 slots=4
# 192.168.1.11 slots=4

# 3. 环境变量
export NCCL_DEBUG=INFO
export NCCL_IB_DISABLE=0
```

#### 5.2 DeepSpeed / FSDP

**必读内容：**
- [GPU 全栈运维指南.md - 6.3 DeepSpeed / 6.4 FSDP](../GPU 全栈运维指南.md#6-多机多卡分布式训练)

### 阶段五自测

- [ ] 能解释 AllReduce、AllGather、Broadcast
- [ ] 能配置 NCCL 通信
- [ ] 能运行分布式训练任务

---

## 阶段六：故障诊断 (2-3 周)

### 目标
- 能诊断常见 GPU 故障
- 掌握 Xid 错误分析
- 能处理 OOM 和通信超时

### 学习内容

**必读内容：**
- [GPU 全栈运维指南.md - 第 7 章 GPU 故障诊断](../GPU 全栈运维指南.md#7-gpu-故障诊断)

### 故障诊断速查表

| 故障现象 | 可能原因 | 排查命令 | 解决方案 |
|----------|----------|----------|----------|
| GPU 不可见 | 驱动未加载 | `nvidia-smi` | 重装驱动 |
| Xid 13 | 计算错误 | `dmesg \| grep nvidia` | 重启 GPU |
| OOM | 显存不足 | `nvidia-smi` | 减小 batch size |
| NCCL 超时 | 网络问题 | `ibstat` | 检查网络连接 |
| 温度过高 | 散热不良 | `nvidia-smi -q -l` | 检查风扇/空调 |

### 阶段六自测

- [ ] 能分析 Xid 错误码含义
- [ ] 能处理 GPU OOM
- [ ] 能排查 NCCL 通信故障
- [ ] 能编写自动化健康检查脚本

---

## 阶段七：国产 GPU 运维 (1-2 周)

### 目标
- 了解昇腾 NPU 基本运维
- 了解昆仑芯基本运维
- 掌握国产 GPU 监控方法

### 学习内容

**必读内容：**
- [GPU 全栈运维指南.md - 第 8 章 国产 GPU 运维](../GPU 全栈运维指南.md#8-国产-gpu-运维)

### 阶段七自测

- [ ] 能使用 npu-smi 命令
- [ ] 理解昇腾与 CUDA 的差异
- [ ] 了解国产 GPU 与 NVIDIA GPU 的运维差异

---

## 实战项目

### 项目一：搭建 AI 推理平台

**目标：** 在 Kubernetes 上部署 vLLM 推理服务

**要求：**
1. 部署 GPU Operator
2. 部署 vLLM 推理服务
3. 配置 DCGM 监控
4. 配置 Prometheus + Grafana
5. 配置告警规则

**参考文档：**
- [LLM 大模型监控指南.md](../../LLM%20大模型监控指南.md)

### 项目二：搭建分布式训练集群

**目标：** 配置 4 机 16 卡分布式训练环境

**要求：**
1. 配置 InfiniBand/RoCE 网络
2. 配置 NCCL 通信
3. 部署 Kubernetes + Volcano
4. 运行 DeepSpeed 训练任务
5. 验证训练性能

### 项目三：GPU 集群容量规划

**目标：** 制定 GPU 集群容量规划方案

**要求：**
1. 统计当前 GPU 利用率
2. 分析资源瓶颈
3. 制定扩缩容方案
4. 设计成本优化策略

---

## 面试高频考点

### GPU 运维面试题

#### 1. GPU 基础
```
Q: GPU 和 CPU 的区别是什么？
A: CPU 核心少但频率高，适合复杂逻辑；GPU 核心多但频率低，适合并行计算。
   GPU 的并行结构特别适合深度学习的矩阵运算。

Q: 什么是 Tensor Core？它比 CUDA Core 快多少？
A: Tensor Core 是专门用于矩阵乘法的硬件单元。A100 上 TF32 比 FP32 CUDA Core 快 8 倍。
```

#### 2. 监控运维
```
Q: 如何监控 GPU 集群？
A: 使用 DCGM 采集指标，通过 Prometheus 存储，Grafana 可视化，
   配置告警规则实现主动告警。

Q: GPU 温度过高怎么处理？
A: 1) 检查散热系统（风扇、空调）
   2) 降低功率墙
   3) 限制任务数量
   4) 检查机房环境
```

#### 3. 故障排查
```
Q: GPU OOM 怎么处理？
A: 1) 减小 batch size
   2) 使用混合精度训练
   3) 启用梯度累积
   4) 检查显存泄漏

Q: NCCL 超时如何排查？
A: 1) 检查网络连通性
   2) 检查 NCCL 配置
   3) 验证 IB/RoCE 状态
   4) 检查防火墙设置
```

#### 4. Kubernetes GPU 调度
```
Q: Kubernetes 如何调度 GPU？
A: 通过 nvidia-device-plugin 将 GPU 暴露为资源，
   调度器根据请求的 nvidia.com/gpu 数量进行调度。

Q: 什么是 Gang Scheduling？
A: 所有相关 Pod 同时调度，要么全部成功要么全部失败。
   用于分布式训练，避免部分 GPU 空闲等待。
```

---

## 学习资源推荐

### 官方文档
- [NVIDIA DCGM 文档](https://docs.nvidia.com/datacenter/dcgm/)
- [NVIDIA GPU Operator](https://docs.nvidia.com/datacenter/kubernetes/gpu-operator/)
- [NCCL 文档](https://docs.nvidia.com/deeplearning/nccl/)
- [PyTorch FSDP 文档](https://pytorch.org/tutorials/intermediate/FSDP_tutorial.html)

### 书籍
- 《大规模深度学习系统》
- 《CUDA 编程：基础与实践》
- 《Kubernetes 权威指南》

### 在线课程
- NVIDIA Deep Learning Institute
- Coursera: GPU Computing
- Udacity: High Performance Computing

### 社区
- NVIDIA Developer Forums
- Kubernetes Slack #sig-scheduling
- GitHub: nvidia/k8s-dra-driver

---

## 学习进度追踪

| 阶段 | 主题 | 开始日期 | 完成日期 | 状态 |
|------|------|----------|----------|------|
| 一 | GPU 基础入门 | - | - | [ ] |
| 二 | 监控体系建设 | - | - | [ ] |
| 三 | Kubernetes GPU 调度 | - | - | [ ] |
| 四 | 虚拟化技术 | - | - | [ ] |
| 五 | 分布式训练通信 | - | - | [ ] |
| 六 | 故障诊断 | - | - | [ ] |
| 七 | 国产 GPU 运维 | - | - | [ ] |

---

## 联系方式

如有学习问题，可通过以下方式交流：
- 技术文档：参考 `GPU 全栈运维指南.md`
- 实战项目：参考 `LLM 大模型监控指南.md`
