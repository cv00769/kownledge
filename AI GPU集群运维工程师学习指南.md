# AI GPU 集群运维工程师 - 完整学习指南

> 本文档为 AI GPU 集群运维工程师岗位的系统化学习路线图，涵盖 Linux 运维、GPU 基础、容器化、K8s 调度、大模型部署、监控告警等核心技能。

---

## 目录

- [一、Linux 运维基础（GPU 运维主战场）](#一linux-运维基础gpu-运维主战场)
- [二、Python 基础（运维脚本）](#二python-基础运维脚本)
- [三、GPU 基础概念（面试高频）](#三gpu-基础概念面试高频)
- [四、NVIDIA 生态栈（运维核心）](#四nvidia-生态栈运维核心)
- [五、容器与 Kubernetes GPU 调度](#五容器与-kubernetes-gpu-调度)
- [六、大模型部署运维（岗位核心业务）](#六大模型部署运维岗位核心业务)
- [七、监控可观测体系（SRE 必备）](#七监控可观测体系sre-必备)
- [八、网络知识（多机集群必备）](#八网络知识多机集群必备)
- [九、云厂商 GPU（面试加分）](#九云厂商-gpu-面试加分)
- [十、项目实操清单（简历关键）](#十项目实操清单简历关键)
- [十一、面试高频考点清单](#十一面试高频考点清单)
- [十二、学习优先级与时间规划](#十二学习优先级与时间规划)
- [十三、推荐学习资源汇总](#十三推荐学习资源汇总)

---

## 一、Linux 运维基础（GPU 运维主战场）

### 1.1 必会系统命令

| 命令 | 用途 | 示例 |
|------|------|------|
| `top/htop` | 查看 CPU/内存占用 | `htop`（更友好） |
| `free -h` | 查看内存使用 | `free -h -m` |
| `df -h` | 查看磁盘使用 | `df -h /` |
| `iostat` | 查看 IO 状态 | `iostat -x 1` |
| `vmstat` | 查看虚拟内存 | `vmstat 1` |
| `sar` | 系统性能历史 | `sar -u 1 5` |
| `nproc` | 查看 CPU 核数 | `nproc` |
| `lscpu` | 查看 CPU 详情 | `lscpu \| grep CPU` |

### 1.2 GPU 专用命令

```bash
# 基础查看
nvidia-smi

# 实时监控（每秒刷新）
nvidia-smi dmon -s umt

# 详细查询
nvidia-smi -q

# 查看特定 GPU
nvidia-smi -i 0

# 查询指定指标（CSV 格式）
nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw --format=csv

# 查看 GPU 拓扑
nvidia-smi topo -m

# 查看 NVLink 状态
nvidia-smi nvlink -s
```

### 1.3 进程排查

```bash
# 查看 GPU 占用进程
nvidia-smi

# 查看具体进程 GPU 占用
nvidia-smi pmon -c 1

# 强制结束进程（当显存泄漏时）
kill -9 <PID>

# 查看进程树
pstree -p <PID>

# 查看进程打开的文件
lsof -p <PID>
```

### 1.4 系统调优

```bash
# 查看当前限制
ulimit -a

# 修改最大文件描述符（临时）
ulimit -n 65535

# 永久修改 /etc/security/limits.conf
cat >> /etc/security/limits.conf << EOF
* soft nofile 65535
* hard nofile 65535
* soft nproc 65535
* hard nproc 65535
EOF

# 查看内核参数
sysctl -a

# 关闭 swap（GPU 场景建议）
swapoff -a
# 永久关闭 /etc/fstab

# 关闭透明大页（THP，避免内存碎片）
echo never > /sys/kernel/mm/transparent_hugepage/enabled
echo never > /sys/kernel/mm/transparent_hugepage/defrag

# 永久关闭（systemd service）
```

### 1.5 日志排查

```bash
# 查看内核日志（GPU 硬件报错）
dmesg | grep -i nvidia
dmesg | grep -i cuda
dmesg | grep -i xid

# 查看系统日志
journalctl -u nvidia-driver -n 100
journalctl -b -u docker

# 查看 CUDA 错误日志
cat /var/log/cuda-installer.log

# OOM 相关
dmesg | grep -i oom
dmesg | grep -i outofmemory
```

### 1.6 服务管理（systemd）

```bash
# 创建一个 GPU 监控服务
cat > /etc/systemd/system/gpu-monitor.service << EOF
[Unit]
Description=GPU Monitor Service
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/gpu_monitor.sh
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# 启用服务
systemctl daemon-reload
systemctl enable gpu-monitor
systemctl start gpu-monitor
systemctl status gpu-monitor
```

### 1.7 Shell 脚本示例

```bash
#!/bin/bash
# GPU 状态巡检脚本

LOG_FILE="/var/log/gpu_check.log"
ALERT_THRESHOLD=85  # 温度告警阈值

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a $LOG_FILE
}

check_gpu() {
    log "===== GPU 巡检开始 ====="
    
    # 获取 GPU 数量
    GPU_COUNT=$(nvidia-smi --query-gpu=gpu_name --format=csv,noheader | wc -l)
    log "检测到 $GPU_COUNT 个 GPU"
    
    for i in $(seq 0 $((GPU_COUNT-1))); do
        TEMP=$(nvidia-smi -i $i --query-gpu=temperature.gpu --format=csv,noheader)
        MEM_USED=$(nvidia-smi -i $i --query-gpu=memory.used --format=csv,noheader)
        MEM_TOTAL=$(nvidia-smi -i $i --query-gpu=memory.total --format=csv,noheader)
        GPU_UTIL=$(nvidia-smi -i $i --query-gpu=utilization.gpu --format=csv,noheader)
        
        log "GPU $i: 温度=${TEMP}°C, 显存=${MEM_USED}/${MEM_TOTAL}, 利用率=${GPU_UTIL}"
        
        if [ "$TEMP" -gt "$ALERT_THRESHOLD" ]; then
            log "⚠️  警告: GPU $i 温度过高！"
        fi
    done
    
    log "===== GPU 巡检完成 ====="
}

# 立即执行一次
check_gpu

# 添加到 crontab 每 5 分钟执行
# */5 * * * * /usr/local/bin/gpu_check.sh
```

---

## 二、Python 基础（运维脚本）

### 2.1 学习重点

> **不需要深度学习算法，重点是运维脚本和能看懂开源项目代码。**

| 技能 | 用途 | 学习优先级 |
|------|------|----------|
| `subprocess` | 调用系统命令 | ⭐⭐⭐⭐⭐ |
| 文件操作 | 读取配置文件、日志 | ⭐⭐⭐⭐⭐ |
| 正则表达式 | 日志解析 | ⭐⭐⭐⭐ |
| `requests` | 调用 API、告警通知 | ⭐⭐⭐⭐ |
| 日志库 | 脚本日志记录 | ⭐⭐⭐ |

### 2.2 subprocess 调用系统命令

```python
import subprocess
import re

def get_gpu_info():
    """获取 GPU 信息"""
    try:
        result = subprocess.run(
            ['nvidia-smi', '--query-gpu=index,name,temperature.gpu,memory.used,memory.total,utilization.gpu',
             '--format=csv,noheader,nounits'],
            capture_output=True,
            text=True,
            check=True
        )
        
        gpus = []
        for line in result.stdout.strip().split('\n'):
            if line:
                idx, name, temp, mem_used, mem_total, util = line.split(', ')
                gpus.append({
                    'index': idx,
                    'name': name.strip(),
                    'temperature': int(temp),
                    'memory_used': int(mem_used),
                    'memory_total': int(mem_total),
                    'utilization': int(util)
                })
        return gpus
    except subprocess.CalledProcessError as e:
        print(f"执行失败: {e}")
        return []

def kill_gpu_process(pid):
    """强制结束 GPU 进程"""
    try:
        subprocess.run(['kill', '-9', str(pid)], check=True)
        print(f"进程 {pid} 已终止")
    except subprocess.CalledProcessError as e:
        print(f"终止进程失败: {e}")

# 使用示例
if __name__ == '__main__':
    gpus = get_gpu_info()
    for gpu in gpus:
        print(f"GPU {gpu['index']}: {gpu['name']}")
        print(f"  温度: {gpu['temperature']}°C")
        print(f"  显存: {gpu['memory_used']}MB / {gpu['memory_total']}MB")
        print(f"  利用率: {gpu['utilization']}%")
```

### 2.3 GPU 监控采集脚本

```python
import subprocess
import time
import json
from datetime import datetime
from prometheus_client import Counter, Gauge, start_http_server

# 定义 Prometheus 指标
GPU_TEMPERATURE = Gauge('gpu_temperature', 'GPU temperature in Celsius', ['gpu_index'])
GPU_MEMORY_USED = Gauge('gpu_memory_used', 'GPU memory used in MB', ['gpu_index'])
GPU_MEMORY_TOTAL = Gauge('gpu_memory_total', 'GPU memory total in MB', ['gpu_index'])
GPU_UTILIZATION = Gauge('gpu_utilization', 'GPU utilization percentage', ['gpu_index'])

def collect_gpu_metrics():
    """采集 GPU 指标"""
    try:
        result = subprocess.run(
            ['nvidia-smi', '--query-gpu=index,temperature.gpu,memory.used,memory.total,utilization.gpu',
             '--format=csv,noheader,nounits'],
            capture_output=True,
            text=True,
            check=True
        )
        
        for line in result.stdout.strip().split('\n'):
            if line:
                idx, temp, mem_used, mem_total, util = line.split(', ')
                idx = idx.strip()
                
                GPU_TEMPERATURE.labels(gpu_index=idx).set(float(temp))
                GPU_MEMORY_USED.labels(gpu_index=idx).set(float(mem_used))
                GPU_MEMORY_TOTAL.labels(gpu_index=idx).set(float(mem_total))
                GPU_UTILIZATION.labels(gpu_index=idx).set(float(util))
                
    except subprocess.CalledProcessError as e:
        print(f"采集失败: {e}")

if __name__ == '__main__':
    # 启动 Prometheus HTTP 服务器
    start_http_server(8000)
    print("GPU Exporter started on :8000")
    
    # 每 5 秒采集一次
    while True:
        collect_gpu_metrics()
        time.sleep(5)
```

### 2.4 Prometheus Exporter 示例

```python
from prometheus_client import REGISTRY, generate_latest, CONTENT_TYPE_LATEST
from http.server import HTTPServer, BaseHTTPRequestHandler
import subprocess

class MetricsHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/metrics':
            # 采集指标
            output = subprocess.run(
                ['nvidia-smi', '--query-gpu=index,utilization.gpu,memory.used,memory.total,temperature.gpu',
                 '--format=csv,noheader,nounits'],
                capture_output=True,
                text=True
            ).stdout
            
            # 生成 Prometheus 格式输出
            metrics = "# HELP nvidia_gpu_utilization GPU 利用率\n"
            metrics += "# TYPE nvidia_gpu_utilization gauge\n"
            
            for line in output.strip().split('\n'):
                if line:
                    idx, util, mem_used, mem_total, temp = line.split(', ')
                    metrics += f'nvidia_gpu_utilization{{gpu="{idx.strip()}"}} {util.strip()}\n'
            
            self.send_response(200)
            self.send_header('Content-Type', CONTENT_TYPE_LATEST)
            self.end_headers()
            self.wfile.write(metrics.encode())
        else:
            self.send_response(404)
            self.end_headers()

if __name__ == '__main__':
    server = HTTPServer(('0.0.0.0', 9400), MetricsHandler)
    print("GPU Exporter listening on :9400")
    server.serve_forever()
```

---

## 三、GPU 基础概念（面试高频）

### 3.1 CUDA 基础概念

#### CUDA 核心组件关系

```
┌─────────────────────────────────────────────────────────────────────┐
│                    CUDA 版本体系三剑客                               │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  1. NVIDIA Driver（驱动）                                           │
│     ├── 操作系统内核模块，负责硬件通信                               │
│     ├── 决定能使用的最高 CUDA Runtime 版本                          │
│     └── 查看: nvidia-smi 左上角 "Driver Version"                   │
│                                                                      │
│  2. CUDA Toolkit（开发工具包）                                      │
│     ├── nvcc 编译器、CUDA 库、头文件                                │
│     ├── 编译期使用                                                  │
│     └── 查看: nvcc --version                                        │
│                                                                      │
│  3. CUDA Runtime（运行时）                                          │
│     ├── 应用程序运行时依赖                                           │
│     ├── 由 PyTorch/TensorFlow 等调用                                │
│     └── 查看: torch.version.cuda                                    │
│                                                                      │
│  版本兼容规则:                                                       │
│  ┌─────────────────────────────────────────────────────────────┐   │
│  │  Driver Version >= CUDA Toolkit Version                    │   │
│  │  PyTorch 的 CUDA Runtime <= Driver 支持的最高版本           │   │
│  └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

#### cuDNN 与 TensorRT

| 组件 | 作用 | 运维关注点 |
|------|------|----------|
| **cuDNN** | CUDA 深度神经网络库，提供优化过的 CNN、Pooling 等算子 | 版本兼容性，升级时注意与 CUDA/TensorFlow 匹配 |
| **TensorRT** | 高性能推理优化引擎，将模型转为 TensorRT 格式 | 模型转换、推理部署、INT8/FP16 优化 |

#### 版本兼容矩阵

```
┌─────────────────────────────────────────────────────────────────────┐
│                    NVIDIA 版本兼容查询                               │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  官方文档: https://docs.nvidia.com/deploy/cuda-compatibility/        │
│                                                                      │
│  快速查询命令:                                                       │
│  nvidia-smi                                                         │
│  +----------------------------------------------------------------+ │
│  | NVIDIA-SMI 535.154.05   Driver Version: 535.154.05  ...      | │
│  |                        CUDA Version: 12.2                       | │
│  +----------------------------------------------------------------+ │
│  ↑                                                                  │ │
│  这个 12.2 是 Driver 支持的最高 CUDA 版本，不是已安装的 Toolkit       │
│                                                                      │
│  查看已安装 CUDA:                                                    │
│  nvcc --version                                                     │
│  +----------------------------------------------------------------+ │
│  | nvcc: NVIDIA (R) Cuda compiler driver                          | │
│  | Cuda compilation tools, release 11.8, V11.8.90                | │
│  +----------------------------------------------------------------+ │
│                                                                      │
│  查看 PyTorch CUDA 版本:                                             │
│  python -c "import torch; print(torch.version.cuda)"                │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 3.2 GPU 硬件知识

#### 显存、算力、带宽

| 指标 | 说明 | 示例（A100 80GB） |
|------|------|------------------|
| **显存（VRAM）** | GPU 专用内存，存储模型权重、激活值 | 80GB HBM2e |
| **算力（SM）** | Streaming Multiprocessor，GPU 基本计算单元 | 108 SM |
| **CUDA Core** | 基本执行单元 | 6912 个 |
| **Tensor Core** | 矩阵乘法专用单元 | 432 个 |
| **带宽** | HBM 内存带宽 | 2TB/s |
| **PCIe 带宽** | GPU-CPU 通信 | 64GB/s (PCIe 4.0) |
| **NVLink 带宽** | GPU 间高速互联 | 600GB/s (A100) |

#### 常见 GPU 型号对比

| 型号 | 显存 | 带宽 | TDP | 适用场景 |
|------|------|------|-----|----------|
| RTX 4090 | 24GB | 1TB/s | 450W | 开发测试 |
| A100 40GB | 40GB | 1.6TB/s | 400W | 小规模训练/推理 |
| A100 80GB | 80GB | 2TB/s | 400W | 大模型训练 |
| H100 | 80GB | 3.35TB/s | 700W | LLM 训练 |
| H200 | 141GB | 4.8TB/s | 700W | 大模型推理 |
| L40S | 48GB | 864GB/s | 350W | 推理部署 |

### 3.3 常见故障与报错

#### GPU 无法识别

```bash
# 检查驱动状态
systemctl status nvidia-driver
lsmod | grep nvidia

# 检查 GPU 硬件
nvidia-smi

# 常见原因
# 1. 驱动未安装/损坏
# 2. GPU 掉卡（看 dmesg）
# 3. PCIe 接触不良
# 4. 电源不足

# 排查步骤
dmesg | grep -i nvidia
lspci | grep -i nvidia
```

#### CUDA 初始化失败

```python
# 常见错误
# CUDA error: no CUDA-capable device is detected

# 排查
import torch
print(torch.cuda.is_available())
print(torch.cuda.device_count())
print(torch.cuda.get_device_name(0))
```

#### 显存 OOM（Out of Memory）

```
# 错误信息
# CUDA out of memory. Tried to allocate 20.00 MiB (GPU 0; 79.35 GiB total capacity)

# 原因
# 1. 模型过大，单卡放不下
# 2. Batch size 过大
# 3. 显存泄漏（进程没释放）
# 4. 前面的进程占用了显存

# 解决方案
# 1. 减小 batch_size
# 2. 使用模型并行
# 3. 量化模型 (INT8/INT4)
# 4. 清理占用进程
nvidia-smi
kill -9 <PID>
```

#### 进程僵尸占用 GPU

```bash
# 查看占用 GPU 的进程
nvidia-smi

# 某些进程显示 (pid Not Found)，但显存不释放
# 原因：进程异常退出，但没正确释放 GPU 资源

# 解决方案
# 1. 重启 Docker 服务
sudo systemctl restart docker

# 2. 重置 GPU（万不得已）
nvidia-smi --gpu-reset
```

#### ECC 错误

```bash
# ECC (Error Correcting Code) 内存错误检测
nvidia-smi -q -d ECC

# 查看 ECC 错误计数
dcgmi ecc -g 0 -d 0  # 单比特错误（可纠正）
dcgmi ecc -g 0 -d 1  # 双比特错误（不可纠正，需更换 GPU）
```

### 3.4 多卡与 NCCL

```
┌─────────────────────────────────────────────────────────────────────┐
│                    多卡通信架构                                      │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  单机多卡（卡间通信）                                               │
│  ─────────────────────                                              │
│  GPU 0 ←→ GPU 1 ←→ GPU 2 ←→ GPU 3                                │
│    ↑_________________________________↑                              │
│              NVLink (首选) / PCIe (次选)                            │
│                                                                      │
│  多机多卡（跨主机通信）                                             │
│  ─────────────────────                                              │
│  Node 0                           Node 1                            │
│  ┌─────────┐                    ┌─────────┐                        │
│  │GPU0 GPU1│                    │GPU0 GPU1│                        │
│  └────┬────┘                    └────┬────┘                        │
│       └──────────┬───────────────────┘                            │
│                  ↓                                                  │
│          RDMA 网络 (InfiniBand / RoCE)                              │
│          延迟: 1-5 微秒                                            │
│          带宽: 100-400 Gbps                                        │
│                                                                      │
│  NCCL (NVIDIA Collective Communications Library)                    │
│  ├── AllReduce: 求和后同步到所有 GPU                              │
│  ├── AllGather: 收集所有 GPU 数据                                  │
│  ├── Broadcast: 从一个 GPU 广播到所有                              │
│  └── 点对点通信: 一个 GPU 发送数据到另一个                          │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 四、NVIDIA 生态栈（运维核心）

### 4.1 NVIDIA Driver

```bash
# 查看当前驱动版本
nvidia-smi

# Ubuntu 安装驱动
sudo apt update
sudo apt install nvidia-driver-535

# 或者用 GPU Operator 自动管理（推荐）
helm install nvidia/gpu-operator -n gpu-operator --create-namespace

# 驱动升级
sudo apt upgrade nvidia-driver-535

# 驱动回滚（如新驱动有问题）
sudo apt install nvidia-driver-530

# 桌面驱动 vs 服务器驱动
# 服务器驱动: 长期支持，更稳定，优化数据中心负载
# 桌面驱动: 包含额外显示功能
# GPU 服务器场景用服务器驱动
```

### 4.2 CUDA Toolkit 多版本共存

```bash
# 安装 CUDA Toolkit（以 11.8 为例）
wget https://developer.download.nvidia.com/compute/cuda/11.8.0/local_installers/cuda_11.8.0_520.61.05_linux.run
sudo sh cuda_11.8.0_520.61.05_linux.run

# 多版本切换（update-alternatives）
sudo update-alternatives --install /usr/local/cuda cuda /usr/local/cuda-11.8 100
sudo update-alternatives --install /usr/local/cuda cuda /usr/local/cuda-12.2 200
sudo update-alternatives --config cuda

# 设置默认 CUDA 版本
echo 'export PATH=/usr/local/cuda/bin:$PATH' >> ~/.bashrc
echo 'export LD_LIBRARY_PATH=/usr/local/cuda/lib64:$LD_LIBRARY_PATH' >> ~/.bashrc
source ~/.bashrc

# 验证
nvcc --version
```

### 4.3 cuDNN 安装

```bash
# 下载 cuDNN（需要 NVIDIA 账号）
# https://developer.nvidia.com/cudnn

# 安装 cuDNN（tar 包方式）
tar -xzvf cudnn-linux-x86_64-8.9.0.131_cuda11-archive.tar.xz
sudo cp cudnn-*-archive/include/* /usr/local/cuda/include/
sudo cp cudnn-*-archive/lib/* /usr/local/cuda/lib64/
sudo chmod a+r /usr/local/cuda/lib64/libcudnn*

# 验证
cat /usr/local/cuda/include/cudnn_version.h | grep CUDNN_MAJOR -A 2
```

### 4.4 DCGM（Data Center GPU Manager）

> **企业集群必用**，生产环境 GPU 监控标准方案

```bash
# 安装 DCGM
sudo apt-get install datacenter-gpu-manager

# 基本命令
dcgmi discovery -l                    # 发现所有 GPU
dcgmi dmon -s u,m,t,p               # 监控利用、显存、温度、功率
dcgmi health -g all                  # 健康检查
dcgmi diag -g 0 -r 1               # 诊断 GPU 0

# DCGM Exporter（Prometheus 集成）
docker run -d --gpus all \
    --rm -p 9400:9400 \
    --cap-add SYS_ADMIN \
    nvcr.io/nvidia/k8s/dcgm-exporter:3.3.0-3.1.1-ubuntu22.04
```

### 4.5 NVIDIA Container Toolkit

> **容器内使用 GPU 的必备组件**，K8s GPU 调度依赖这个

```bash
# 安装 nvidia-container-toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
wget https://nvidia.github.io/nvidia-docker/gpgkey
wget https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list
sudo apt-get update
sudo apt-get install nvidia-container-toolkit

# 配置 Docker
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker

# 验证
docker run --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi
```

### 4.6 TensorRT

```bash
# 安装 TensorRT（tar 包）
# 下载: https://developer.nvidia.com/tensorrt/download

tar -xzvf TensorRT-8.6.1.6.Linux.x86_64.tar.gz
export TENSORRT_DIR=$PWD/TensorRT-8.6.1.6
export LD_LIBRARY_PATH=$TENSORRT_DIR/lib:$LD_LIBRARY_PATH

# Python 安装
pip install tensorrt

# 运维关注点
# 1. 模型转换：FP32 → FP16/INT8
# 2. 性能观测：推理延迟、吞吐量
# 3. 兼容性：新模型是否支持
```

---

## 五、容器与 Kubernetes GPU 调度

### 5.1 Docker GPU 使用

```bash
# 基本用法
docker run --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi

# 指定 GPU 数量
docker run --gpus '"device=0,1"' nvidia/cuda:11.8.0-base nvidia-smi

# 指定 GPU 型号
docker run --gpus '"device=0"' --env NVIDIA_VISIBLE_DEVICES=0 nvidia/cuda:11.8.0-base nvidia-smi

# GPU 容器常用基础镜像
# nvidia/cuda:11.8.0-base-ubuntu22.04
# nvidia/cuda:12.1.0-base-ubuntu22.04
# nvidia/pytorch:23.10-py3  (PyTorch + NVIDIA 驱动)
# nvidia/tensorrt:23.10-py3  (TensorRT)
```

### 5.2 K8s GPU 调度核心

#### GPU Operator（生产标准方案）

```bash
# 添加 Helm 仓库
helm repo add nvidia https://helm.ngc.nvidia.com/nvidia
helm repo update

# 安装 GPU Operator
helm install nvidia/gpu-operator \
    --namespace gpu-operator \
    --create-namespace \
    --set driver.enabled=true \
    --set toolkit.enabled=true \
    --set devicePlugin.enabled=true \
    --set dcgm.enabled=true \
    --set dcgmExporter.enabled=true

# 验证安装
kubectl get pods -n gpu-operator
kubectl get nodes -l nvidia.com/gpu  # 查看有 GPU 的节点
```

#### GPU Pod 请求

```yaml
# 基础 GPU 请求
apiVersion: v1
kind: Pod
metadata:
  name: gpu-pod
spec:
  containers:
  - name: gpu-container
    image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
    command: ["nvidia-smi"]
    resources:
      limits:
        nvidia.com/gpu: 1

# 多 GPU 请求
---
apiVersion: v1
kind: Pod
metadata:
  name: multi-gpu-pod
spec:
  containers:
  - name: training
    image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
    resources:
      limits:
        nvidia.com/gpu: 4

# 指定 GPU 型号
---
apiVersion: v1
kind: Pod
metadata:
  name: a100-pod
spec:
  containers:
  - name: inference
    image: vllm/vllm-openai:latest
    resources:
      limits:
        nvidia.com/gpu: 2
  nodeSelector:
    nvidia.com/gpu.product: NVIDIA-A100-SXM4-80GB
  tolerations:
  - key: "nvidia.com/gpu"
    operator: "Exists"
    effect: "NoSchedule"
```

#### GPU 亲和性调度

```yaml
# 将同一训练任务调度到同一节点
apiVersion: v1
kind: Pod
metadata:
  name: distributed-training
spec:
  containers:
  - name: worker
    image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
    resources:
      limits:
        nvidia.com/gpu: 2
  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app: distributed-training
        topologyKey: kubernetes.io/hostname
```

### 5.3 MIG（Multi-Instance GPU）

> **面试高频点**，A100/H100 支持的硬件级 GPU 分区

```
┌─────────────────────────────────────────────────────────────────────┐
│                    A100 MIG 分区方案                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  A100 80GB 可选分区:                                                │
│                                                                      │
│  7 × 1g.10gb: 7 个实例，每个 1 个 SM，10GB 显存                    │
│  3 × 2g.20gb: 3 个实例，每个 2 个 SM，20GB 显存                    │
│  2 × 3g.20gb: 2 个实例，每个 3 个 SM，20GB 显存                    │
│  1 × 4g.40gb: 1 个实例，4 个 SM，40GB 显存                        │
│  1 × 7g.40gb: 1 个实例，7 个 SM，40GB 显存                        │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

```bash
# 启用 MIG 模式
sudo nvidia-smi -i 0 -mig 1

# 创建 MIG 实例
nvidia-smi -i 0 -c 2g.20gb  # 创建 1 个 2g.20gb 实例

# 查看 MIG 实例
nvidia-smi -i 0 -L

# 在 MIG 实例上运行容器
docker run --gpus '"device=MIG 2g.20gb Device"' nvidia/cuda:11.8 nvidia-smi
```

```yaml
# Kubernetes 使用 MIG
# config.yaml (nvidia-device-plugin 配置)
version: v1
mig:
  configDevices:
  - devicePatterns: [1g.10gb]
    name: mig-1g-10gb
  - devicePatterns: [2g.20gb]
    name: mig-2g-20gb

# Pod 请求 MIG 实例
apiVersion: v1
kind: Pod
metadata:
  name: mig-pod
spec:
  containers:
  - name: inference
    image: vllm/vllm-openai:latest
    resources:
      limits:
        nvidia.com/mig-2g.20gb: 1
```

### 5.4 Volcano 调度

> **AI 任务调度框架**，用于训练任务排队、抢占、Gang Scheduling

```bash
# 安装 Volcano
kubectl apply -f https://raw.githubusercontent.com/volcano-sh/volcano/master/installer/volcano-development.yaml

# 创建 Job（ Gang Scheduling - 所有 Pod 同时调度）
apiVersion: batch.volcano.sh/v1alpha1
kind: Job
metadata:
  name: distributed-training
spec:
  minAvailable: 4  # 至少 4 个 Pod 同时成功
  tasks:
  - replicas: 4
    name: worker
    template:
      spec:
        containers:
        - image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
          command:
          - python
          - train.py
          resources:
            limits:
              nvidia.com/gpu: 1
```

### 5.5 K8s GPU 排障

```bash
# Pod 无法调度，查看原因
kubectl describe pod <pod-name>

# 常见问题
# 1. 没有 GPU 节点
kubectl get nodes -l nvidia.com/gpu

# 2. GPU 资源不足
kubectl describe node <node-name> | grep -A 5 "Allocated resources"

# 3. GPU Operator 未安装
kubectl get pods -n gpu-operator

# 4. 容器内 nvidia-smi 失败
kubectl exec <pod-name> -- nvidia-smi

# 5. 驱动问题
kubectl exec <pod-name> -- dmesg | grep -i nvidia
```

---

## 六、大模型部署运维（岗位核心业务）

### 6.1 主流推理框架

#### vLLM（生产首选）

```bash
# 安装
pip install vllm

# 启动服务
python -m vllm.entrypoints.openai.api_server \
    --model meta-llama/Llama-2-7b-chat-hf \
    --gpu-memory-utilization 0.9 \
    --max-model-len 4096 \
    --tensor-parallel-size 2

# Docker 部署
docker run --gpus all \
    -v ~/.cache/huggingface:/root/.cache/huggingface \
    -p 8000:8000 \
    vllm/vllm-openai:latest \
    --model meta-llama/Llama-2-7b-chat-hf
```

**vLLM 关键参数调优：**

| 参数 | 说明 | 调优建议 |
|------|------|----------|
| `--gpu-memory-utilization` | 显存使用比例 | 默认 0.9，太高易 OOM |
| `--max-model-len` | 最大序列长度 | 根据模型和显存调整，过长易 OOM |
| `--tensor-parallel-size` | 张量并行数 | 单卡放不下时增加 |
| `--block-size` | KV Cache 块大小 | 建议 16 或 32 |
| `--max-num-batched-tokens` | 最大批处理 Token 数 | 影响吞吐 |

**vLLM 故障排查：**

```bash
# CUDA OOM
# 原因: max_model_len 过大或 batch_size 过大
# 解决: 减小 max_model_len，或使用更长上下文的量化模型

# CUDA illegal memory access
# 原因: 多实例竞争同一 GPU，或 Tensor 并行配置错误
# 解决: 检查 GPU 分配，确保一个 GPU 只有一个实例

# 服务启动慢
# 原因: 模型加载慢，HuggingFace 下载慢
# 解决: 预先下载模型到本地，或使用 safetensors 格式加速加载
```

#### TGI（Text Generation Inference）

```bash
# Docker 部署
docker run --gpus all \
    -p 3000:80 \
    -v /data:/data \
    ghcr.io/huggingface/text-generation-inference:latest \
    --model-id meta-llama/Llama-2-7b-chat-hf

# API 调用
curl http://localhost:3000/generate \
    -X POST \
    -d '{"inputs": "What is deep learning?", "parameters": {"max_new_tokens": 100}}' \
    -H 'Content-Type: application/json'
```

#### SGLang

```bash
# 安装
pip install sglang

# 启动
python -m sglang.launch_server \
    --model-path meta-llama/Llama-2-7b-chat-hf \
    --port 3000

# 特点: RadixAttention，前缀缓存优化，适合 RAG 场景
```

### 6.2 模型服务架构

```
┌─────────────────────────────────────────────────────────────────────┐
│                    模型服务架构                                       │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│                        请求入口                                      │
│                            ↓                                         │
│                   ┌─────────────┐                                   │
│                   │ Load Balancer│                                   │
│                   └──────┬──────┘                                   │
│                          ↓                                           │
│         ┌───────────────┬┴───────────────┐                          │
│         ↓               ↓                 ↓                          │
│    ┌─────────┐    ┌─────────┐      ┌─────────┐                    │
│    │ vLLM 1  │    │ vLLM 2  │      │ vLLM 3  │                    │
│    │ GPU 0   │    │ GPU 1   │      │ GPU 2   │                    │
│    └─────────┘    └─────────┘      └─────────┘                    │
│                                                                      │
│  PD 分离（Prefill-Decode 分离）:                                     │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐                    │
│  │ Prefill  │ →  │  队列    │ →  │  Decode  │                    │
│  │  节点    │    │          │    │  节点    │                    │
│  │ (计算密集)│    │          │    │ (IO 密集) │                    │
│  └──────────┘    └──────────┘    └──────────┘                    │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 6.3 存储与模型加载

```bash
# 模型大文件存储方案
# 1. 本地 SSD: 小规模，延迟最低
# 2. NFS/共享存储: 多节点共享
# 3. 对象存储 (S3/MinIO): 超大规模，延迟较高

# 模型加载慢排查
# 1. 查看加载时间日志
# 2. 使用 safetensors 格式（比 pickle 快）
# 3. 检查存储 IO: iostat -x 1
# 4. 检查网络存储: ping <nfs-server>

# 预加载模型到内存
nohup python -c "from transformers import AutoModel; AutoModel.from_pretrained('model_name')" &
```

### 6.4 常见问题定位

#### 吞吐量 vs 延迟

| 指标 | 说明 | 优化方向 |
|------|------|----------|
| **TTFT** | 首 Token 时间 | Prefill 优化、KV Cache |
| **TPOT** | 每 Token 时间 | Decode 优化、批处理 |
| **E2E Latency** | 端到端延迟 | 整体架构优化 |

#### 瓶颈定位

```python
# 定位推理瓶颈类型
# 1. GPU 算力瓶颈: GPU 利用率 100%，显存使用高
#    → 模型太复杂，考虑量化或换更强 GPU

# 2. 显存瓶颈: OOM 或显存使用 100%
#    → 减小 batch_size 或 max_model_len

# 3. IO 瓶颈: GPU 利用率低，磁盘/网络 IO 高
#    → 模型预加载，使用更快存储

# 4. 网络瓶颈: 跨机通信延迟高
#    → 检查 RDMA 配置，使用 NVLink
```

### 6.5 简单训练运维

```bash
# DeepSpeed 基本概念
# 1. ZeRO: 显存优化技术，分片optimizer、梯度、参数
# 2. DeepSpeed 调度器: 多机训练管理

# NCCL 报错排查
export NCCL_DEBUG=INFO
export NCCL_DEBUG_SUBSYS=ALL

# 查看 NCCL 通信日志
python train.py 2>&1 | grep NCCL

# 常见 NCCL 错误
# NCCL timeout: 网络问题，检查 IB/RoCE 状态
# NCCL invalid rank: world_size 配置错误
# NCCL connection refused: 防火墙阻止，或节点间不通
```

---

## 七、监控可观测体系（SRE 必备）

### 7.1 Prometheus + Grafana

```
┌─────────────────────────────────────────────────────────────────────┐
│                    GPU 监控架构                                       │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  GPU 节点                                                          │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                │
│  │node-exporter│  │dcgm-exporter│  │vllm-exporter │                │
│  │ :9100       │  │ :9400       │  │ :8000/metrics│                │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘                │
│         │                 │                 │                        │
│         └─────────────────┼─────────────────┘                        │
│                           ↓                                            │
│                    ┌─────────────┐                                   │
│                    │ Prometheus  │                                   │
│                    │   :9090     │                                   │
│                    └──────┬──────┘                                   │
│                           ↓                                            │
│                    ┌─────────────┐                                   │
│                    │  Grafana   │                                   │
│                    │   :3000    │                                   │
│                    └─────────────┘                                   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 7.2 DCGM Exporter 部署

```yaml
# docker-compose.yml
version: '3.8'
services:
  dcgm-exporter:
    image: nvcr.io/nvidia/k8s/dcgm-exporter:3.3.0-3.1.1-ubuntu22.04
    container_name: dcgm-exporter
    network_mode: host
    cap_add:
      - SYS_ADMIN
    restart: unless-stopped
```

### 7.3 Prometheus 告警规则

```yaml
# gpu_alerts.yml
groups:
- name: gpu_alerts
  rules:
  # GPU 温度过高
  - alert: GPUTemperatureHigh
    expr: DCGM_FI_DEV_GPU_TEMP >= 85
    for: 2m
    labels:
      severity: warning
    annotations:
      summary: "GPU {{ $labels.gpu }} 温度过高"
      description: "温度 {{ $value }}°C 超过 85°C"

  # GPU 利用率低
  - alert: GPUUtilizationLow
    expr: DCGM_FI_DEV_GPU_UTIL < 30
    for: 10m
    labels:
      severity: warning
    annotations:
      summary: "GPU {{ $labels.gpu }} 利用率过低"

  # 显存不足
  - alert: GPUMemoryUsageHigh
    expr: DCGM_FI_DEV_FB_USED / DCGM_FI_DEV_FB_FREE > 0.95
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "GPU {{ $labels.gpu }} 显存不足"

  # Xid 错误
  - alert: GPUXidErrors
    expr: DCGM_FI_DEV_XID_ERRORS != 0
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "GPU {{ $labels.gpu }} Xid 错误"
      description: "错误码: {{ $value }}"

  # ECC 错误
  - alert: GPUErrors
    expr: rate(DCGM_FI_DEV_ECC_SBE[5m]) > 0
    for: 5m
    labels:
      severity: warning
    annotations:
      summary: "GPU {{ $labels.gpu }} ECC 单比特错误"

  # GPU 掉卡
  - alert: GPUGone
    expr: absent(DCGM_FI_DEV_GPU_TEMP{gpu="0"})
    for: 1m
    labels:
      severity: critical
    annotations:
      summary: "GPU 0 不可用"
```

### 7.4 GPU 指标理解

| 指标 | 说明 | 正常范围 |
|------|------|----------|
| `DCGM_FI_DEV_GPU_UTIL` | GPU 计算利用率 | 60-100%（推理/训练时）|
| `DCGM_FI_DEV_FB_USED` | 显存使用 | < 95% |
| `DCGM_FI_DEV_GPU_TEMP` | GPU 温度 | < 85°C |
| `DCGM_FI_DEV_POWER_USAGE` | 功率 | < 额定 90% |
| `DCGM_FI_DEV_XID_ERRORS` | Xid 错误 | 0 |
| `DCGM_FI_DEV_ECC_SBE` | 单比特 ECC 错误 | 接近 0 |
| `DCGM_FI_DEV_SM_CLOCK` | SM 时钟频率 | 接近额定频率 |

---

## 八、网络知识（多机集群必备）

### 8.1 RDMA 基础

```
┌─────────────────────────────────────────────────────────────────────┐
│                    RDMA vs TCP/IP                                   │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  TCP/IP:                                                            │
│  CPU → 内核 → 驱动 → 网卡 → ... → 反向复制回来                      │
│  延迟: 50-100 微秒                                                  │
│                                                                      │
│  RDMA:                                                              │
│  GPU Memory ←→ RDMA 网卡（绕过 CPU 和内核）                         │
│  延迟: 1-5 微秒                                                     │
│  带宽: 100-400 Gbps                                                 │
│                                                                      │
│  两种实现:                                                          │
│  ├── InfiniBand: 专用硬件，性能最强                                  │
│  └── RoCEv2: 复用以太网，成本低                                      │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 8.2 NCCL 通信调试

```bash
# 开启 NCCL 调试日志
export NCCL_DEBUG=INFO
export NCCL_DEBUG_SUBSYS=INIT,COLL,PROXY,ENV

# 运行分布式训练
python -m torch.distributed.run --nproc_per_node=4 train.py

# 常见 NCCL 错误
# 1. NCCL timeout
#    原因: 网络不通、节点间时间不同步
#    解决: ping 节点、检查 IB 状态、ntpdate 同步时间

# 2. NCCL invalid rank
#    原因: WORLD_SIZE 与实际 GPU 数不匹配
#    解决: 检查 --nnodes 和 --nproc_per_node

# 3. NCCL connection refused
#    原因: 防火墙、端口被阻
#    解决: iptables -L、检查端口

# NCCL 带宽测试
# 单机
./build/all_reduce_perf -b 8 -e 256MB -f 2 -g 4

# 多机（配置 hostfile）
./build/all_reduce_perf -b 8 -e 256MB -f 2 -g 4 -h hostfile
```

### 8.3 带宽测试工具

```bash
# IB 带宽测试
ib_write_bw

# 延迟测试
ib_write_lat

# NCCL 测试
# 编译 NCCL tests
git clone https://github.com/NVIDIA/nccl.git
cd nccl
make build
./build/tests/perf/cuda/all_reduce_perf

# 网络状态检查
ibstat      # 查看 IB 设备状态
ibnetdiscover  # 发现 IB 网络拓扑
```

---

## 九、云厂商 GPU（面试加分）

### 9.1 阿里云 GPU

| 产品 | 说明 | 适用场景 |
|------|------|----------|
| **ACK GPU** | 容器 Kubernetes 服务 | K8s 部署 |
| **EGS** | 弹性 GPU 服务 | 灵活按需 |
| **ECI** | 弹性容器实例 | Serverless |
| **PAI** |机器学习平台 | 训练平台 |

```bash
# 阿里云 ACK GPU 调度
# 使用 aliyungpu 或 nvidia device plugin

# 申请 GPU 资源
apiVersion: v1
kind: Pod
metadata:
  name: gpu-pod
spec:
  containers:
  - name: gpu
    image: registry-vpc.cn-beijing.aliyuncs.com/acs/tensorflow-1.12:gpu
    resources:
      limits:
        nvidia.com/gpu: 1
```

### 9.2 腾讯云 GPU

| 产品 | 说明 |
|------|------|
| **GSE** | 容器化推理服务 |
| **TKE** | 容器服务 |
| **GPU 云服务器** | CVM GPU |

### 9.3 云厂商 GPU 对比

| 厂商 | GPU 型号 | 按量价格 | 包年价格 | 特点 |
|------|----------|----------|----------|------|
| 阿里云 | A10, A100, H100 | A100 ~40元/时 | ~5万/年 | ACK 集成好 |
| 腾讯云 | A10, H800 | A100 ~37元/时 | ~4.5万/年 | 性价比高 |
| 火山引擎 | A100, H800 | A100 ~35元/时 | - | 新兴玩家 |

---

## 十、项目实操清单（简历关键）

> **没有真实物理 GPU 机器，可以买云 GPU 实例练手。**

### 项目一：单机 GPU 环境搭建

```bash
# 1. 购买云 GPU 实例（如阿里云 G7p 实例）
# 2. 安装 NVIDIA Driver
# 3. 安装 CUDA Toolkit，多版本切换
# 4. 安装 DCGM 监控
# 5. 运行 nvidia-smi 验证
# 6. 编写 GPU 巡检脚本
```

### 项目二：Docker GPU 容器化

```bash
# 1. 安装 nvidia-container-toolkit
# 2. 构建 GPU 镜像
docker build -t my-gpu-app:latest -f Dockerfile.gpu .

# 3. 运行 GPU 容器
docker run --gpus all my-gpu-app:latest

# 4. docker-compose 编排多服务
```

### 项目三：K8s GPU 集群

```bash
# 1. 部署 Kubernetes 集群
# 2. 安装 nvidia-gpu-operator
helm install nvidia/gpu-operator -n gpu-operator --create-namespace

# 3. 部署 GPU Pod
kubectl apply -f gpu-pod.yaml

# 4. 验证调度
kubectl get pods -o wide

# 5. 测试 MIG 切分
```

### 项目四：vLLM 推理服务

```bash
# 1. 部署 vLLM 服务
python -m vllm.entrypoints.openai.api_server \
    --model meta-llama/Llama-2-7b-chat-hf \
    --tensor-parallel-size 2

# 2. 接入 Prometheus 监控
# 3. 配置 Grafana Dashboard
# 4. 压力测试
wrk -t4 -c100 -d60s http://localhost:8000/v1/chat/completions

# 5. 模拟故障
# - OOM: 增大 max-model-len
# - 调度失败: 请求不存在 GPU
```

### 项目五：自动化监控告警

```python
# 1. 编写 Prometheus Exporter
# 2. 配置告警规则
# 3. 接入钉钉/Slack 通知
# 4. 编写故障自愈脚本
```

---

## 十一、面试高频考点清单

### 11.1 GPU 基础

**Q: nvidia-smi 显示的 CUDA 版本和实际 CUDA Toolkit 版本是什么关系？**

```
nvidia-smi 显示的 CUDA Version 是 Driver 支持的最高 CUDA Runtime 版本，
不是已安装的 CUDA Toolkit 版本。

查看实际 Toolkit 版本: nvcc --version
查看 PyTorch 使用的 CUDA: torch.version.cuda

兼容规则: Driver Version >= CUDA Toolkit Version
```

**Q: GPU 利用率和显存使用率是什么关系？**

```
GPU 利用率: SM 计算单元的繁忙程度（是否在计算）
显存使用率: GPU 内存占用情况

两者独立:
- 利用率高 + 显存高: 正常计算
- 利用率低 + 显存高: 模型已加载，等待请求
- 利用率高 + 显存低: 小 batch 训练/推理
- 利用率低 + 显存低: GPU 空闲
```

**Q: 什么是 Tensor Core？比 CUDA Core 快多少？**

```
Tensor Core: 专门做矩阵乘法的硬件单元

A100 上:
- FP32 CUDA Core: 19.5 TFLOPS
- FP16 Tensor Core: 312 TFLOPS
- TF32 Tensor Core: 312 TFLOPS
- INT8 Tensor Core: 1248 TOPS

Tensor Core 比 CUDA Core 快约 16 倍（FP16）
```

### 11.2 Kubernetes GPU

**Q: K8s 如何把 GPU 给 Pod 使用？**

```
1. 安装 nvidia-gpu-operator，安装 device-plugin
2. device-plugin 将 GPU 暴露为 nvidia.com/gpu 资源
3. 调度器根据请求的 nvidia.com/gpu 数量调度到 GPU 节点
4. kubelet 调用 device-plugin 分配 GPU 给容器
5. nvidia-container-toolkit 注入 GPU 设备到容器
```

**Q: GPU Operator 做了什么？**

```
1. nvidia-driver-daemonset: 在每个 GPU 节点安装驱动
2. nvidia-container-toolkit-daemonset: 配置容器 GPU 支持
3. nvidia-device-plugin-daemonset: 暴露 GPU 资源给 K8s
4. nvidia-dcgm-exporter: 采集 GPU 指标给 Prometheus
5. node-feature-discovery: 自动发现 GPU 节点特性
```

### 11.3 MIG

**Q: MIG 原理和适用场景？**

```
MIG (Multi-Instance GPU): 硬件级 GPU 分区

原理:
- 将物理 GPU 按 SM 和显存分成多个独立实例
- 每个实例有独立的内存子系统、计算单元
- 相互隔离，互不影响

适用场景:
- 多租户场景，每个租户一个 MIG 实例
- 小模型推理，充分利用大 GPU
- 开发测试，避免资源浪费

限制:
- 目前只有 A100/A30/H100 支持
- 分区后不能动态调整
```

### 11.4 vLLM

**Q: vLLM KV Cache 原理？**

```
KV Cache: 缓存已计算的 Key-Value 注意力矩阵

传统方式:
- 每个请求预分配最大序列长度的连续显存
- 浪费显存，利用率低

Paged Attention（分页注意力）:
- 将 KV Cache 分为固定大小的块（如 16 个 Token）
- 非连续分配，块可复用
- 显存利用率接近 100%
- 支持.prefix_cache 前缀缓存
```

**Q: vLLM OOM 怎么排查？**

```
1. 减小 max-model-len
   - 模型支持的上下文长度过长，显存不足

2. 减小 gpu-memory-utilization
   - 默认 0.9，太高容易 OOM

3. 减小 max-num-batched-tokens
   - 限制单批次 Token 数

4. 使用量化模型
   - INT8/INT4 量化，减少显存占用

5. 增加 tensor-parallel-size
   - 多卡分摊显存
```

### 11.5 DCGM

**Q: DCGM 能监控哪些硬件故障？**

```
1. Xid 错误: GPU 计算错误
2. ECC 错误: 显存位翻转（单比特可纠正，双比特不可纠正）
3. 温度: 过热降频或关机
4. 功率: 超过功率墙
5. 时钟频率: 自动降频
6. NVLink 断开: 多卡互联故障
7. PCIe 链路降级: 带宽下降
8. 电源: 供电异常
```

### 11.6 NCCL

**Q: NCCL 报错排查思路？**

```
1. 检查网络连通性
   ping <节点IP>
   telnet <节点IP> <端口>

2. 检查 IB/RoCE 状态
   ibstat
   nvidia-smi topo -m

3. 开启 NCCL 调试
   export NCCL_DEBUG=INFO
   export NCCL_DEBUG_SUBSYS=ALL

4. 检查防火墙
   iptables -L
   firewall-cmd --list-all

5. 检查时间同步
   ntpdate -q <ntp-server>

6. 验证 NCCL 通信
   nccl-tests 的 all_reduce_perf
```

### 11.7 综合问题

**Q: GPU 利用率很低但是延迟高是什么原因？**

```
1. IO 瓶颈: 模型加载慢，等待磁盘/网络
   → 优化: 预加载模型，使用本地 SSD

2. 显存带宽瓶颈: 大量小矩阵运算
   → 优化: 增大 batch_size

3. CPU-GPU 拷贝瓶颈: 数据传输慢
   → 优化: 使用 pinned memory

4. 请求串行处理: 没有批处理
   → 优化: 启用动态批处理

5. 锁竞争: 多线程访问共享资源
   → 优化: 检查代码锁使用
```

**Q: CUDA error 类报错通用排查思路？**

```
1. 查看具体错误码
   - CUDA error: xxx means...

2. 检查驱动
   nvidia-smi
   systemctl status nvidia-driver

3. 检查 CUDA 版本兼容性
   nvidia-smi | grep CUDA
   nvcc --version
   torch.version.cuda

4. 检查显存
   nvidia-smi
   是否有进程占用？

5. 检查权限
   nvidia-smi 需要 root 权限
   容器是否加了 --privileged

6. 查看 dmesg
   dmesg | grep -i nvidia
   dmesg | grep -i xid
```

**Q: GPU 显存泄漏怎么定位？**

```
1. 观察显存使用趋势
   nvidia-smi dmon -s m

2. 检查占用进程
   nvidia-smi

3. 定位问题进程
   - 逐个 kill 进程，观察显存释放
   - 确认是哪个进程泄漏

4. 代码层面排查
   - 检查是否有未释放的 tensor
   - 检查 DataLoader 是否正确清理
   - 检查模型是否重复创建

5. 使用 PyTorch 内存追踪
   torch.cuda.memory_summary()
   torch.cuda.empty_cache()
```

---

## 十二、学习优先级与时间规划

### 12.1 学习路线图

```
┌─────────────────────────────────────────────────────────────────────┐
│                 AI GPU 集群运维工程师学习路线                         │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  第1-2周: Linux 基础 + nvidia-smi ✅                                │
│  ─────────────────────────────────────────                          │
│  • 常用命令 top/free/df/iostat/vmstat/sar                           │
│  • nvidia-smi 熟练使用                                              │
│  • 写 GPU 巡检脚本                                                  │
│                                                                      │
│  第3周: CUDA 生态版本兼容 ✅                                        │
│  ──────────────────────────────                                     │
│  • 搞懂驱动、CUDA Toolkit、PyTorch CUDA 版本关系                   │
│  • nvidia-smi CUDA vs nvcc --version                               │
│  • 多版本 CUDA 共存                                                 │
│                                                                      │
│  第4周: Docker + nvidia-container-toolkit                           │
│  ─────────────────────────────────────────                          │
│  • 容器 GPU 使用                                                    │
│  • 构建 GPU 镜像                                                    │
│                                                                      │
│  第5-6周: Kubernetes + GPU Operator                                  │
│  ────────────────────────────────────────                           │
│  • K8s 基础（Pod/Deployment/Service）                               │
│  • GPU Operator 部署                                                │
│  • GPU Pod 调度                                                     │
│                                                                      │
│  第7-8周: vLLM/TGI 部署运维                                         │
│  ────────────────────────────────                                   │
│  • vLLM 部署和参数调优                                              │
│  • 常见故障排查                                                    │
│  • 监控接入                                                        │
│                                                                      │
│  第9周: Prometheus + Grafana 监控                                   │
│  ────────────────────────────────────                               │
│  • DCGM Exporter 部署                                              │
│  • GPU 指标理解                                                     │
│  • 告警规则配置                                                     │
│                                                                      │
│  第10周: NCCL、多机通信、MIG、Volcano                               │
│  ─────────────────────────────────────────                          │
│  • RDMA 基础                                                        │
│  • NCCL 调试                                                        │
│  • MIG 配置                                                         │
│                                                                      │
│  第11-12周: 项目沉淀 + 简历                                         │
│  ────────────────────────────────────                               │
│  • 完成实操项目                                                     │
│  • 整理简历                                                         │
│  • 模拟面试                                                         │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
```

### 12.2 每日学习计划

| 时间段 | 内容 | 目标 |
|--------|------|------|
| 早晨 30 分钟 | 复习昨天笔记 | 巩固记忆 |
| 工作日 1 小时 | 看官方文档/教程 | 理解原理 |
| 晚上 1 小时 | 实战操作 | 动手练习 |
| 周末半天 | 项目实战 | 综合应用 |

---

## 十三、推荐学习资源汇总

### 13.1 官方文档

| 资源 | 链接 | 说明 |
|------|------|------|
| NVIDIA 官方文档 | https://docs.nvidia.com/ | 驱动、CUDA、DCGM 等 |
| DCGM 文档 | https://docs.nvidia.com/datacenter/dcgm/ | GPU 监控 |
| GPU Operator | https://docs.nvidia.com/datacenter/kubernetes/gpu-operator/ | K8s GPU 管理 |
| NCCL 文档 | https://docs.nvidia.com/deeplearning/nccl/ | 集合通信 |
| vLLM 文档 | https://docs.vllm.ai/ | 推理框架 |
| TGI 文档 | https://huggingface.co/docs/text-generation-inference | HF 推理框架 |
| Kubernetes 文档 | https://kubernetes.io/zh/docs/ | K8s 基础 |

### 13.2 在线教程

| 资源 | 链接 | 说明 |
|------|------|------|
| NVIDIA Deep Learning Institute | https://www.nvidia.com/en-us/training/ | 官方培训 |
| CUDA Programming Guide | https://docs.nvidia.com/cuda/cuda-c-programming-guide/ | CUDA 编程 |
| PyTorch GPU 教程 | https://pytorch.org/tutorials/ | PyTorch GPU |
| DCGM Exporter GitHub | https://github.com/NVIDIA/dcgm-exporter | 监控导出器 |
| GPU Operator GitHub | https://github.com/NVIDIA/gpu-operator | K8s GPU 管理 |

### 13.3 视频课程

| 资源 | 链接 | 说明 |
|------|------|------|
| Bilibili GPU 运维 | 搜索 "GPU 运维" | 中文教程多 |
| Coursera HPC | https://www.coursera.org/specializations/hpc | 高性能计算 |
| YouTube NVIDIA | https://www.youtube.com/@NVIDIA | 官方视频 |

### 13.4 书籍

| 书籍 | 说明 |
|------|------|
| 《大规模深度学习系统》 | 分布式训练架构 |
| 《CUDA 编程：基础与实践》 | CUDA 入门 |
| 《Kubernetes 权威指南》 | K8s 进阶 |

### 13.5 社区与论坛

| 社区 | 说明 |
|------|------|
| NVIDIA Developer Forums | 官方论坛，技术问题 |
| Reddit r/MachineLearning | ML 社区 |
| GitHub Issues | 开源项目问题 |
| 知乎 AI 基础设施 | 中文社区 |
| 掘金 AI 基础设施 | 中文技术文章 |

### 13.6 面试准备

| 资源 | 说明 |
|------|------|
| LeetCode 简单算法 | 手撕代码基础 |
| 系统设计面试 | 架构设计能力 |
| 本文档面试章节 | GPU 运维专项 |

---

## 学习进度追踪表

| 章节 | 主题 | 开始日期 | 完成日期 | 状态 |
|------|------|----------|----------|------|
| 一 | Linux 运维基础 | - | - | ⬜ |
| 二 | Python 基础 | - | - | ⬜ |
| 三 | GPU 基础概念 | - | - | ⬜ |
| 四 | NVIDIA 生态栈 | - | - | ⬜ |
| 五 | 容器与 K8s GPU | - | - | ⬜ |
| 六 | 大模型部署运维 | - | - | ⬜ |
| 七 | 监控可观测体系 | - | - | ⬜ |
| 八 | 网络知识 | - | - | ⬜ |
| 九 | 云厂商 GPU | - | - | ⬜ |
| 十 | 项目实操 | - | - | ⬜ |
| 十一 | 面试高频考点 | - | - | ⬜ |

---

*本文档持续更新，有问题欢迎交流。*
