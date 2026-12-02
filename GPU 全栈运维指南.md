# GPU 全栈运维指南

本文档涵盖 GPU 运维的完整技术栈，包括硬件监控、虚拟化、分布式通信、故障诊断等内容。

---

## 目录

- [1. GPU 基础知识](#1-gpu-基础知识)
- [2. NVIDIA GPU 架构](#2-nvidia-gpu-架构)
- [3. DCGM 监控体系](#3-dcgm-监控体系)
- [4. GPU 虚拟化技术](#4-gpu-虚拟化技术)
- [5. Kubernetes GPU 调度](#5-kubernetes-gpu-调度)
- [6. 多机多卡分布式训练](#6-多机多卡分布式训练)
- [7. GPU 故障诊断](#7-gpu-故障诊断)
- [8. 国产 GPU 运维](#8-国产-gpu-运维)

---

## 1. GPU 基础知识

### 1.1 GPU vs CPU 架构对比

```
┌─────────────────────────────────────────────────────────────────────┐
│                        CPU vs GPU 架构对比                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  CPU（少量强大核心）              GPU（大量弱小核心）                     │
│  ┌─────────────────────┐        ┌─────────────────────────────┐   │
│  │  ┌───┐ ┌───┐ ┌───┐ │        │  ┌───┐┌───┐┌───┐┌───┐┌───┐ │   │
│  │  │Core││Core││Core│ │        │  │Core││Core││Core││Core│...│   │
│  │  └───┘ └───┘ └───┘ │        │  └───┘└───┘└───┘└───┘└───┘ │   │
│  │      ▲     ▲     ▲   │        │  ┌───┐┌───┐┌───┐┌───┐┌───┐ │   │
│  │      │     │     │   │        │  │Core││Core││Core││Core│...│   │
│  │  ┌───┴─────┴───┐   │        │  └───┘└───┘└───┘└───┘└───┘ │   │
│  │  │   Cache     │   │        │  ┌───┐┌───┐┌───┐┌───┐┌───┐ │   │
│  │  │   Control   │   │        │  │Core││Core││Core││Core│...│   │
│  │  └─────────────┘   │        │  └───┘└───┘└───┘└───┘└───┘ │   │
│  └─────────────────────┘        │        Compute Units         │   │
│                                  └─────────────────────────────┘   │
│                                                                      │
│  特点:                                                               │
│  • 少量复杂运算单元        • 大量简单并行运算单元                       │
│  • 低延迟                  • 高吞吐量                                │
│  • 擅长分支预测            • 擅长矩阵运算                            │
│  • 通用计算                • 专用深度学习                            │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 1.2 深度学习计算特点

```
┌─────────────────────────────────────────────────────────────────────┐
│                      深度学习计算特点                                  │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  矩阵乘法 (GEMM) - 最常见操作                                         │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │   W (权重)          Input          Output                    │   │
│  │  ┌─────┐          ┌─────┐       ┌─────┐                   │   │
│  │  │ n×m │    ×     │ m×k │   =   │ n×k │                   │   │
│  │  └─────┘          └─────┘       └─────┘                   │   │
│  │                                                              │   │
│  │   例: 4096×4096 × 4096×N = 4096×N                         │   │
│  │       需要万亿次浮点运算，CPU 无法承受                        │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  Transformer 计算瓶颈:                                                │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  Attention 计算: O(n²) 序列长度                             │   │
│  │  • 每个 Token 需要与所有 Token 计算相关性                    │   │
│  │  • 长序列时计算量爆炸式增长                                  │   │
│  │                                                              │   │
│  │  LLM 推理瓶颈:                                               │   │
│  │  • Prefill 阶段: 首次生成，并行处理大量输入 Token            │   │
│  │  • Decode 阶段: 自回归生成，逐 Token 输出                    │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 1.3 GPU 关键术语

| 术语 | 说明 | 示例 |
|------|------|------|
| **SM (Streaming Multiprocessor)** | GPU 基本计算单元 | A100 有 108 个 SM |
| **CUDA Core** | NVIDIA GPU 中的基本执行单元 | V100 有 6400 个 CUDA Core |
| **Tensor Core** | 专门用于矩阵运算的核心 | A100 有 432 个 Tensor Core |
| **VRAM** | 视频内存，GPU 专用内存 | A100 80GB HBM2e |
| **PCIe/NVLink** | GPU 互联带宽 | NVLink 600GB/s vs PCIe 64GB/s |
| **HBM** | 高带宽内存 | HBM2e 带宽 2TB/s |
| **SXM/PCIe** | GPU 卡物理形态 | SXM 用于 DGX，PCIe 用于普通服务器 |

### 1.4 主流 GPU 型号对比

| 型号 | 架构 | CUDA Core | Tensor Core | 显存 | 带宽 | TDP | 适用场景 |
|------|------|-----------|-------------|------|------|-----|----------|
| **A100 40GB** | Ampere | 6912 | 432 (FP16) | 40GB HBM2e | 1.6TB/s | 400W | 训练/推理 |
| **A100 80GB** | Ampere | 6912 | 432 (FP16) | 80GB HBM2e | 2TB/s | 400W | 大模型训练 |
| **H100** | Hopper | 16896 | 528 (FP8) | 80GB HBM3 | 3.35TB/s | 700W | LLM 训练 |
| **H200** | Hopper | 16896 | 528 (FP8) | 141GB HBM3e | 4.8TB/s | 700W | 大模型推理 |
| **L40/L40S** | Ada | 18176 | 568 | 48GB GDDR6 | 864GB/s | 350W | 推理/部署 |
| **A6000** | Ampere | 10752 | 336 | 48GB GDDR6 | 768GB/s | 300W | 可视化/推理 |
| **RTX 4090** | Ada | 16384 | 512 | 24GB GDDR6X | 1TB/s | 450W | 实验/小规模训练 |
| **昇腾 910** | Da Vinci | 512* | 256* | 32GB HBM | 512GB/s | 310W | 国产训练 |
| **昆仑芯 R200** | 昆仑 | 4096 | - | 32GB HBM2 | 512GB/s | 280W | 国产推理 |

> *注：昇腾架构与传统 CUDA 不同，以上为估算值

### 1.5 NVIDIA 数据中心 GPU 命名规则

```
┌─────────────────────────────────────────────────────────────────────┐
│                      NVIDIA GPU 命名规则                              │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  产品系列:                                                           │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  RTX     → 消费级 (游戏/工作站)                           │   │
│  │  A       → 数据中心/专业级                                │   │
│  │  H       → Hopper 架构 (最新一代)                         │   │
│  │  L       → 推理优化 (如 L40)                             │   │
│  │  昇腾     → 华为国产                                      │   │
│  │  昆仑     → 百度国产                                      │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  命名示例:                                                           │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  NVIDIA A100-SXM4-80GB                                    │   │
│  │  ├── A100    → 产品系列                                  │   │
│  │  │       └── 数据中心 GPU                                │   │
│  │  ├── SXM4    → 物理形态 (SXM vs PCIe)                   │   │
│  │  │           SXM: DGX/ND 系统使用                        │   │
│  │  │           PCIe: 普通服务器使用                         │   │
│  │  └── 80GB    → 显存大小                                  │   │
│  │                                                              │   │
│  │  NVIDIA H100-SXM5-80GB-NVL                               │   │
│  │  ├── H100    → Hopper 架构 (比 Ampere 更新)               │   │
│  │  ├── SXM5    → 物理形态 (SXM5 vs SXM4)                   │   │
│  │  ├── 80GB    → 显存大小                                  │   │
│  │  └── NVL     → NVLink 配置 (多卡互联优化)                 │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 2. NVIDIA GPU 架构

### 2.1 GPU 架构演进

```
┌─────────────────────────────────────────────────────────────────────┐
│                      NVIDIA GPU 架构演进                              │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  Tesla (2006) → Fermi (2009) → Kepler (2012) → Maxwell (2014)     │
│       │                                                          │
│       ▼                                                          │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  Pascal (2016)  →  Volta (2017)  →  Turing (2018)         │   │
│  │       │                │                │                    │   │
│  │       ▼                ▼                ▼                    │   │
│  │  P100              V100            T4                      │   │
│  │  首次 HBM         Tensor Core      推理优化                │   │
│  │                                                              │   │
│  │  Ampere (2020)  →  Hopper (2022)  →  Blackwell (2024)     │   │
│  │       │                │                │                    │   │
│  │       ▼                ▼                ▼                    │   │
│  │  A100             H100              GB200                   │   │
│  │  TF32/FP16        FP8 动态          NVL72 机柜             │   │
│  │  MIG 支持          Transformer      第五代 NVLink          │   │
│  │                   引擎加速                                   │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 2.2 Ampere 架构（A100）

```
┌─────────────────────────────────────────────────────────────────────┐
│                      A100 GPU 架构图                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│                        ┌───────────────────┐                       │
│                        │    全局缓存 L2     │                       │
│                        │    (40MB)         │                       │
│                        └─────────┬─────────┘                       │
│                                  │                                   │
│         ┌────────────────────────┼────────────────────────┐        │
│         │                        │                        │        │
│         ▼                        ▼                        ▼        │
│  ┌─────────────┐         ┌─────────────┐         ┌─────────────┐│
│  │    GPC 1    │         │    GPC 2    │   ...   │   GPC 7     ││
│  │  ┌───────┐  │         │  ┌───────┐  │         │  ┌───────┐  ││
│  │  │  SM 1  │  │         │  │  SM 1  │  │         │  │  SM 1  │  ││
│  │  ├───────┤  │         │  ├───────┤  │         │  ├───────┤  ││
│  │  │  SM 2  │  │         │  │  SM 2  │  │         │  │  SM 2  │  ││
│  │  ├───────┤  │         │  ├───────┤  │         │  ├───────┤  ││
│  │  │  SM 3  │  │         │  │  SM 3  │  │         │  │  SM 3  │  ││
│  │  └───────┘  │         │  └───────┘  │         │  └───────┘  ││
│  └─────────────┘         └─────────────┘         └─────────────┘│
│         │                                                          │
│  A100: 7 GPC × 16 SM = 108 SM                                    │
│  每 SM: 64 CUDA Core + 4 Tensor Core + L1 Cache                  │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 2.3 Tensor Core 计算单元

```
┌─────────────────────────────────────────────────────────────────────┐
│                      Tensor Core 计算原理                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  传统 CUDA Core (FP32):                                             │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  每个时钟周期执行一次浮点运算                                │   │
│  │  1 FLOP = 1 × 浮点乘法                                     │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  Tensor Core (FP16 Matrix Multiply):                                │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  每个时钟周期执行一次 4×4 矩阵乘法                          │   │
│  │                                                              │   │
│  │      ┌───┐   ┌───┐       ┌───┐                             │   │
│  │      │ A │   │ B │   =   │ D │                             │   │
│  │      └───┘   └───┘       └───┘                             │   │
│  │     4×4      4×4         4×4                               │   │
│  │                                                              │   │
│  │  D = A × B + C (融合乘加运算 FMA)                          │   │
│  │  一次计算 = 4×4×4 + 4×4 = 64 + 16 = 80 FLOPs             │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  A100 Tensor Core 性能提升:                                          │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  精度格式    │  每 SM/时钟   │  每 GPU/时钟                 │   │
│  │  ──────────  │  ──────────  │  ──────────                  │   │
│  │  FP32        │    64 FLOPs  │  6,912 FLOPs                 │   │
│  │  FP16        │   128 FLOPs  │  19,840 FLOPs (312 TFLOPS)   │   │
│  │  TF32        │   256 FLOPs  │  19,840 FLOPs (312 TFLOPS)   │   │
│  │  BF16        │   256 FLOPs  │  19,840 FLOPs (312 TFLOPS)   │   │
│  │  FP64        │    32 FLOPs  │  19,840 FLOPs (312 TFLOPS)   │   │
│  │  INT8        │   512 FLOPs  │  1,248 TOPS                  │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 2.4 H100 Hopper 架构新特性

| 特性 | 说明 | 性能提升 |
|------|------|----------|
| **FP8 精度** | 新一代精度格式，内存和计算效率翻倍 | 2x throughput |
| **Transformer Engine** | 专门加速 Transformer 模型 | 6x 加速 |
| **NVLink 4.0** | 900GB/s 互联带宽 | 1.5x vs A100 |
| **MIG 新升级** | 更细粒度分区 | 7x 隔离 |
| **DPX 指令** | 动态编程加速 | 40x 加速 |
| **PCIE 5.0** | 128GB/s CPU-GPU 带宽 | 2x vs PCIe 4.0 |
| **HBM3 内存** | 3.35TB/s 带宽 | 1.6x vs HBM2e |

---

## 3. DCGM 监控体系

### 3.1 DCGM 简介

**DCGM (Data Center GPU Manager)** 是 NVIDIA 提供的高级 GPU 监控和管理工具，用于大规模 GPU 集群的管理和监控。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      DCGM 架构图                                     │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                    DCGM (Host Engine)                        │   │
│  │  ┌───────────┐  ┌───────────┐  ┌───────────┐           │   │
│  │  │ GPU 0     │  │ GPU 1     │  │ GPU N     │           │   │
│  │  │ Monitor   │  │ Monitor   │  │ Monitor   │           │   │
│  │  └───────────┘  └───────────┘  └───────────┘           │   │
│  │         │             │             │                     │   │
│  │         └─────────────┼─────────────┘                     │   │
│  │                       │                                    │   │
│  │              ┌────────▼────────┐                          │   │
│  │              │  Aggregation   │                          │   │
│  │              │    Engine     │                          │   │
│  │              └────────┬────────┘                          │   │
│  └───────────────────────┼───────────────────────────────────┘   │
│                          │                                          │
│              ┌───────────┴───────────┐                              │
│              ▼                       ▼                              │
│  ┌─────────────────────┐  ┌─────────────────────┐                │
│  │   Prometheus        │  │   DCGM Exporter     │                │
│  │   (时序数据库)       │  │   (指标导出)        │                │
│  └─────────────────────┘  └─────────────────────┘                │
│              │                       │                              │
│              └───────────┬───────────┘                              │
│                          ▼                                          │
│              ┌─────────────────────┐                              │
│              │      Grafana        │                              │
│              │    (可视化面板)       │                              │
│              └─────────────────────┘                              │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 3.2 DCGM 核心指标

| 指标分类 | 指标名称 | 说明 | 告警阈值 |
|----------|----------|------|----------|
| **GPU 利用率** | DCGM_FI_DEV_GPU_UTIL | GPU 计算利用率 (%) | < 30% 告警 |
| **显存使用** | DCGM_FI_DEV_FB_USED | 已用显存 (MB) | > 95% 告警 |
| **显存温度** | DCGM_FI_DEV_GPU_TEMP | GPU 温度 (°C) | > 85°C 告警 |
| **功率** | DCGM_FI_DEV_POWER_USAGE | 当前功率 (W) | > 额定 90% 告警 |
| **Xid 错误** | DCGM_FI_DEV_XID_ERRORS | Xid 错误码 | 非零告警 |
| **ECC 错误** | DCGM_FI_DEV_ECC_SBE | 单比特 ECC 错误 | 增长时告警 |
| **NVLink 状态** | DCGM_FI_DEV_NVLINK_STATUS | NVLink 连接状态 | 断开告警 |
| **PCIe 带宽** | DCGM_FI_DEV_PCIE_TX_THROUGHPUT | PCIe 发送带宽 | - |
| **时钟频率** | DCGM_FI_DEV_SM_CLOCK | SM 时钟频率 | 降频时告警 |

### 3.3 DCGM 安装与配置

#### 3.3.1 安装 DCGM

```bash
# 方式一：使用 YUM 安装 (RHEL/CentOS)
sudo yum install -y datacenter-gpu-manager

# 方式二：使用 APT 安装 (Ubuntu)
sudo apt-get install datacenter-gpu-manager

# 方式三：手动安装
wget https://developer.download.nvidia.com/compute/cuda/repos/rhel8/x86_64/datacenter-gpu-manager.rpm
sudo rpm -i datacenter-gpu-manager.rpm

# 验证安装
nvvs -g  # 运行 GPU 健康检查
dcgmi discovery -l  # 列出所有 GPU
```

#### 3.3.2 DCGM 配置文件

```ini
# /etc/dcgm/dcgmconfig.ini
[Default]
  # 是否在启动时初始化 GPU
  EnableGroupMode = true
  
  # 指标采集间隔（毫秒）
  IntervalMs = 1000
  
  # 指标保留时间
  MaxKeepAge = 86400
  MaxKeepSamples = 86400
  
  # GPU 健康检查
  EnableHealthChecks = true

[保护模式设置]
  # GPU 温度超过阈值时降频
  EnableDgemmThermThrot = true
  EnablePowersaveThermThrot = true
  
  # ECC 错误处理
  EnableECCDataCollection = true
```

#### 3.3.3 DCGM 常用命令

```bash
# 查看 GPU 基本信息
dcgmi dmon -s u,m,t,p  # 利用率、显存、温度、功率
dcgmi dmon -l  # 列出所有 GPU

# 输出示例
# Entity      GPU     DCGM_FI_DEV_GPU_UTIL      DCGM_FI_DEV_FB_USED    DCGM_FI_DEV_GPU_TEMP    DCGM_FI_DEV_POWER_USAGE 
# GPU         0       85.00                     32000                   65                       250
# GPU         1       92.00                     78000                   68                       320
# GPU         2       0.00                      0                       42                       45
# GPU         3       0.00                      0                       43                       45

# 健康检查
dcgmi health -g 0  # 检查 GPU 0 健康状态
dcgmi health -g all --set nvp  # 检查所有 GPU

# 查看 Xid 错误
dcgmi diag -g 0 -r 1  # 运行诊断

# 查看 ECC 错误
dcgmi ecc -g 0 -d 0  # 单比特错误
dcgmi ecc -g 0 -d 1  # 双比特错误

# NVLink 状态
dcgmi nvlink -g 0 -g 1 -r  # 查看 GPU 0-1 之间的 NVLink

# 设置 GPU 模式
dcgmi gpu -g 0 -m 0  # 设为正常模式
dcgmi gpu -g 0 -m 1  # 设为持久模式（适合推理）
```

### 3.4 DCGM Exporter (Prometheus 集成)

#### 3.4.1 Docker 部署 DCGM Exporter

```yaml
# docker-compose.yml
version: '3.8'

services:
  dcgm-exporter:
    image: nvcr.io/nvidia/k8s/dcgm-exporter:3.3.0-3.1.1-ubuntu22.04
    container_name: dcgm-exporter
    privileged: true
    network_mode: host
    volumes:
      - /etc/datacenter-gpu-manager/:/etc/dcgm/  # DCGM 配置
    environment:
      - DCGM_EXPORTER_INTERVAL=5000  # 采集间隔
      - DCGM_EXPORTER_COLLECTORS=/etc/dcgm-exporter/dcgm-fields.csv
    ports:
      - "9400:9400"
    restart: unless-stopped
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: all
              capabilities: [gpu]
```

#### 3.4.2 Kubernetes 部署 DCGM Exporter

```yaml
# dcgm-exporter.yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: dcgm-exporter
  namespace: gpu-operator
spec:
  selector:
    matchLabels:
      app: dcgm-exporter
  template:
    metadata:
      labels:
        app: dcgm-exporter
    spec:
      serviceAccountName: dcgm-exporter
      nodeSelector:
        nvidia.com/gpu: "true"
      containers:
        - name: dcgm-exporter
          image: nvcr.io/nvidia/k8s/dcgm-exporter:3.3.0-3.1.1-ubuntu22.04
          securityContext:
            capabilities:
              add: ["SYS_ADMIN"]
          env:
            - name: DCGM_EXPORTER_INTERVAL
              value: "5000"
          ports:
            - name: metrics
              containerPort: 9400
              protocol: TCP
          resources:
            requests:
              nvidia.com/gpu: 1
            limits:
              nvidia.com/gpu: 1
          volumeMounts:
            - name: pod-gpu-resources
              mountPath: /var/lib/kubelet/pod-resources
      volumes:
        - name: pod-gpu-resources
          hostPath:
            path: /var/lib/kubelet/pod-resources
```

#### 3.4.3 Prometheus 抓取配置

```yaml
# prometheus.yml
scrape_configs:
  - job_name: 'dcgm-exporter'
    kubernetes_sd_configs:
      - role: endpoints
        namespaces:
          names:
            - gpu-operator
    relabel_configs:
      - source_labels: [__meta_kubernetes_endpoint_port_name]
        action: keep
        regex: metrics
      - source_labels: [__meta_kubernetes_pod_node_name]
        target_label: instance
```

#### 3.4.4 DCGM 关键告警规则

```yaml
# prometheus-dcgm-alerts.yml
groups:
  - name: dcgm_alerts
    rules:
      # GPU 温度过高
      - alert: GPUTemperatureHigh
        expr: DCGM_FI_DEV_GPU_TEMP >= 85
        for: 2m
        labels:
          severity: warning
        annotations:
          summary: "GPU 温度过高"
          description: "GPU {{ $labels.gpu }} 温度 {{ $value }}°C 超过 85°C"

      # GPU 温度临界
      - alert: GPUTemperatureCritical
        expr: DCGM_FI_DEV_GPU_TEMP >= 90
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "GPU 温度临界"
          description: "GPU {{ $labels.gpu }} 温度 {{ $value }}°C 超过 90°C"

      # GPU 利用率低
      - alert: GPUUtilizationLow
        expr: DCGM_FI_DEV_GPU_UTIL < 30
        for: 10m
        labels:
          severity: warning
        annotations:
          summary: "GPU 利用率过低"
          description: "GPU {{ $labels.gpu }} 利用率 {{ $value }}% 低于 30%"

      # 显存不足
      - alert: GPU memoryUsageHigh
        expr: (DCGM_FI_DEV_FB_USED / DCGM_FI_DEV_FB_FREE) > 0.95
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "GPU 显存使用率过高"
          description: "GPU {{ $labels.gpu }} 显存使用超过 95%"

      # Xid 错误
      - alert: GPUXidErrors
        expr: DCGM_FI_DEV_XID_ERRORS != 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "GPU Xid 错误"
          description: "GPU {{ $labels.gpu }} 检测到 Xid 错误: {{ $value }}"

      # ECC 错误
      - alert: GPUErrors
        expr: rate(DCGM_FI_DEV_ECC_SBE[5m]) > 0
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "GPU ECC 单比特错误"
          description: "GPU {{ $labels.gpu }} 检测到 ECC 错误"

      # GPU 功率过高
      - alert: GPUPowerUsageHigh
        expr: DCGM_FI_DEV_POWER_USAGE / DCGM_FI_DEV_POWER_LIMIT > 0.95
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "GPU 功率接近上限"
          description: "GPU {{ $labels.gpu }} 功率使用 {{ $value | humanizePercentage }}"

      # NVLink 断开
      - alert: NVLinkDown
        expr: DCGM_FI_DEV_NVLINK_STATUS != 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "NVLink 连接断开"
          description: "GPU {{ $labels.gpu }} NVLink 连接异常"
```

### 3.5 Grafana Dashboard 配置

```json
{
  "dashboard": {
    "title": "GPU Cluster Overview",
    "panels": [
      {
        "title": "GPU Utilization",
        "type": "timeseries",
        "targets": [
          {
            "expr": "DCGM_FI_DEV_GPU_UTIL{exported_gpu!~\"none\"}",
            "legendFormat": "GPU {{ exported_gpu }}"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "unit": "percent",
            "max": 100,
            "thresholds": {
              "steps": [
                {"value": 0, "color": "green"},
                {"value": 50, "color": "yellow"},
                {"value": 80, "color": "red"}
              ]
            }
          }
        }
      },
      {
        "title": "GPU Memory Usage",
        "type": "gauge",
        "targets": [
          {
            "expr": "DCGM_FI_DEV_FB_USED / DCGM_FI_DEV_FB_USED + DCGM_FI_DEV_FB_FREE * 100",
            "legendFormat": "GPU {{ exported_gpu }}"
          }
        ]
      },
      {
        "title": "GPU Temperature",
        "type": "timeseries",
        "targets": [
          {
            "expr": "DCGM_FI_DEV_GPU_TEMP",
            "legendFormat": "GPU {{ exported_gpu }}"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "unit": "celsius",
            "thresholds": {
              "steps": [
                {"value": 0, "color": "green"},
                {"value": 70, "color": "yellow"},
                {"value": 85, "color": "red"}
              ]
            }
          }
        }
      },
      {
        "title": "GPU Power Usage",
        "type": "timeseries",
        "targets": [
          {
            "expr": "DCGM_FI_DEV_POWER_USAGE",
            "legendFormat": "GPU {{ exported_gpu }}"
          }
        ],
        "fieldConfig": {
          "defaults": {
            "unit": "watt"
          }
        }
      }
    ]
  }
}
```

### 3.6 GPU 信息查看命令

```bash
# nvidia-smi 基本用法
nvidia-smi  # 查看所有 GPU 状态

# 实时监控（每秒刷新）
nvidia-smi dmon -s umt

# 输出示例
# gpu   pwr  gtemp  mtemp  sm   fb  bar1  sbe   dbe  pcie
# #Gpu   W     C      C    %   MB   MB    #     #    mb/s
#   0   250    65     62   85 32000 1024    0     0  5000
#   1   320    68     64   92 78000 1024    2     0  8000
#   2    45    42     40    0     0 1024    0     0     0
#   3    45    43     41    0     0 1024    0     0     0

# 查询特定指标
nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw --format=csv

# 监控特定 GPU
nvidia-smi -l 1 -g 0  # 每秒刷新 GPU 0

# 查看 GPU 详细配置
nvidia-smi -q

# 查看 NVLink 连接状态
nvidia-smi nvlink -s

# 查看 Xid 错误日志
nvidia-smi -q -l SUPPORTED_CLOCKS
dmesg | grep -i nvidia  # 系统日志
```

---

## 4. GPU 虚拟化技术

### 4.1 GPU 虚拟化概述

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GPU 虚拟化技术分类                               │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                    GPU 虚拟化方案                            │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                              │                                       │
│        ┌─────────────────────┼─────────────────────┐                 │
│        ▼                     ▼                     ▼                 │
│  ┌───────────┐         ┌───────────┐         ┌───────────┐        │
│  │   GPU     │         │   GPU     │         │   GPU     │        │
│  │   直通    │         │   分区    │         │  切片化   │        │
│  │ (Passthrough)│      │  (MIG)   │         │  (vGPU)   │        │
│  └───────────┘         └───────────┘         └───────────┘        │
│        │                     │                     │                 │
│        ▼                     ▼                     ▼                 │
│  整卡分配给             物理分区                虚拟 GPU           │
│  单个 VM                多实例                   共享               │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 4.2 GPU 直通 (GPU Passthrough)

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GPU Passthrough 架构                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  宿主机                                                        VM    │
│  ┌───────────────────────┐        ┌───────────────────────┐        │
│  │                       │        │                       │        │
│  │  ┌─────────────────┐  │        │  ┌─────────────────┐  │        │
│  │  │    宿主机       │  │        │  │    虚拟机        │  │        │
│  │  │    Kernel      │  │        │  │    Kernel       │  │        │
│  │  └────────┬────────┘  │        │  └────────┬────────┘  │        │
│  │           │ VFIO       │        │           │             │        │
│  │           │            │        │           │             │        │
│  │  ┌────────▼────────┐  │        │  ┌────────▼────────┐  │        │
│  │  │     GPU         │  │◄──────►│  │     GPU        │  │        │
│  │  │  (整卡独占)     │  │        │  │  (整卡独占)    │  │        │
│  │  └─────────────────┘  │        │  └─────────────────┘  │        │
│  │                       │        │                       │        │
│  └───────────────────────┘        └───────────────────────┘        │
│                                                                      │
│  特点:                                                               │
│  • 性能接近物理机（损耗 < 5%）                                        │
│  • 单个 VM 独占整个 GPU                                              │
│  • 适合计算密集型任务                                                │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### 4.2.1 VFIO GPU 直通配置

```bash
# 1. 启用 IOMMU
# /etc/default/grub
GRUB_CMDLINE_LINUX="intel_iommu=on iommu=pt video=vesafb:off video=efifb:off"

# 更新 GRUB
grub2-mkconfig -o /boot/grub2/grub.cfg

# 2. 检查 IOMMU 是否启用
dmesg | grep -e DMAR -e IOMMU

# 3. 绑定 GPU 到 VFIO
# /etc/modprobe.d/vfio.conf
options vfio-pci ids=10de:2204,10de:1aef  # 你的 GPU 和 Audio 设备 ID

# 4. 更新 initramfs
dracut -f

# 5. 验证
lspci -nnk | grep -A 3 NVIDIA
# 应该显示 "Kernel driver in use: vfio-pci"

# 6. 启动 VM（使用 virt-manager 或 virsh）
# virsh 配置示例
# <hostdev mode='subsystem' type='pci' managed='yes'>
#   <source>
#     <address domain='0x0000' bus='0x83' slot='0x00' function='0x0'/>
#   </source>
# </hostdev>
```

### 4.3 MIG (Multi-Instance GPU)

MIG 是 NVIDIA Ampere 架构引入的硬件级 GPU 分区技术，可以将单个 A100/A30 GPU 安全地划分为多个独立实例。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      A100 MIG 分区模式                               │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  A100 80GB MIG 能力:                                                │
│                                                                      │
│  物理 GPU (80GB, 108 SM)                                            │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │  可选分区方案:                                               │   │
│  │                                                              │   │
│  │  方案 1: 7 × 1g.10gb    (7 个实例, 每个 10GB)              │   │
│  │  ┌────┐┌────┐┌────┐┌────┐┌────┐┌────┐┌────┐            │   │
│  │  │1g. ││1g. ││1g. ││1g. ││1g. ││1g. ││1g. │            │   │
│  │  │10gb││10gb││10gb││10gb││10gb││10gb││10gb│            │   │
│  │  └────┘└────┘└────┘└────┘└────┘└────┘└────┘            │   │
│  │                                                              │   │
│  │  方案 2: 2 × 2g.20gb + 1 × 1g.5gb  (2 个 20GB + 1 个 5GB) │   │
│  │  ┌──────────┐┌──────────┐┌────┐                            │   │
│  │  │  2g.20gb ││  2g.20gb ││1g. │                            │   │
│  │  │          ││          ││5gb │                            │   │
│  │  └──────────┘└──────────┘└────┘                            │   │
│  │                                                              │   │
│  │  方案 3: 1 × 4g.40gb                                    │   │
│  │  ┌────────────────────────┐                              │   │
│  │  │       4g.40gb          │                              │   │
│  │  └────────────────────────┘                              │   │
│  │                                                              │   │
│  │  方案 4: 1 × 7g.40gb + 1 × 2g.20gb                      │   │
│  │  ┌────────────────────────┐┌──────────┐                 │   │
│  │  │       7g.40gb          ││  2g.20gb │                 │   │
│  │  └────────────────────────┘└──────────┘                 │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  MIG 实例规格 (A100):                                                │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  实例大小  │ SM  │  显存  │  计算能力                    │   │
│  │  ────────  │ ───  │  ────  │  ──────────                 │   │
│  │  1g.5gb   │  1   │   5GB  │  悲据传                     │   │
│  │  1g.10gb   │  1   │  10GB  │  悲据传                     │   │
│  │  2g.10gb  │  2   │  10GB  │  悲据传                     │   │
│  │  2g.20gb  │  2   │  20GB  │  悲据传                     │   │
│  │  3g.20gb  │  3   │  20GB  │  悲据传                     │   │
│  │  4g.20gb  │  4   │  20GB  │  悲据传                     │   │
│  │  7g.40gb  │  7   │  40GB  │  悲据传                     │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### 4.3.1 MIG 配置

```bash
# 1. 启用 MIG 模式
sudo nvidia-smi -i 0 -mig 1

# 2. 查看可用 MIG 分区
nvidia-smi -i 0 --query-gpu=mig.bus_ids,\
  --format=csv,noheader,nounits

# 3. 创建 MIG 实例
# 创建 4 个 1g.10gb 实例
for i in {0..3}; do
  nvidia-smi -i 0 -mgc $i
done

# 创建 1 个 2g.20gb 实例
nvidia-smi -i 0 -c 2g.20gb

# 4. 查看创建的 MIG 实例
nvidia-smi -i 0 --query-gpu=mig.mode.current,\
  --format=csv,noheader,nounits
nvidia-smi -L

# 输出示例:
# GPU 0: NVIDIA A100-SXM4-80GB (UUID: GPU-xxx)
#   MIG 1g.10gb Device
#   MIG 1g.10gb Device
#   MIG 1g.10gb Device
#   MIG 1g.10gb Device
#   MIG 2g.20gb Device

# 5. 在 MIG 实例上运行容器
docker run --gpus '"device= MIG 1g.10gb Device"' nvidia/cuda:11.8 nvidia-smi

# 6. 删除 MIG 实例
nvidia-smi -i 0 -d 0  # 禁用所有 MIG 实例
```

#### 4.3.2 Kubernetes MIG 调度

```yaml
# nvidia-device-plugin MIG 配置
# config.yaml
version: v1
sharing:
  timeSlicing:
    resources:
      # 命名共享（时间片轮询）
      - name: nvidia.com/gpu
        replicas: 4

mig:
  configDevices:
    # 为特定大小的 MIG 实例命名
    - devicePatterns: [1g.10gb]
      name: mig-1g-10gb
    - devicePatterns: [2g.20gb]
      name: mig-2g-20gb

# 部署 nvidia-device-plugin
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: nvidia-device-plugin-daemonset
  namespace: gpu-operator
spec:
  selector:
    matchLabels:
      name: nvidia-device-plugin-ds
  template:
    metadata:
      labels:
        name: nvidia-device-plugin-ds
    spec:
      containers:
        - image: nvcr.io/nvidia/k8s-device-plugin:v0.14.1
          name: nvidia-device-plugin
          args:
            - --config-file=/etc/nvidia/k8s-device-plugin/config.yaml
            - --migStrategy=config
          volumeMounts:
            - name: device-plugin-config
              mountPath: /etc/nvidia/k8s-device-plugin
      volumes:
        - name: device-plugin-config
          configMap:
            name: nvidia-device-plugin-config

# 使用 MIG 实例的 Pod
apiVersion: v1
kind: Pod
metadata:
  name: inference-pod
spec:
  containers:
    - name: inference
      image: my-inference:latest
      resources:
        limits:
          nvidia.com/gpu: 1
          # 指定 MIG 配置（通过 device-plugin 配置）
          nvidia.com/mig-1g.10gb: 1
```

### 4.4 vGPU (虚拟 GPU)

vGPU 是 NVIDIA 提供的软件级虚拟化方案，适用于虚拟化环境（如 VMware vSphere、 Citrix Virtual Apps）。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      NVIDIA vGPU 架构                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                     ESXi / Hypervisor                        │   │
│  │                                                              │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │   │
│  │  │   vGPU 1    │  │   vGPU 2    │  │   vGPU 3    │        │   │
│  │  │  (16GB)     │  │  (16GB)     │  │  (32GB)     │        │   │
│  │  │   VM 1      │  │   VM 2      │  │   VM 3      │        │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘        │   │
│  │                      │                                     │   │
│  │              ┌───────▼───────┐                            │   │
│  │              │  NVIDIA vGPU  │                            │   │
│  │              │   Manager     │                            │   │
│  │              └───────────────┘                            │   │
│  │                      │                                     │   │
│  └──────────────────────┼─────────────────────────────────────┘   │
│                         │ Physical GPU                           │
│                  ┌──────▼──────┐                                 │
│                  │   A100      │                                  │
│                  │   (80GB)    │                                  │
│                  └─────────────┘                                  │
│                                                                      │
│  vGPU 类型对比:                                                     │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  类型        │  显存   │  支持显示器数  │  适用场景           │   │
│  │  ──────────  │  ────  │  ───────────  │  ──────────         │   │
│  │  RTX Virtual │  分区   │  4            │  专业可视化          │   │
│  │  Quadro vDGA │  全卡   │  4            │  CAD/GPU 计算       │   │
│  │  vCS         │  分区   │  1            │  视频编码           │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### 4.4.1 vGPU 许可证

```bash
# NVIDIA vGPU Manager 需要配置许可证服务器
# vSphere Client → Configure → Licensing → Add NVIDIA License Server

# 许可证服务器配置
# 许可证服务器地址: 192.168.1.100:7070

# 检查 vGPU 许可证状态
nvidia-smi -q | grep "License"
# 输出: License Status: Licensed (OK)
```

---

## 5. Kubernetes GPU 调度

### 5.1 Kubernetes GPU 调度概述

```
┌─────────────────────────────────────────────────────────────────────┐
│                  Kubernetes GPU 调度架构                             │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  用户请求                                                      GPU    │
│       │                                                         │    │
│       ▼                                                         ▼    │
│  ┌─────────────┐                                          ┌────────┐│
│  │    API      │                                          │ GPU 0  ││
│  │   Server    │                                          │ GPU 1  ││
│  └──────┬──────┘                                          │ GPU 2  ││
│         │                                                   │ GPU 3  ││
│         ▼                                                   └────────┘│
│  ┌─────────────┐                                                  │    │
│  │  Scheduler │                                                  │    │
│  │ (调度器)    │                                                  │    │
│  │             │                                                   │    │
│  │ • GPU 感知   │                                                  │    │
│  │ • 资源匹配   │                                                  │    │
│  │ • 亲和性     │                                                  │    │
│  └──────┬──────┘                                                  │    │
│         │                                                         │    │
│         ▼                                                         │    │
│  ┌─────────────┐     ┌─────────────┐     ┌─────────────┐        │    │
│  │  kubelet    │     │  kubelet    │     │  kubelet    │        │    │
│  │  (Node 1)  │     │  (Node 2)  │     │  (Node 3)  │        │    │
│  │             │     │             │     │             │        │    │
│  │ device      │     │ device      │     │ device      │        │    │
│  │ plugin      │     │ plugin      │     │ plugin      │        │    │
│  └─────────────┘     └─────────────┘     └─────────────┘        │    │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 5.2 NVIDIA GPU Operator

GPU Operator 是 NVIDIA 官方提供的 Kubernetes 集群 GPU 管理解决方案。

```yaml
# 部署 GPU Operator
# 1. 添加 NVIDIA Helm 仓库
helm repo add nvidia https://helm.ngc.nvidia.com/nvidia
helm repo update

# 2. 安装 GPU Operator
helm install nvidia/gpu-operator \
    --namespace gpu-operator \
    --create-namespace \
    --set driver.enabled=true \
    --set toolkit.enabled=true \
    --set devicePlugin.enabled=true \
    --set dcgm.enabled=true \
    --set dcgmExporter.enabled=true \
    --set nodeFeatureDiscovery.enabled=true

# 3. 验证安装
kubectl get pods -n gpu-operator

# 输出示例:
# NAME                                                          READY
# gpu-operator-7d9f8c9d6-xk8p2                                 1/1
# nvidia-container-toolkit-daemonset-7t4jh                      1/1
# nvidia-dcgm-exporter-gpu-operator-5rksb                        1/1
# nvidia-dcgm-init-zx9vp                                        1/1
# nvidia-device-plugin-daemonset-kl9qm                          1/1
# nvidia-driver-daemonset-6b2v9                                 1/1
```

### 5.3 GPU 调度策略

#### 5.3.1 基本 GPU 请求

```yaml
# 基础 GPU 请求
apiVersion: v1
kind: Pod
metadata:
  name: training-pod
spec:
  containers:
    - name: training
      image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
      command:
        - python
        - train.py
      resources:
        limits:
          nvidia.com/gpu: 1  # 请求 1 个 GPU
  restartPolicy: Never
```

#### 5.3.2 多 GPU 调度

```yaml
# 请求多个 GPU
apiVersion: v1
kind: Pod
metadata:
  name: distributed-training
spec:
  containers:
    - name: worker
      image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
      command:
        - python
        - -m torch.distributed.run
        - --nnodes=1
        - --nproc_per_node=2
        - train.py
      resources:
        limits:
          nvidia.com/gpu: 2  # 请求 2 个 GPU
      env:
        - name: WORLD_SIZE
          value: "2"
```

#### 5.3.3 GPU 节点亲和性

```yaml
# 指定 GPU 型号调度
apiVersion: v1
kind: Pod
metadata:
  name: a100-training
spec:
  containers:
    - name: training
      image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
      resources:
        limits:
          nvidia.com/gpu: 1
  nodeSelector:
    # 指定调度到 A100 节点
    nvidia.com/gpu.product: NVIDIA-A100-SXM4-80GB
  tolerations:
    - key: "nvidia.com/gpu"
      operator: "Exists"
      effect: "NoSchedule"
```

#### 5.3.4 GPU 亲和性与反亲和性

```yaml
# 将多个 Pod 调度到同一 GPU 节点（减少网络通信）
apiVersion: v1
kind: Pod
metadata:
  name: coordinator
spec:
  containers:
    - name: coordinator
      image: my-coordinator:latest
  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        - labelSelector:
            matchLabels:
              app: worker
          topologyKey: kubernetes.io/hostname
```

```yaml
# 将 Pod 打散到不同 GPU 节点（提高可用性）
apiVersion: v1
kind: Deployment
metadata:
  name: inference-deployment
spec:
  replicas: 4
  strategy:
    type: RollingUpdate
  template:
    spec:
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:
                matchLabels:
                  app: inference
              topologyKey: kubernetes.io/hostname
      containers:
        - name: inference
          image: my-inference:latest
          resources:
            limits:
              nvidia.com/gpu: 1
```

### 5.4 Volcano GPU 调度

Volcano 是专为 AI/HPC 场景设计的 Kubernetes 调度器，支持 gang scheduling、优先级调度等高级特性。

```bash
# 1. 安装 Volcano
kubectl apply -f https://raw.githubusercontent.com/volcano-sh/volcano/master/installer/volcano-development.yaml

# 2. 启用 GPU 调度插件
# volcano-scheduler-configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: volcano-scheduler-configmap
  namespace: volcano-system
data:
  volcano.yaml: |
    actions: "reclaim, preempt, rotate, job, select, allocate"
    tiers:
      - plugins:
          - name: binpack
            arguments:
              binpack.weight: 1
          - name: gpu-sharing
            arguments:
              gpu-sharing.timeSlicing.resources: [nvidia.com/gpu]
```

#### 5.4.1 Volcano Job 定义

```yaml
# volcano-job.yaml
apiVersion: batch.volcano.sh/v1alpha1
kind: Job
metadata:
  name: distributed-training-job
  namespace: default
spec:
  minAvailable: 2  # Gang Scheduling: 至少 2 个 Pod 可用才开始
  minSuccess: 1
  schedulerName: volcano
  tasks:
    - name: master
      replicas: 1
      template:
        spec:
          containers:
            - name: master
              image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
              command:
                - python
                - -m torch.distributed.run
                - --nnodes=2
                - --nproc_per_node=1
                - --master_addr=$(POD_NAME)
                - --node_rank=$VKOC_POD_INDEX
                - train.py
              env:
                - name: POD_NAME
                  valueFrom:
                    fieldRef:
                      fieldPath: metadata.name
              resources:
                limits:
                  nvidia.com/gpu: 1
          restartPolicy: Never
    - name: worker
      replicas: 2
      template:
        spec:
          containers:
            - name: worker
              image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
              command:
                - python
                - -m torch.distributed.run
                - train.py
              resources:
                limits:
                  nvidia.com/gpu: 1
          restartPolicy: Never
```

### 5.5 GPU 资源配额管理

```yaml
# ResourceQuota 限制命名空间 GPU 使用
apiVersion: v1
kind: ResourceQuota
metadata:
  name: gpu-quota
  namespace: ml-team
spec:
  hard:
    nvidia.com/gpu: "8"  # 该命名空间最多使用 8 个 GPU
    requests.nvidia.com/gpu: "8"

---
# LimitRange 设置默认 GPU 限制
apiVersion: v1
kind: LimitRange
metadata:
  name: gpu-limit
  namespace: ml-team
spec:
  limits:
    - type: Container
      max:
        nvidia.com/gpu: "4"  # 单个容器最多 4 个 GPU
      default:
        nvidia.com/gpu: "1"  # 默认使用 1 个 GPU
```

---

## 6. 多机多卡分布式训练

### 6.1 分布式训练架构

```
┌─────────────────────────────────────────────────────────────────────┐
│                  多机多卡分布式训练架构                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│                        ┌───────────────┐                            │
│                        │  Parameter    │                            │
│                        │   Server (PS) │ ← 可选（用于参数服务器模式）  │
│                        │  (GPU Server) │                            │
│                        └───────┬───────┘                            │
│                                │                                     │
│           ┌────────────────────┼────────────────────┐               │
│           │                    │                    │               │
│           ▼                    ▼                    ▼               │
│    ┌─────────────┐      ┌─────────────┐      ┌─────────────┐      │
│    │  Node 1     │      │  Node 2     │      │  Node N     │      │
│    │  ┌───────┐  │      │  ┌───────┐  │      │  ┌───────┐  │      │
│    │  │ GPU 0 │  │      │  │ GPU 0 │  │      │  │ GPU 0 │  │      │
│    │  └───────┘  │      │  └───────┘  │      │  └───────┘  │      │
│    │  ┌───────┐  │      │  ┌───────┐  │      │  ┌───────┐  │      │
│    │  │ GPU 1 │  │      │  │ GPU 1 │  │      │  │ GPU 1 │  │      │
│    │  └───────┘  │      │  └───────┘  │      │  └───────┘  │      │
│    │      │      │      │      │      │      │      │      │      │
│    │  NVLink   │      │  NVLink   │      │  NVLink   │               │
│    │  (卡间)    │      │  (卡间)    │      │  (卡间)    │               │
│    └───────────┼──────┴───────────┼──────┴───────────┼───────┘      │
│                │                    │                    │           │
│                └────────────────────┼────────────────────┘           │
│                                     │                                │
│                               ┌─────▼─────┐                          │
│                               │  InfiniBand │                         │
│                               │   或 RDMA   │                          │
│                               │   (机间)    │                          │
│                               └───────────┘                          │
│                                                                      │
│  通信方式对比:                                                       │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  类型       │  带宽        │  延迟       │  适用场景           │   │
│  │  ──────────  │  ───────    │  ──────    │  ──────────         │   │
│  │  PCIe       │  64 GB/s    │  微秒级    │  单机多卡           │   │
│  │  NVLink     │  600 GB/s   │  < 1 微秒  │  单机多卡           │   │
│  │  NVSwitch   │  900 GB/s   │  < 1 微秒  │  全互联             │   │
│  │  InfiniBand │  400 Gb/s   │  < 2 微秒  │  多机多卡           │   │
│  │  RoCE       │  100 Gb/s   │  < 5 微秒  │  多机多卡           │   │
│  │  Ethernet   │  25-100 Gb/s│  数十微秒  │  备选               │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 6.2 NCCL 分布式通信

NCCL (NVIDIA Collective Communications Library) 是 NVIDIA 的集合通信库，用于 GPU 之间的数据传输。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      NCCL 集合通信操作                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  AllReduce: 所有节点获取求和结果                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │  GPU 0: [1,2,3]  ──┐                                        │   │
│  │  GPU 1: [4,5,6]  ──┼──→ AllReduce → [1+4, 2+5, 3+6] = [5,7,9]│   │
│  │  GPU 2: [7,8,9]  ──┤                                        │   │
│  │  GPU 3: [1,2,3]  ──┘                                        │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  AllGather: 所有节点获取所有节点的数据                                │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │  GPU 0: [A0]  ──┐                                           │   │
│  │  GPU 1: [A1]  ──┼──→ AllGather → [A0,A1,A2,A3] → 每个 GPU  │   │
│  │  GPU 2: [A2]  ──┤              → 获取完整数据                │   │
│  │  GPU 3: [A3]  ──┘                                           │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  Broadcast: 从根节点广播数据到所有节点                                │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │  GPU 0: [X] ─────────→ [X]  ──┐                             │   │
│  │  GPU 1: [?] ─────────→ [X]  ──┼──→ Broadcast                 │   │
│  │  GPU 2: [?] ─────────→ [X]  ──┤                              │   │
│  │  GPU 3: [?] ─────────→ [X]  ──┘                              │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### 6.2.1 NCCL 环境变量配置

```bash
# NCCL 关键配置
export NCCL_DEBUG=INFO          # 开启调试日志
export NCCL_DEBUG_SUBSYS=ALL   # 详细调试
export NCCL_IB_DISABLE=0        # 启用 InfiniBand
export NCCL_NET_GDR_LEVEL=5    # GPUDirect RDMA 级别
export NCCL_IB_CUDA_SUPPORT=1  # 启用 IB CUDA 支持
export NCCL_SOCKET_IFNAME=eth0  # 指定网卡
export NCCL_NSOCKS_PERTHREAD=4
export NCCL_SOCKET_NTHREADS=2

# GPU 亲和性设置
export CUDA_VISIBLE_DEVICES=0,1,2,3

# NCCL 测试命令
# 单机 4 卡测试
./build/all_reduce_perf -b 8 -e 256MB -f 2 -g 4

# 多机测试（需要配置 hostfile）
# ./build/all_reduce_perf -b 8 -e 256MB -f 2 -g 4 -n 2
```

### 6.3 DeepSpeed 分布式训练

#### 6.3.1 DeepSpeed 配置文件

```json
{
  "train_batch_size": 32,
  "train_micro_batch_size_per_gpu": 2,
  "gradient_accumulation_steps": 8,
  "fp16": {
    "enabled": true,
    "loss_scale": 0,
    "loss_scale_window": 1000,
    "hysteresis": 2,
    "min_loss_scale": 1
  },
  "zero_optimization": {
    "stage": 3,
    "offload_optimizer": {
      "device": "cpu",
      "pin_memory": true
    },
    "offload_param": {
      "device": "cpu",
      "pin_memory": true
    },
    "overlap_comm": true,
    "contiguous_gradients": true,
    "round_robin_gradients": true
  },
  "gradient_clipping": 1.0,
  "steps_per_print": 100,
  "wall_clock_breakdown": false,
  "zero_allow_untested_optimizer": true
}
```

#### 6.3.2 DeepSpeed 训练脚本

```python
import deepspeed
import torch

# DeepSpeed 配置
deepspeed_config = {
    "train_batch_size": 32,
    "train_micro_batch_size_per_gpu": 2,
    "zero_optimization": {
        "stage": 3,
        "offload_optimizer": {"device": "cpu"},
        "offload_param": {"device": "nvme"},
        "stage3_param_persistence_threshold": 1e4,
        "stage3_gather_16bit_weights_on_model_save": True
    },
    "fp16": {"enabled": True},
    "nvme_path": "/local/nvme"
}

# 模型定义
model = MyModel()

# DeepSpeed 初始化
model_engine, optimizer, _, _ = deepspeed.initialize(
    model=model,
    config=deepspeed_config,
    optimizer=optimizer,
    lr=1e-5
)

# 训练循环
for batch in dataloader:
    loss = model_engine(batch)
    model_engine.backward(loss)
    model_engine.step()
```

### 6.4 FSDP (Fully Sharded Data Parallel)

#### 6.4.1 PyTorch FSDP 配置

```python
import torch
import torch.distributed as dist
from torch.distributed.fsdp import FullyShardedDataParallel as FSDP
from torch.distributed.fsdp import ShardingStrategy, MixedPrecision
from torch.distributed.fsdp.wrap import transformer_auto_wrap_policy

# 定义模型
model = MyTransformerModel()

# 自动包装策略
auto_wrap_policy = functools.partial(
    transformer_auto_wrap_policy,
    transformer_layer_cls={TransformerEncoderLayer, TransformerDecoderLayer}
)

# 混合精度
mixed_precision_policy = MixedPrecision(
    param_dtype=torch.float16,
    reduce_dtype=torch.float16,
    buffer_dtype=torch.float16
)

# FSDP 包装
model = FSDP(
    model,
    sharding_strategy=ShardingStrategy.FULL_SHARD,  # 分片optimizer state + gradient + parameter
    # ShardingStrategy.SHARD_GRAD_OP,  # 分片 optimizer state + gradient
    # ShardingStrategy.NO_SHARD,       # 不分片
    auto_wrap_policy=auto_wrap_policy,
    mixed_precision=mixed_precision_policy,
    device_id=torch.cuda.current_device(),
    limit_all_gathers=True,
    use_orig_params=True
)

# 训练循环
for batch in dataloader:
    batch = batch.to(local_rank)
    output = model(batch)
    loss = criterion(output, target)
    loss.backward()
    optimizer.step()
    optimizer.zero_grad()
```

#### 6.4.2 FSDP vs DeepSpeed 对比

| 特性 | FSDP | DeepSpeed ZeRO-3 |
|------|------|-------------------|
| **实现** | PyTorch 原生 | 第三方库 |
| **参数分片** | 自动 | 手动配置 |
| **CPU Offload** | 原生支持 | 原生支持 |
| **NVMe Offload** | 实验性 | 成熟 |
| **混合精度** | 自动管理 | 手动配置 |
| **Checkpoint** | 分片保存 | 整合保存 |
| **学习曲线** | 较陡 | 中等 |

---

## 7. GPU 故障诊断

### 7.1 常见 GPU 故障类型

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GPU 故障分类                                     │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                      GPU 故障类型                            │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                              │                                       │
│    ┌─────────────────────────┼─────────────────────────┐          │
│    ▼                         ▼                         ▼          │
│  ┌───────────┐         ┌───────────┐         ┌───────────┐        │
│  │  显存     │         │  计算     │         │  通信     │        │
│  │  故障     │         │  故障     │         │  故障     │        │
│  └───────────┘         └───────────┘         └───────────┘        │
│    │                     │                     │                   │
│    ▼                     ▼                     ▼                   │
│  • OOM                  • Xid 错误           • NCCL 超时           │
│  • 显存泄漏             • 计算结果错误        • NVLink 断开         │
│  • ECC 错误             • CUDA 错误           • IB/RoCE 问题        │
│  • 显存碎片化           • 内核崩溃            • 带宽饱和            │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 7.2 Xid 错误详解

Xid 错误是 NVIDIA GPU 报告的内核级错误，通过 `nvidia-smi` 或 `dmesg` 查看。

```bash
# 查看 Xid 错误
nvidia-smi -q -l SUPPORTED_CLOCKS
nvidia-smi -q -d PERFORMANCE

# 查看最近 Xid 错误
dmesg | grep -i "nvidia\|xid\|nvld"

# 常见 Xid 错误码及含义
# ════════════════════════════════════════════════════════════════════
# Xid 13  → GPU 引擎错误（计算相关）
# Xid 45  → 页面 retirement 失败
# Xid 46  → GPU power bridge request failed
# Xid 47  → GPU voltage edge error
# Xid 48  → GPU video ROM corruption detected
# Xid 49  → GPU temperature too high
# Xid 63  → GPU memory page retirement failed
# Xid 64  → GPU double bit ECC error
# Xid 65  → GPU memory address error
# Xid 68  → GPU video playback engine error
# Xid 69  → GPU视频帧计时错误
# Xid 79  → GPU kernel mode error
# Xid 99  → GPU temperature threshold
# Xid 100 → GPU power maintenance action required
```

### 7.3 OOM (显存溢出) 诊断

```bash
# 查看显存使用情况
nvidia-smi

# 输出示例
# +-----------------------------------------------------------------------------+
# | GPU 0      GPU-util    Memory-Usage      |  Temp  Power  Cached-Memory     |
# |                    85%     76GB / 80GB     |   65C  320W   32MB / 32056MB   |
# +-----------------------------------------------------------------------------+

# 查看显存占用最大的进程
nvidia-smi pmon -c 1

# 使用 nvidia-settings 查看显存详情
nvidia-settings -q BaseMosaic -q 4090

# Python 显存泄漏检测
import torch
print(torch.cuda.memory_summary(device=0))
print(f"Allocated: {torch.cuda.memory_allocated()/1e9:.2f} GB")
print(f"Cached: {torch.cuda.memory_reserved()/1e9:.2f} GB")

# 清理显存
torch.cuda.empty_cache()
torch.cuda.synchronize()
```

### 7.4 多机多卡通信故障排查

```bash
# 1. 检查物理连接
## IB 网卡
ibstat
ibnetdiscover
ibping -a  # 连通性测试

## 以太网
ethtool eth0  # 检查网卡状态
ping <节点 IP>  # 连通性测试

# 2. 检查 NCCL 配置
export NCCL_DEBUG=INFO
export NCCL_DEBUG_SUBSYS=NET,GRAPH

# 运行 NCCL 测试
./build/all_reduce_perf -b 8 -e 128M -f 2 -g 8

# 3. 常见 NCCL 错误
# ════════════════════════════════════════════════════════════════════
# NCCL WARN Call to cuInit returned error 999  → CUDA 未初始化
# NCCL WARN Call to NCCL group failed         → 通信组初始化失败
# NCCL WARN Bootstrap : Connection closed by peer → 网络连接问题
# NCCL WARN GdrCopy/rdma failed                → GPUDirect RDMA 问题
# NCCL WARN NCCL result is unrecoverable       → 不可恢复错误

# 4. 检查 NVLink/NVSwitch
nvidia-smi nvlink -s  # 查看 NVLink 状态
nvidia-smi topo -m  # 查看 GPU 拓扑

# 5. 网络延迟测试
# IB 延迟
ib_send_lat
# 以太网延迟
netperf -H <节点 IP>
```

### 7.5 故障恢复流程

```
┌─────────────────────────────────────────────────────────────────────┐
│                      GPU 故障恢复流程                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  故障检测                                                             │
│     │                                                                │
│     ▼                                                                │
│  ┌───────────────────────┐                                          │
│  │  告警触发             │                                          │
│  │  • Grafana 告警       │                                          │
│  │  • 日志异常           │                                          │
│  │  • 健康检查失败       │                                          │
│  └───────────┬───────────┘                                          │
│              │                                                       │
│              ▼                                                        │
│  ┌───────────────────────┐                                          │
│  │  初步诊断             │                                          │
│  │  • nvidia-smi 检查    │                                          │
│  │  • dmesg 日志         │                                          │
│  │  • 进程状态           │                                          │
│  └───────────┬───────────┘                                          │
│              │                                                       │
│      ┌───────┴───────┐                                              │
│      ▼               ▼                                              │
│  ┌─────────┐   ┌─────────┐                                         │
│  │  软件   │   │  硬件   │                                         │
│  │  故障   │   │  故障   │                                         │
│  └───┬─────┘   └───┬─────┘                                         │
│      │             │                                                 │
│      ▼             ▼                                                 │
│  ┌─────────┐   ┌─────────┐                                         │
│  │ • 重启  │   │ • 检查  │                                         │
│  │   容器  │   │   物理  │                                         │
│  │ • 重启  │   │   连接  │                                         │
│  │   进程  │   │         │                                         │
│  └────┬────┘   └────┬────┘                                         │
│       │             │                                                 │
│       ▼             ▼                                                 │
│  ┌─────────┐   ┌─────────┐                                         │
│  │  恢复   │   │  恢复   │                                         │
│  │  成功   │   │  成功   │                                         │
│  └────┬────┘   └────┬────┘                                         │
│       │             │                                                 │
│       └──────┬──────┘                                              │
│              ▼                                                       │
│  ┌───────────────────────┐                                          │
│  │  验证 & 记录           │                                          │
│  │  • 健康检查            │                                          │
│  │  • 更新工单           │                                          │
│  │  • 根因分析           │                                          │
│  └───────────────────────┘                                          │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 7.6 自动化健康检查脚本

```python
#!/usr/bin/env python3
"""
GPU Health Check Script
"""
import subprocess
import json
import time
from datetime import datetime

def run_command(cmd):
    result = subprocess.run(
        cmd, shell=True, capture_output=True, text=True
    )
    return result.stdout.strip()

def check_gpu_status():
    """检查 GPU 状态"""
    output = run_command("nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw,power.limit,ecc.errors.single.bit,ecc.errors.double.bit --format=csv")
    lines = output.split('\n')[1:]  # 跳过标题行

    results = []
    for line in lines:
        if line:
            parts = [x.strip() for x in line.split(',')]
            gpu_info = {
                'index': int(parts[0]),
                'name': parts[1],
                'temperature': int(parts[2]),
                'utilization': int(parts[3]),
                'memory_used': int(parts[4].split()[0]),
                'memory_total': int(parts[5].split()[0]),
                'power_draw': int(parts[6].split()[0]),
                'power_limit': int(parts[7].split()[0]),
                'ecc_sbe': int(parts[8]),
                'ecc_dbe': int(parts[9]),
                'timestamp': datetime.now().isoformat()
            }
            results.append(gpu_info)
    return results

def check_xid_errors():
    """检查 Xid 错误"""
    output = run_command("nvidia-smi -q -d PERFORMANCE")
    errors = []
    if 'Xid' in output:
        # 提取 Xid 错误
        for line in output.split('\n'):
            if 'Xid' in line and 'Value' in line:
                errors.append(line.strip())
    return errors

def health_check_report():
    """生成健康检查报告"""
    print("=" * 60)
    print(f"GPU Health Check - {datetime.now()}")
    print("=" * 60)

    gpus = check_gpu_status()
    xid_errors = check_xid_errors()

    all_healthy = True
    for gpu in gpus:
        print(f"\nGPU {gpu['index']}: {gpu['name']}")
        print(f"  Temperature:    {gpu['temperature']}°C", "⚠️  高" if gpu['temperature'] > 80 else "✅")
        print(f"  Utilization:    {gpu['utilization']}%")
        print(f"  Memory:        {gpu['memory_used']}/{gpu['memory_total']} MB",
              "⚠️  紧张" if gpu['memory_used']/gpu['memory_total'] > 0.9 else "✅")

        memory_percent = gpu['memory_used'] / gpu['memory_total']
        if gpu['temperature'] > 85 or memory_percent > 0.95 or gpu['ecc_dbe'] > 0:
            all_healthy = False

    if xid_errors:
        print("\n⚠️  Xid Errors Detected:")
        for error in xid_errors:
            print(f"  {error}")
        all_healthy = False

    print("\n" + "=" * 60)
    if all_healthy:
        print("✅ All GPUs Healthy")
    else:
        print("⚠️  Issues Detected - Action Required")
    print("=" * 60)

    return all_healthy

if __name__ == "__main__":
    healthy = health_check_report()
    exit(0 if healthy else 1)
```

---

## 8. 国产 GPU 运维

### 8.1 昇腾 (Ascend) NPU

华为昇腾 NPU 是国产 AI 加速芯片，支持 MindSpore、PyTorch、TensorFlow 等框架。

```
┌─────────────────────────────────────────────────────────────────────┐
│                      昇腾 NPU 架构                                   │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  昇腾 910 架构:                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │                                                              │   │
│  │  ┌─────────────────────────────────────────────────────┐   │   │
│  │  │                   Da Vinci Core                     │   │   │
│  │  │  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐│   │   │
│  │  │  │ Vector  │  │ Cube    │  │ Scalar  │  │ Scalar  ││   │   │
│  │  │  │ Unit    │  │ Unit    │  │ Unit    │  │ Unit    ││   │   │
│  │  │  │         │  │ (矩阵)   │  │ (标量)  │  │ (标量)  ││   │   │
│  │  │  └─────────┘  └─────────┘  └─────────┘  └─────────┘│   │   │
│  │  │                                                      │   │   │
│  │  │  • Vector:  向量运算                                 │   │   │
│  │  │  • Cube:    矩阵运算 (类似 Tensor Core)              │   │   │
│  │  │  • Scalar:  控制流                                  │   │   │
│  │  └─────────────────────────────────────────────────────┘   │   │
│  │                                                              │   │
│  │  ┌───────────────┐    ┌───────────────┐                   │   │
│  │  │   HBM 32GB    │    │   HBM 32GB    │  ← 高带宽内存      │   │
│  │  └───────────────┘    └───────────────┘                   │   │
│  │                                                              │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│  昇腾 910 参数:                                                      │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  架构:     Da Vinci V2                                      │   │
│  │  算力:     FP16 256 TFLOPS / INT8 512 TOPS                 │   │
│  │  显存:     32GB HBM2                                        │   │
│  │  带宽:     512 GB/s                                         │   │
│  │  TDP:     310W                                              │   │
│  │  Die Size: 800 mm²                                          │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### 8.1.1 昇腾运维命令

```bash
# 昇腾设备管理 (ACL)
ascend-dmi -info           # 查看设备信息
ascend-dmi -top            # 实时监控
ascend-dmi -i <device-id>  # 单设备详情

# 查看 NPU 状态
npu-smi info               # 所有 NPU 状态
npu-smi info -i 0          # 单 NPU 详情
npu-smi info -t <type>     # 指定类型信息

# 常见 npu-smi 命令
npu-smi info -i 0 -c       # 计算利用率
npu-smi info -i 0 -m       # 显存使用
npu-smi info -i 0 -t       # 温度
npu-smi info -i 0 -p       # 功率

# 昇腾日志
cat /var/log/npu/slog/device-0/slog.log
cat /var/log/npu/slog/device-0/host-0/slog.log

# MindStudio 日志
cat /var/log/npu/ascend_seclog/ascend_daemon_*
```

#### 8.1.2 昇腾 PyTorch 适配

```python
# 安装 CANN (Compute Architecture for Neural Networks)
# https://www.hiascend.com/

# PyTorch 昇腾后端
import torch
import torch_npu  # 昇腾 PyTorch 插件

# 检查 NPU 是否可用
print(f"NPU available: {torch.npu.is_available()}")
print(f"NPU device count: {torch.npu.device_count()}")

# 将模型和数据移到 NPU
device = torch.npu.set_device(0)
model = model.npu()  # 或 model.to('npu:0')
data = data.npu()

# 训练代码保持不变
output = model(data)
loss = criterion(output, target)
loss.backward()
optimizer.step()
```

### 8.2 昆仑芯 (Kunlun)

百度昆仑芯是国产 AI 芯片，已在百度内部大规模部署。

```bash
# 昆仑芯驱动
# 安装 SDK
pip install kunlun-ai-sdk

# 查看设备信息
kl-util info
kl-util monitor

# 昆仑芯训练
python -m kunlun train --config config.yaml
```

### 8.3 国产 GPU 运维检查清单

```
┌─────────────────────────────────────────────────────────────────────┐
│                  国产 GPU 运维检查清单                                │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  日常检查:                                                           │
│  □ 硬件状态监控 (温度、功率、风扇)                                    │
│  □ 驱动版本检查                                                      │
│  □ 显存使用率                                                        │
│  □ 计算任务状态                                                      │
│  □ 日志异常检查                                                      │
│                                                                      │
│  周度检查:                                                           │
│  □ 硬件健康状态                                                      │
│  □ ECC 错误计数                                                     │
│  □ 性能基线对比                                                      │
│  □ 固件版本检查                                                      │
│                                                                      │
│  故障处理:                                                           │
│  □ 温度过高 → 检查散热系统、风扇转速                                  │
│  □ 计算错误 → 检查驱动、日志、CUDA 错误码                           │
│  □ 显存不足 → 优化 batch size、清理缓存                              │
│  □ 通信失败 → 检查网络、NVLink、IB 状态                             │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 附录

### A. 常用 GPU 运维命令速查

```bash
# nvidia-smi 系列
nvidia-smi                          # 基本状态
nvidia-smi dmon -s umt            # 监控 GPU
nvidia-smi pmon -c 1              # 监控进程
nvidia-smi topo -m                # GPU 拓扑
nvidia-smi nvlink -s              # NVLink 状态
nvidia-smi -q                      # 详细信息

# DCGM 系列
dcgmi discovery -l                 # 发现 GPU
dcgmi dmon -s u,m,t,p             # 监控指标
dcgmi health -g all               # 健康检查
dcgmi ecc -g 0 -d 0              # ECC 错误

# 系统命令
nvidia-container-cli info         # Docker GPU 支持
nvidia-container-runtime version   # 容器运行时版本

# 监控脚本
watch -n 1 nvidia-smi            # 每秒刷新
nvidia-smi --query-gpu=... --format=csv  # 自定义查询
```

### B. 参考资料

- [NVIDIA DCGM 文档](https://docs.nvidia.com/datacenter/dcgm/)
- [NVIDIA GPU Operator](https://docs.nvidia.com/datacenter/dcgm/user-guide/feature-overview.html)
- [Kubernetes GPU 调度](https://docs.nvidia.com/datacenter/kubernetes/gpu-operator/)
- [NCCL 文档](https://docs.nvidia.com/deeplearning/nccl/)
- [DeepSpeed](https://www.deephomarepo.dev/)
- [PyTorch FSDP](https://pytorch.org/tutorials/intermediate/FSDP_tutorial.html)
- [昇腾 CANN 文档](https://www.hiascend.com/document/)
