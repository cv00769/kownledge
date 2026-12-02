# 大模型 SRE - 稳定性工程师 面试准备

> 岗位定位：稳定性保障 + 架构评审 + 跨团队协同
> 
> 关键词：故障管理全生命周期、SLI/SLO/SLA、PD 分离、KVCache、大促保障、变更管控

---

## 目录

1. [JD 解读与能力映射](#1-jd-解读与能力映射)
2. [SRE 核心知识体系](#2-sre-核心知识体系)
3. [大模型架构知识](#3-大模型架构知识)
4. [故障管理全流程](#4-故障管理全流程)
5. [稳定性度量体系](#5-稳定性度量体系)
6. [大促保障经验](#6-大促保障经验)
7. [跨团队协作](#7-跨团队协作)
8. [项目经历包装](#8-项目经历包装)
9. [反问面试官的问题](#9-反问面试官的问题)

---

## 1. JD 解读与能力映射

### 1.1 JD 要点拆解

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           JD 核心能力矩阵                                 │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【能力维度 1: 故障全生命周期管理】⭐⭐⭐                                │
│  ─────────────────────────────────────                                    │
│  • 故障预防：可观测性建设、容量规划、变更管控                           │
│  • 故障发现：监控告警、异常检测、根因分析                               │
│  • 故障响应：应急流程、协同机制、止血手段                               │
│  • 复盘闭环：根因分析、改进措施、效果追踪                               │
│                                                                            │
│  【能力维度 2: 大模型架构评审】⭐⭐⭐                                    │
│  ────────────────────────────────                                        │
│  • 训练架构：分布式策略、资源调度、容错恢复                             │
│  • 推理架构：PD 分离、KVCache、多机推理                                 │
│  • 可观测性：训练指标、推理指标、容量评估                               │
│  • 容灾能力：多 AZ 部署、故障切换、备份恢复                             │
│                                                                            │
│  【能力维度 3: 度量体系设计】⭐⭐⭐                                      │
│  ────────────────────────────                                            │
│  • SLI 定义：SLO 制定：Error Budget 计算                                 │
│  • 稳定性目标：可用性、延迟、吞吐量                                      │
│  • 风险洞察：趋势分析、异常预警、容量预测                               │
│                                                                            │
│  【能力维度 4: 跨团队协同】⭐⭐                                          │
│  ─────────────────────                                                    │
│  • 对内：研发、测试、SRE、产品                                           │
│  • 对外：TAM、客户                                                      │
│  • 能力：项目管理、跨团队推动、冲突解决                                 │
│                                                                            │
│  【能力维度 5: 大促保障】⭐⭐                                             │
│  ───────────────────                                                     │
│  • 活动稳定性管理                                                       │
│  • 应急协同                                                             │
│  • 现场护航                                                             │
│                                                                            │
│  【能力维度 6: 机制与文化运营】⭐⭐                                      │
│  ──────────────────────────────                                           │
│  • 标准流程：故障应急、变更管控、发布审批                               │
│  • 演练：应急演练、混沌工程                                             │
│  • 知识沉淀：FAQ、Runbook、故障案例库                                   │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 1.2 你的背景定位

```
面试话术：

"我过去在 K8s 运维岗位上积累了以下能力，与这个 SRE 岗位高度相关：

【稳定性保障】
• 集群可用性 > 99.9%，故障响应时间 < 5min
• 主导过多次故障复盘，推动了配置基线、资源配额等改进

【可观测性建设】
• 建设了 Prometheus + Grafana 监控体系
• 定义了核心告警规则，降低告警噪音 60%

【容量规划】
• 负责集群容量规划，资源利用率提升 40%
• 建立了容量预警机制

【跨团队协同】
• 与研发团队协同推进过重大版本升级
• 主导过 K8s 升级项目，协调 5+ 团队

【大模型学习】
• 目前正在学习大模型训练/推理架构
• 理解训练任务本质是分布式 Job，K8s 调度能力可直接迁移"
```

---

## 2. SRE 核心知识体系

### 2.1 SLI / SLO / SLA 详解

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         SLI / SLO / SLA 关系图                           │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  SLA (Service Level Agreement) ─ 服务商对客户的承诺                       │
│  ┌────────────────────────────────────────────────────────────────────┐  │
│  │                                                                    │  │
│  │    SLO (Service Level Objective) ─ 内部目标                        │  │
│  │    ┌────────────────────────────────────────────────────────────┐   │  │
│  │    │                                                          │   │  │
│  │    │    SLI (Service Level Indicator) ─ 实际指标              │   │  │
│  │    │    ┌──────────────────────────────────────────────────┐   │   │  │
│  │    │    │                                                  │   │   │  │
│  │    │    │   可测量数据: nvidia-smi, Prometheus, ...       │   │   │  │
│  │    │    │                                                  │   │   │  │
│  │    │    └──────────────────────────────────────────────────┘   │   │  │
│  │    │                                                          │   │  │
│  │    └────────────────────────────────────────────────────────────┘   │  │
│  │                                                                    │  │
│  └────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│  关系: SLA ≥ SLO ≥ SLI (实际表现)                                        │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

```python
# 大模型场景 SLI 定义示例

slis = {
    # 训练任务 SLI
    "training": {
        "availability": {
            "description": "训练任务成功率",
            "sli": "sum(rate(training_job_completed{status='success'}[5m])) / sum(rate(training_job_completed[5m]))",
            "slo": 0.99,           # 99%
            "error_budget": "1% 可用性",
        },
        "time_to_failure_detection": {
            "description": "故障发现时间",
            "slit": "从任务失败到告警的时间 < 5min",
            "slo": "5min 内告警",
        },
        "job_completion_time": {
            "description": "任务完成时间",
            "slit": "P99 完成时间 < 预期时间 × 1.2",
        },
    },
    
    # 推理服务 SLI
    "inference": {
        "availability": {
            "description": "推理服务可用性",
            "slit": "成功的推理请求 / 总请求数",
            "slo": 0.999,          # 99.9% (四个九)
            "error_budget": "0.1% 不可用",
        },
        "latency": {
            "description": "推理延迟",
            "slit": "TTFT P99 < 1s, TPOT P99 < 100ms",
            "slo": "P99 延迟满足要求",
        },
        "throughput": {
            "description": "吞吐量",
            "slit": "tokens/s >= 预期基线",
        },
    },
}

# Error Budget 计算
def calc_error_budget(slo):
    """Error Budget = 1 - SLO"""
    return 1 - slo

# 示例
error_budget = calc_error_budget(0.999)
print(f"99.9% SLO 的 Error Budget: {error_budget * 100}% = {error_budget * 30 * 24 * 60} 分钟/月")
# 输出: 0.1% = 43.2 分钟/月
```

### 2.2 Error Budget 策略

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         Error Budget 消耗策略                            │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  什么是 Error Budget？                                                    │
│  ─────────────────────                                                    │
│  Error Budget = 1 - SLO = 可接受的"错误量"                               │
│                                                                            │
│  例如: 99.9% SLO → 0.1% Error Budget = 43.2 分钟/月                      │
│                                                                            │
│  Error Budget 怎么用？                                                     │
│  ─────────────────────                                                     │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                                                                  │   │
│  │   Error Budget 充足 (80-100%)                                    │   │
│  │   ───────────────────────────                                   │   │
│  │   → 可以进行风险较高的变更                                       │   │
│  │   → 可以加快迭代速度                                            │   │
│  │                                                                  │   │
│  │   Error Budget 不足 (20-80%)                                     │   │
│  │   ────────────────────────────                                  │   │
│  │   → 谨慎进行变更                                                │   │
│  │   → 优先修复稳定性问题                                          │   │
│  │                                                                  │   │
│  │   Error Budget 耗尽 (<20%)                                      │   │
│  │   ──────────────────────────                                    │   │
│  │   → 禁止高风险变更                                              │   │
│  │   → 冻结发布                                                    │   │
│  │   → 全力修复稳定性问题                                          │   │
│  │                                                                  │   │
│  └──────────────────────────────────────────────────────────────────┘   │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 2.3 可观测性体系

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         可观测性三大支柱                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【Metrics - 指标】指标类                                                │
│  ─────────────────────                                                     │
│  • 聚合的数值数据                                                        │
│  • 用于趋势分析、告警                                                    │
│  • 工具: Prometheus, OpenTelemetry                                        │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │  示例指标:                                                         │ │
│  │  • GPU 利用率: avg by (instance)(gpu_utilization)                   │ │
│  │  • 训练 loss: training_loss{job_name="llama-7b"}                    │ │
│  │  • 推理延迟: histogram_quantile(0.99, inference_latency_bucket)     │ │
│  │  • 请求量: rate(inference_requests_total[5m])                      │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  【Logs - 日志】                                                         │
│  ──────────────                                                           │
│  • 离散的事件记录                                                        │
│  • 用于问题定位、根因分析                                                │
│  • 工具: Loki, ELK, Elasticsearch                                         │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │  示例日志:                                                         │ │
│  │  {"timestamp": "2026-08-18T10:00:00Z",                             │ │
│  │   "level": "ERROR",                                                 │ │
│  │   "message": "GPU 0 OOM, releasing cache",                         │ │
│  │   "job_id": "train-12345",                                          │ │
│  │   "gpu_id": 0}                                                      │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  【Traces - 链路追踪】                                                    │
│  ───────────────────                                                     │
│  • 请求的完整调用链                                                       │
│  • 用于延迟分析、依赖分析                                                │
│  • 工具: Jaeger, Zipkin, OpenTelemetry                                   │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │  示例 trace:                                                        │ │
│  │                                                                     │ │
│  │  请求 A ──┬── Tokenize (5ms)                                       │ │
│  │           ├── Prefill (200ms) ──┬── Attention (150ms)              │ │
│  │           │                    └── FFN (50ms)                       │ │
│  │           └── Decode ──── 50 tokens × 10ms = 500ms                 │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 2.4 监控告警体系设计

```yaml
# 大模型训练监控指标
apiVersion: v1
kind: ConfigMap
metadata:
  name: llm-monitoring-config
data:
  # 训练任务指标
  training_metrics: |
    # 任务状态
    - name: training_job_status
      type: gauge
      labels: [job_name, status]
      # status: pending, running, succeeded, failed
      
    # 资源使用
    - name: training_gpu_utilization
      type: gauge
      labels: [job_name, gpu_id]
      
    - name: training_gpu_memory_used_bytes
      type: gauge  
      labels: [job_name, gpu_id]
      
    # 训练进度
    - name: training_step
      type: counter
      labels: [job_name]
      
    - name: training_loss
      type: gauge
      labels: [job_name]
      
    # 性能指标
    - name: training_samples_per_second
      type: gauge
      labels: [job_name]
      
    - name: training_tokens_per_second
      type: gauge
      labels: [job_name]
      
    # 梯度稳定性
    - name: training_grad_norm
      type: gauge
      labels: [job_name]
      
  # 推理服务指标
  inference_metrics: |
    # 请求量
    - name: inference_requests_total
      type: counter
      labels: [service_name, model_name, status]
      
    # 延迟分布
    - name: inference_latency_seconds
      type: histogram
      labels: [service_name, model_name]
      buckets: [0.01, 0.05, 0.1, 0.5, 1, 5]
      
    # TTFT (Time To First Token)
    - name: inference_ttft_seconds
      type: histogram
      labels: [service_name]
      
    # TPOT (Time Per Output Token)
    - name: inference_tpot_seconds
      type: histogram
      labels: [service_name]
      
    # 队列状态
    - name: inference_queue_size
      type: gauge
      labels: [service_name]
      
    - name: inference_running_requests
      type: gauge
      labels: [service_name]
```

```yaml
# 告警规则示例
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: llm-sre-alerts
spec:
  groups:
  - name: training
    rules:
    # 任务失败
    - alert: TrainingJobFailed
      expr: training_job_status{status="failed"} > 0
      for: 1m
      labels:
        severity: critical
        team: llm-training
      annotations:
        summary: "训练任务失败: {{ $labels.job_name }}"
        description: "任务已失败超过 1 分钟，请立即检查"
        runbook: "https://wiki.example.com/runbooks/training-failure"
        
    # GPU 异常
    - alert: GPUOutOfMemory
      expr: training_gpu_memory_used_bytes / training_gpu_memory_total_bytes > 0.95
      for: 5m
      labels:
        severity: critical
      annotations:
        summary: "GPU {{ $labels.gpu_id }} 显存即将耗尽"
        
    - alert: GPUUtilizationLow
      expr: avg(training_gpu_utilization{job_name=~".*"}) by (job_name) < 10
      for: 30m
      labels:
        severity: warning
      annotations:
        summary: "训练任务 {{ $labels.job_name }} GPU 利用率过低"
        description: "可能存在数据加载瓶颈或任务卡住"
        
    # 梯度异常
    - alert: GradientExploding
      expr: training_grad_norm > 10
      for: 5m
      labels:
        severity: warning
      annotations:
        summary: "梯度爆炸: {{ $labels.job_name }}"
        
    - alert: GradientVanishing
      expr: training_grad_norm < 0.001
      for: 30m
      labels:
        severity: warning
      annotations:
        summary: "梯度消失: {{ $labels.job_name }}"
        
    # Loss 异常
    - alert: TrainingLossNaN
      expr: training_loss == NaN
      for: 1m
      labels:
        severity: critical
      annotations:
        summary: "训练 Loss 变成 NaN"
        
    - alert: TrainingLossNotDecreasing
      expr: delta(training_loss[1h]) > 0
      for: 2h
      labels:
        severity: warning
      annotations:
        summary: "训练 Loss 持续不下降"

  - name: inference
    rules:
    # 服务不可用
    - alert: InferenceServiceDown
      expr: up{job="vllm"} == 0
      for: 1m
      labels:
        severity: critical
      annotations:
        summary: "推理服务 {{ $labels.service }} 不可用"
        
    # 延迟过高
    - alert: InferenceLatencyHigh
      expr: histogram_quantile(0.99, inference_latency_seconds_bucket) > 10
      for: 5m
      labels:
        severity: warning
      annotations:
        summary: "推理延迟 P99 超过 10 秒"
        
    # 队列积压
    - alert: InferenceQueueBacklog
      expr: inference_queue_size > 100
      for: 10m
      labels:
        severity: warning
      annotations:
        summary: "推理请求队列积压过多"
        
    # 错误率
    - alert: InferenceErrorRateHigh
      expr: rate(inference_requests_total{status="error"}[5m]) / rate(inference_requests_total[5m]) > 0.01
      for: 5m
      labels:
        severity: warning
      annotations:
        summary: "推理错误率超过 1%"
```

---

## 3. 大模型架构知识

### 3.1 Prefill-Decode 分离 (PD 分离)

```
┌────────────────────────────────────────────────────────────────────────────┐
│                            PD 分离架构                                     │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【传统架构】                                                              │
│  ─────────────                                                            │
│                                                                            │
│    Request ──┬── Prefill ── Decode ── Response                            │
│              │    │                                                     │
│              │    └─────── 串行执行 ────────                              │
│              │                                                           │
│              │  问题: Prefill 和 Decode 互相影响                          │
│              │        Prefill 慢 → Decode 等待                           │
│              │        Decode 慢 → Prefill 等待                           │
│              │        资源无法弹性伸缩                                    │
│                                                                            │
│  【PD 分离架构】                                                          │
│  ─────────────────                                                        │
│                                                                            │
│    Request ──┬── Prefill ──┬── Decode ──┬── Response                    │
│              │    │        │    │       │                               │
│              │    │        │    │       │                               │
│              │  ┌─▼─────────▼──┐ │      │                               │
│              │  │   KV Cache   │◄─┘      │                               │
│              │  │    Buffer    │          │                               │
│              │  └──────────────┘          │                               │
│              │                             │                               │
│              │  ┌──────────┐ ┌──────────┐ │                               │
│              │  │ Prefill  │ │  Decode  │ │                               │
│              │  │  Cluster  │ │  Cluster │ │                               │
│              │  │ (大 batch)│ │(长序列)  │ │                               │
│              │  └──────────┘ └──────────┘ │                               │
│              │        ↑         ↑        │                               │
│              └────────┼─────────┼─────────┘                               │
│                       └────┬────┘                                        │
│                            ▼                                              │
│                      KV Cache                                             │
│                                                                            │
│  【优势】                                                                 │
│  ──────                                                                  │
│  • Prefill 和 Decode 独立扩缩容                                           │
│  • Prefill: 大 batch，吞吐优先                                           │
│  • Decode: 小 batch，延迟优先                                             │
│  • 资源利用率更高                                                         │
│                                                                            │
│  【运维关注点】                                                            │
│  ──────────────                                                           │
│  • KV Cache 传输延迟（跨集群）                                           │
│  • Prefill/Decode 比例监控                                               │
│  • 缓存命中率                                                             │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 3.2 KVCache 管理

```python
# KVCache 核心概念

"""
KVCache 是什么？
├── 自回归生成时，重复计算之前的 Key/Value
├── 缓存下来避免重复计算
└── 显存大户：大上下文 = 大 KVCache

KVCache 大小估算：
├── 单 token KVCache: 2 * 2 * num_layers * hidden_size * 2 bytes (BF16)
├── Llama-7B: 32 layers, 4096 hidden
│   └── 每 token ≈ 2 * 2 * 32 * 4096 * 2 / 1024 = 1 KB
├── 1000 token 上下文 ≈ 1 MB per 请求
└── 100 并发 × 1000 token = 100 MB
"""

# KVCache 优化策略

optimizations = {
    # PagedAttention (vLLM)
    "paged_attention": {
        "principle": "像内存页一样管理 KV Cache",
        "benefit": "显存利用率提升 2-4 倍",
        "detail": """
            • 传统: 预分配固定大小的 KV Cache 槽位（浪费）
            • Paged: 按需分配 memory block（高效）
            • 支持 prefix caching（相同 prompt 复用）
        """
    },
    
    # RadixAttention (SGLang)
    "radix_attention": {
        "principle": "Radix Tree 管理 KV Cache",
        "benefit": "支持复杂控制流，prefix 复用更高效",
    },
    
    # Chunked Prefill
    "chunked_prefill": {
        "principle": "将长 prefill 分块处理",
        "benefit": "减少首 token 延迟，平滑延迟分布",
        "detail": """
            • 长 prompt 的 prefill 会阻塞 Decode
            • 分块后可以交错执行 Decode
        """
    },
}

# 运维关注指标
kvcache_metrics = """
• KVCache 命中率 (Hit Rate): 相同 prompt 的复用率
• KVCache 显存占比: KVCache / 总显存
• Prefill 时间占比: Prefill / 总处理时间
• 缓存驱逐率: Cache Eviction Rate
"""
```

### 3.3 多机推理架构

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          多机推理架构                                      │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【Tensor Parallel (TP)】                                                 │
│  ────────────────────────                                                │
│                                                                            │
│  原理: 将模型层切分到多张卡                                               │
│                                                                            │
│  Layer N                                                                   │
│  ┌────────────┬────────────┬────────────┬────────────┐                   │
│  │   GPU 0    │   GPU 1    │   GPU 2    │   GPU 3    │                   │
│  │  W[:,0:D]  │  W[:,D:2D]│  W[:,2D:3D]│  W[:,3D:4D]│                   │
│  └────────────┴────────────┴────────────┴────────────┘                   │
│       ↓              ↓              ↓              ↓                     │
│      AllReduce ─────────────────────────────────────────                 │
│                                                                            │
│  优点: 单请求延迟低                                                       │
│  缺点: 需要 NVLink，扩展性差                                              │
│                                                                            │
│  【Pipeline Parallel (PP)】                                               │
│  ─────────────────────────                                                │
│                                                                            │
│  原理: 将模型层按 pipeline 顺序分配到多机                                 │
│                                                                            │
│  Stage 0     Stage 1     Stage 2     Stage 3                             │
│  ┌──────┐    ┌──────┐    ┌──────┐    ┌──────┐                           │
│  │ L0-L7│───▶│L8-L15│───▶│L16-L23│───▶│L24-L31│                        │
│  └──────┘    └──────┘    └──────┘    └──────┘                           │
│      │                                                     │              │
│      └─────────────────────────────────────────────────────┘              │
│                         Micro-batch Pipeline                               │
│                                                                            │
│  优点: 通信量小，支持更大模型                                             │
│  缺点: 流水气泡，延迟高                                                  │
│                                                                            │
│  【多机推理 K8s 配置】                                                     │
│  ────────────────────────                                                │
│                                                                            │
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: llama-inference
spec:
  serviceName: llama-inference
  replicas: 4  # 4 机推理
  selector:
    matchLabels:
      app: llama-inference
  template:
    spec:
      containers:
      - name: vllm
        image: vllm/vllm-openai:v0.3.0
        args:
        - --model=/model/Llama-2-70b-hf
        - --tensor-parallel-size=4        # 4 卡
        - --pipeline-parallel-size=1      # 1 机
        - --max-num-batched-tokens=8192
        resources:
          limits:
            nvidia.com/gpu: "4"
            memory: 256Gi
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
          - labelSelector:
              matchLabels:
                app: llama-inference
            topologyKey: kubernetes.io/hostname
```

### 3.4 训练架构关键点

```
┌────────────────────────────────────────────────────────────────────────────┐
│                        大模型训练稳定性要点                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【常见训练故障】                                                          │
│  ────────────────                                                          │
│                                                                            │
│  1. GPU OOM                                                               │
│     原因: batch size 过大、序列太长、显存泄漏                             │
│     处理: 减小 batch、gradient checkpointing、清理缓存                    │
│                                                                            │
│  2. NCCL 通信超时                                                         │
│     原因: 节点网络慢、某卡卡住、梯度同步慢                                │
│     处理: 检查网络、增加 timeout、定位慢卡                                │
│                                                                            │
│  3. Loss 爆炸/NaN                                                         │
│     原因: 学习率太大、梯度爆炸、数据问题                                   │
│     处理: 减小 lr、梯度裁剪、检查数据                                     │
│                                                                            │
│  4. Checkpoint 保存失败                                                   │
│     原因: 存储 IO 慢、磁盘满、网络问题                                     │
│     处理: 使用高速存储、增加保存间隔、异步保存                            │
│                                                                            │
│  【容错机制】                                                              │
│  ───────────                                                               │
│                                                                            │
│  Checkpoint & Resume:                                                     │
│  • 定期保存 checkpoint                                                    │
│  • 故障后从 checkpoint 恢复                                               │
│  • 需要保存: 模型权重、优化器状态、学习率调度器状态                       │
│                                                                            │
│  Elastic Training (Elastic Fault Tolerance):                              │
│  • 支持动态增删 worker                                                    │
│  • 节点故障时自动重新调度                                                 │
│  • 工具: TorchElastic, Elastic Training in KubeFlow                        │
│                                                                            │
│  【稳定性保障措施】                                                        │
│  ──────────────────────                                                   │
│                                                                            │
│  1. 资源隔离                                                               │
│     • GPU 独占                                                             │
│     • 内存/CPU 预留                                                        │
│     • 网络带宽保障                                                         │
│                                                                            │
│  2. 监控告警                                                               │
│     • 任务状态监控                                                         │
│     • 资源使用监控                                                         │
│     • Loss/梯度异常监控                                                   │
│                                                                            │
│  3. 自动恢复                                                               │
│     • LLMJob (KubeFlow) 自动重启失败任务                                   │
│     • 异常检测 + 自动恢复                                                  │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. 故障管理全流程

### 4.1 故障生命周期

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          故障全生命周期管理                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│                         ┌─────────────┐                                  │
│                         │    预防      │                                  │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                ▼                                          │
│                         ┌─────────────┐                                  │
│                         │    发现      │◄──── 可观测性建设                │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                ▼                                          │
│                         ┌─────────────┐                                  │
│                         │    响应      │◄──── 应急流程                    │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                ▼                                          │
│                         ┌─────────────┐                                  │
│                         │    恢复      │◄──── 止血手段                    │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                ▼                                          │
│                         ┌─────────────┐                                  │
│                         │    复盘      │◄──── 根因分析                    │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                ▼                                          │
│                         ┌─────────────┐                                  │
│                         │    改进      │◄──── 闭环落地                    │
│                         └──────┬──────┘                                  │
│                                │                                          │
│                                └────── 预防下一轮 ──                       │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 故障分级标准

```python
# 故障分级定义

incident_levels = {
    "P0 - 严重": {
        "definition": "核心业务完全不可用，影响全部用户",
        "examples": [
            "训练集群完全不可用",
            "推理服务全部 down",
            "数据全部丢失",
        ],
        "response": {
            "notify": "立即电话通知",
            "escalation": "5min 内升级到 VP",
            "comm": "每 30min 进展通报",
        },
        "slo_impact": "违反 SLO，需发道歉通知",
    },
    
    "P1 - 高": {
        "definition": "核心功能不可用或严重降级，影响大部分用户",
        "examples": [
            "单区域推理服务 down",
            "训练任务大面积失败",
            "部分请求错误率 > 5%",
        ],
        "response": {
            "notify": "15min 内启动响应",
            "escalation": "30min 内升级",
            "comm": "每小时进展通报",
        },
        "slo_impact": "可能违反 SLO",
    },
    
    "P2 - 中": {
        "definition": "功能部分受损，影响部分用户",
        "examples": [
            "部分训练任务性能下降",
            "少量节点异常",
            "非核心功能不可用",
        ],
        "response": {
            "notify": "1 小时内响应",
            "escalation": "4 小时内升级",
        },
    },
    
    "P3 - 低": {
        "definition": "轻微问题，不影响用户使用",
        "examples": [
            "监控告警噪音",
            "非核心节点维护",
            "可计划内的变更",
        ],
        "response": {
            "notify": "工作时间响应",
            "escalation": "按需升级",
        },
    },
}
```

### 4.3 故障响应流程

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          故障响应标准流程                                  │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【T+0: 发现阶段】                                                        │
│  ──────────────────                                                       │
│  1. 收到告警/用户反馈                                                     │
│  2. 确认故障存在（5min 内）                                              │
│  3. 评估影响范围和级别                                                    │
│  4. 创建 Incident Ticket                                                   │
│                                                                            │
│  【T+5: 响应阶段】                                                        │
│  ──────────────────                                                       │
│  1. 通知相关人员（按故障级别通知）                                        │
│  2. 指定 Incident Commander (IC)                                          │
│  3. 组建 Response Team                                                    │
│  4. 开始实时沟通群                                                        │
│                                                                            │
│  【T+10: 止血阶段】                                                       │
│  ───────────────────                                                      │
│  1. 定位问题根因（快速止血优先）                                          │
│  2. 执行止血操作:                                                        │
│     • 回滚变更                                                            │
│     • 切换流量                                                           │
│     • 降级功能                                                            │
│     • 扩容/缩容                                                          │
│  3. 确认止血生效                                                         │
│                                                                            │
│  【T+30: 恢复阶段】                                                       │
│  ───────────────────                                                      │
│  1. 确认服务恢复正常                                                      │
│  2. 验证 SLO 指标恢复                                                     │
│  3. 持续监控防止复发                                                     │
│  4. 更新用户/客户                                                        │
│                                                                            │
│  【T+24: 复盘阶段】                                                       │
│  ───────────────────                                                      │
│  1. 收集时间线、日志、指标                                                │
│  2. 分析根因（5 Why）                                                     │
│  3. 制定改进措施                                                          │
│  4. 分配责任人                                                            │
│  5. 跟踪闭环                                                              │
│                                                                            │
│  【复盘模板】                                                              │
│  ─────────                                                                │
│  故障概要: ___                                                           │
│  影响范围: ___                                                           │
│  时间线: ___                                                             │
│  根因分析:                                                               │
│    - 直接原因: ___                                                       │
│    - 根本原因: ___                                                       │
│    - 5 Why: ___                                                          │
│  改进措施:                                                               │
│    - 短期: ___                                                           │
│    - 中期: ___                                                           │
│    - 长期: ___                                                           │
│  行动计划:                                                               │
│    | 措施 | 责任人 | 截止日期 | 状态 |                                  │
│    |-----|---------|-----------|-----|                                  │
│    |     |         |           |     |                                  │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 4.4 变更管控三板斧

```yaml
# 变更管控三板斧

"""
┌────────────────────────────────────────────────────────────────────────────┐
│                           变更管控三板斧                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【第一板斧: 可灰度】                                                      │
│  ──────────────────                                                       │
│  • 先在少量节点/用户验证                                                  │
│  • 灰度策略: 1% → 10% → 50% → 100%                                      │
│  • 设置观察期，每阶段确认正常                                            │
│                                                                            │
│  【第二板斧: 可监控】                                                     │
│  ───────────────────                                                     │
│  • 变更前确认监控告警正常                                                │
│  • 变更后立即检查核心指标                                                │
│  • 监控指标: 成功率、延迟、错误率、资源使用                             │
│                                                                            │
│  【第三板斧: 可回滚】                                                     │
│  ───────────────────                                                     │
│  • 变更前确保可以回滚                                                    │
│  • 回滚方案提前测试                                                       │
│  • 自动回滚: 指标异常自动触发回滚                                        │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
"""

# 变更窗口管理
change_management = {
    "normal_change": {
        "window": "工作日 10:00-16:00",
        "review": "提前 24h 审批",
        "observer": "需要 SRE 值班观察",
    },
    "high_risk_change": {
        "window": "周二/周四 10:00-15:00",
        "review": "提前 72h 审批",
        "observer": "需要 IC 全程值守",
    },
    "emergency_change": {
        "window": "随时（需事后复盘）",
        "review": "事后 24h 内审批",
        "observer": "紧急响应团队值守",
    },
}
```

---

## 5. 稳定性度量体系

### 5.1 大模型 SLO 设计

```python
# 大模型场景 SLO 设计

slo_design = {
    # 训练平台 SLO
    "training_platform": {
        "availability": {
            "slit": "训练任务成功完成率",
            "slo": 0.99,           # 99%
            "measurement": """
                success_rate = completed_jobs{status='success'} / total_completed_jobs
                时间窗口: 每月
            """
        },
        "time_to_recovery": {
            "slit": "任务失败到恢复的平均时间",
            "slo": 30 * 60,        # 30 分钟
            "measurement": """
                MTTR = sum(recovery_time) / incident_count
            """
        },
        "resource_utilization": {
            "slit": "GPU 有效利用率",
            "slo": 0.80,           # 80%
            "measurement": """
                GPU 利用率不包括等待、初始化等空闲时间
            """
        },
    },
    
    # 推理平台 SLO
    "inference_platform": {
        "availability": {
            "slit": "推理请求成功率",
            "slo": 0.999,          # 99.9%
            "measurement": """
                success_rate = successful_requests / total_requests
                排除: 用户主动取消的请求
            """
        },
        "latency": {
            "ttft": {
                "slit": "Time To First Token P99",
                "slo": 2.0,          # 2 秒
                "measurement": "P99 TTFT over 5min window"
            },
            "tpot": {
                "slit": "Time Per Output Token P99",
                "slo": 0.05,         # 50ms
                "measurement": "P99 TPOT over 5min window"
            },
            "e2e": {
                "slit": "端到端延迟 P99 (output_len=100)",
                "slo": 10.0,         # 10 秒
                "measurement": "TTFT + TPOT * 100"
            },
        },
        "throughput": {
            "slit": "每秒处理的 token 数",
            "slo": ">= baseline * 0.9",  # 不低于基线 90%
        },
        "queue_time": {
            "slit": "请求排队时间 P99",
            "slo": 5.0,              # 5 秒
        },
    },
}

# SLO 监控 Dashboard
dashboard_config = """
Grafana Dashboard 应该包含:

【Overview】
├── SLO Status (用 SLO Widget)
├── Error Budget 消耗率
├── 当前可用性
└── 最近 7 天趋势

【Training】
├── 任务成功率 (%)
├── 任务类型分布
├── GPU 利用率分布
├── 失败任务 Top 10

【Inference】
├── 请求成功率 (%)
├── TTFT/TPOT 延迟分布
├── QPS / 吞吐量
├── 队列深度趋势
└── 模型版本分布

【Capacity】
├── 资源使用率趋势
├── 容量预警
└── 扩容建议
"""
```

### 5.2 稳定性健康度模型

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         稳定性健康度评估模型                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  评估维度                                                                 │
│  ──────────                                                               │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │ 维度 1: 可用性 (30%)                                                │ │
│  │ ├── SLO 达成率                                                       │ │
│  │ ├── Error Budget 消耗率                                             │ │
│  │ └── MTTD / MTTR                                                     │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │ 维度 2: 性能 (25%)                                                  │ │
│  │ ├── 延迟 P50/P95/P99                                                │ │
│  │ ├── 吞吐量                                                          │ │
│  │ └── 资源效率                                                         │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │ 维度 3: 质量 (25%)                                                  │ │
│  │ ├── 变更成功率                                                      │ │
│  │ ├── 告警准确率                                                      │ │
│  │ └── 自动化率                                                        │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │ 维度 4: 响应 (20%)                                                  │ │
│  │ ├── 告警响应时间                                                    │ │
│  │ ├── 故障恢复时间                                                    │ │
│  │ └── 复盘闭环率                                                       │ │
│  └─────────────────────────────────────────────────────────────────────┘ │
│                                                                            │
│  综合评分: 各维度加权平均                                                 │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 6. 大促保障经验

### 6.1 大促保障流程

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          大促保障标准流程                                  │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【T-30: 准备阶段】                                                       │
│  ──────────────────                                                       │
│  • 容量评估: 根据历史峰值 × 增长系数预估资源                            │
│  • 资源预留: 提前申请额外 GPU 资源                                       │
│  • 预案准备: 制定限流、降级、熔断预案                                    │
│  • 巡检排查: 系统健康检查、隐患整改                                     │
│  • 演练: 进行故障注入演练、应急响应演练                                 │
│                                                                            │
│  【T-7: 冲刺阶段】                                                       │
│  ────────────────                                                         │
│  • 代码冻结: 禁止非必要变更                                              │
│  • 全量回归: 核心功能回归测试                                           │
│  • 监控验证: 确认所有告警正常                                           │
│  • 值班表: 排定 7×24 值班表                                            │
│  • 沟通渠道: 建立专项沟通群                                              │
│                                                                            │
│  【T-1: 护航阶段】                                                       │
│  ────────────────                                                         │
│  • 值班团队就位                                                         │
│  • 核心指标监控大盘                                                    │
│  • 预备应急响应团队待命                                                 │
│  • 确认回滚方案可用                                                     │
│                                                                            │
│  【T+0: 活动进行】                                                       │
│  ─────────────────                                                       │
│  • 实时监控核心指标                                                     │
│  • 异常即时响应                                                         │
│  • 每 30min 简单通报                                                   │
│  • 定期快报                                                             │
│                                                                            │
│  【T+1: 收尾阶段】                                                       │
│  ────────────────                                                         │
│  • 持续观察 2 小时                                                      │
│  • 逐步释放护航人力                                                     │
│  • 整理活动数据                                                         │
│  • 总结改进点                                                           │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 6.2 容量规划

```python
# 大促容量规划示例

def capacity_planning(base_load, growth_rate, peak_factor, safety_margin):
    """
    容量规划计算
    
    参数:
    - base_load: 日常基线负载
    - growth_rate: 同比增长系数
    - peak_factor: 峰值系数 (大促期间是日常的倍数)
    - safety_margin: 安全系数
    """
    # 预估峰值
    projected_peak = base_load * growth_rate * peak_factor
    
    # 考虑安全余量
    required_capacity = projected_peak * safety_margin
    
    return {
        "base_load": base_load,
        "projected_peak": projected_peak,
        "required_capacity": required_capacity,
        "current_capacity": current_capacity,
        "gap": required_capacity - current_capacity,
    }

# 示例计算
planning = capacity_planning(
    base_load=1000,           # 日常 1000 QPS
    growth_rate=1.5,          # 同比增长 50%
    peak_factor=5.0,          # 大促峰值是日常 5 倍
    safety_margin=1.2,        # 20% 安全余量
)

print(f"""
┌────────────────────────────────────────────────────────────────────────────┐
│                          大促容量规划                                      │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  日常基线: {planning['base_load']} QPS                                         │
│  同比增长: ×{planning['growth_rate']}                                              │
│  预估峰值: {planning['projected_peak']} QPS                                       │
│  安全余量: ×{planning['safety_margin']}                                              │
│  ──────────────────────────────────────────                                │
│  所需容量: {planning['required_capacity']} QPS                                       │
│  当前容量: {planning['current_capacity']} QPS                                       │
│  ──────────────────────────────────────────                                │
│  缺口: {planning['gap']} QPS，需要扩容                                       │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
""")
```

### 6.3 降级熔断策略

```python
# 降级熔断策略示例

degradation_strategies = {
    # 模型级别降级
    "model_degradation": {
        "level_1": {
            "condition": "GPU 显存紧张",
            "action": "减少 max_batch_size",
            "impact": "吞吐略降，延迟不变",
        },
        "level_2": {
            "condition": "GPU 不足",
            "action": "切换到量化模型",
            "impact": "质量略降，延迟降低",
        },
        "level_3": {
            "condition": "严重不足",
            "action": "返回"服务繁忙，请稍后重试"",
            "impact": "服务降级",
        },
    },
    
    # 功能降级
    "feature_degradation": {
        "streaming": {
            "enabled": True,
            "fallback": "关闭 streaming，改为同步返回",
        },
        "beam_search": {
            "enabled": True,
            "fallback": "切换到 greedy decoding",
        },
        "context_length": {
            "enabled": 4096,
            "fallback": 2048,  # 降级到短上下文
        },
    },
    
    # 熔断规则
    "circuit_breaker": {
        "error_threshold": 0.05,        # 5% 错误率触发
        "timeout": 10,                  # 10 秒超时
        "recovery_timeout": 60,         # 60 秒后尝试恢复
        "half_open_requests": 3,        # 半开状态放行 3 个请求
    },
}
```

---

## 7. 跨团队协作

### 7.1 SRE 作为协同枢纽

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         SRE 协同架构                                       │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│                              ┌─────────┐                                  │
│                              │  SRE    │                                  │
│                              │  团队   │                                  │
│                              └────┬────┘                                  │
│                                   │                                        │
│         ┌───────────────┬─────────┼─────────┬───────────────┐             │
│         │               │         │         │               │             │
│         ▼               ▼         ▼         ▼               ▼             │
│    ┌─────────┐    ┌─────────┐ ┌───────┐ ┌─────────┐   ┌─────────┐         │
│    │ 研发团队 │    │ 测试团队 │ │ SRE   │ │ 产品团队 │   │ 客户 TAM │         │
│    └────┬────┘    └────┬────┘ │(枢纽) │ └────┬────┘   └────┬────┘         │
│         │               │       │       │       │               │             │
│         │               │       │       │       │               │             │
│         │   需求/反馈 ──┼───────┼───────┼──────▶ 反馈/需求   │             │
│         │               │       │       │               │             │
│         │◀─── 技术支持 ─┼───────┼───────┼────── 稳定性承诺 ─│             │
│         │               │       │       │               │             │
│         │               │       │       │               │             │
│         └───────────────┴───────┴───────┴───────────────┘             │
│                                                                            │
│  【SRE 的价值】                                                            │
│  ─────────────                                                            │
│  • 统一技术接口，减少研发与外部的直接沟通                                │
│  • 提供稳定性和容量的专业视角                                            │
│  • 推动标准化和自动化                                                    │
│  • 建立信任和透明度                                                      │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 7.2 沟通模板

```python
# 故障通报模板

fault_notification = """
【故障通报 #{id}】

📍 故障概要
━━━━━━━━━━
时间: {time}
级别: {level}
影响: {impact}
状态: {status}

🔍 原因
━━━━━━━━
{cause}

🛠 处置
━━━━━━━━
{action}

⏱ 时间线
━━━━━━━━━
{timeline}

📊 影响
━━━━━━━━
{affected}

✅ 后续
━━━━━━━━
{follow_up}

---
如有疑问请联系: {contact}
"""

# SLO 报告模板
slo_report = """
【{month} 月 SLO 报告】

📊 概览
━━━━━━━━
• 训练平台可用性: {training_availability} (目标: 99%)
• 推理平台可用性: {inference_availability} (目标: 99.9%)
• 平均 MTTR: {mttr}

📈 Error Budget 状态
━━━━━━━━━━━━━━━━━━━━
• 训练平台: {training_eb}% 已消耗 / {training_eb_total}% 总预算
• 推理平台: {inference_eb}% 已消耗 / {inference_eb_total}% 总预算

📋 重大故障
━━━━━━━━━━━
{incidents}

🎯 改进计划
━━━━━━━━━━━
{improvements}
"""
```

---

## 8. 项目经历包装

### 8.1 K8s 运维 → SRE 能力映射

```
┌────────────────────────────────────────────────────────────────────────────┐
│                    K8s 运维经验 → 大模型 SRE 映射                         │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【你的 K8s 经验】            →    【SRE 能力要求】                       │
│  ─────────────────                ────────────────────                       │
│                                                                            │
│  集群可用性 > 99.9%             SLO 设计达成                            │
│  故障响应和处理                  故障应急响应                             │
│  监控告警体系                    可观测性建设                              │
│  容量规划                        容量评估和规划                            │
│  变更发布                        变更管控三板斧                            │
│  故障复盘和改进                  复盘闭环                                 │
│  跨团队项目协作                  跨团队协同                               │
│  文档和 Runbook                  知识沉淀                                 │
│  大版本升级保障                  大促保障                                 │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 8.2 STAR 项目准备

#### 项目 1: 集群稳定性保障

```
S (情境): 
"我负责 50+ 节点的 K8s 集群，月均故障 3-5 次，影响业务稳定性"

T (任务):
"需要将集群可用性从 99.5% 提升到 99.9%，故障响应时间从 15min 降到 5min"

A (行动):
1. 建设可观测性体系
   - 部署 Prometheus + Grafana
   - 定义核心 SLI/SLO
   - 配置智能告警（降低噪音 60%）

2. 优化故障响应
   - 制定故障分级标准
   - 建立 P0/P1 紧急响应机制
   - 明确 Oncall 职责

3. 预防性措施
   - 资源容量预警
   - 变更管控流程
   - 定期健康检查

R (结果):
- 集群可用性: 99.5% → 99.9% ✓
- 故障响应时间: 15min → 3min ✓
- MTTR: 45min → 15min ✓
```

#### 项目 2: 大版本升级

```
S (情境): 
"需要将 K8s 从 1.23 升级到 1.26，涉及 50+ 节点，4 个业务团队"

T (任务):
"零故障完成升级，最小化业务影响"

A (行动):
1. 变更规划
   - 制定三阶段灰度方案
   - 编写回滚方案和演练
   
2. 风险识别
   - 梳理依赖关系
   - 识别兼容性风险
   - 制定应急预案

3. 协同推进
   - 组织多团队评审
   - 建立沟通机制
   - 24h 值班护航

R (结果):
- 升级期间零 P0/P1 故障
- 业务影响 < 0.01%
- 沉淀升级手册供后续复用
```

#### 项目 3: 监控体系从 0 到 1

```
S (情境): 
"团队没有统一监控，故障发现依赖人工，响应被动"

T (任务):
"建设统一的监控告警体系，实现主动发现问题"

A (行动):
1. 指标梳理
   - 定义 SLI (成功率、延迟、错误率)
   - 设置 SLO 目标
   - 建立 Error Budget 监控

2. 告警治理
   - 按业务分级告警
   - 智能聚合减少噪音
   - 建立告警升级机制

3. Dashboard 建设
   - 业务大盘
   - 核心指标趋势
   - 容量预警

R (结果):
- 故障发现时间: 15min → 2min
- 告警噪音降低 70%
- 主动发现率: 30% → 80%
```

---

## 9. 反问面试官的问题

```
┌────────────────────────────────────────────────────────────────────────────┐
│                       反问面试官的问题                                     │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【关于团队】                                                              │
│  ──────────                                                               │
│  • 团队规模和分工是怎样的？（SRE 和研发比例？）                          │
│  • 这个岗位在团队中的定位是什么？（背靠背支持 vs 平台化？）              │
│  • 主要服务哪些业务方？                                                  │
│                                                                            │
│  【关于挑战】                                                              │
│  ──────────                                                               │
│  • 目前团队面临的最大挑战是什么？                                        │
│  • 大模型场景的稳定性保障和传统服务有什么区别？                          │
│  • 有哪些已知的稳定性短板需要优先解决？                                  │
│                                                                            │
│  【关于成长】                                                              │
│  ──────────                                                               │
│  • 公司对大模型技术的投入如何？                                          │
│  • 有没有大模型相关的培训或学习机会？                                    │
│  • 岗位的成长路径是怎样的？                                              │
│                                                                            │
│  【关于工作模式】                                                          │
│  ────────────────                                                          │
│  • 需要值夜班/oncall 吗？频率如何？                                      │
│  • 大促保障的周期是怎样的？                                              │
│  • 跨团队协作的主要模式是什么？                                          │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 附录：面试 Checklist

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          面试前检查清单                                    │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【SRE 核心知识】⭐⭐⭐                                                   │
│  □ SLI/SLO/SLA 区别和制定方法                                            │
│  □ Error Budget 概念和应用                                                │
│  □ 故障全生命周期管理流程                                                 │
│  □ 变更管控三板斧                                                         │
│  □ 可观测性三大支柱 (Metrics/Logs/Traces)                                │
│                                                                            │
│  【大模型架构】⭐⭐⭐                                                   │
│  □ PD 分离原理和优势                                                     │
│  □ KVCache 管理和优化                                                     │
│  □ 多机推理架构 (TP/PP)                                                  │
│  □ 训练常见故障和容错机制                                                │
│                                                                            │
│  【稳定性度量】⭐⭐⭐                                                   │
│  □ 大模型训练/推理 SLO 设计                                              │
│  □ 核心监控指标 (TTFT/TPOT/吞吐/错误率)                                │
│  □ 告警阈值设计原则                                                       │
│  □ 健康度评估模型                                                         │
│                                                                            │
│  【大促保障】⭐⭐                                                        │
│  □ 大促保障全流程                                                         │
│  □ 容量规划方法                                                           │
│  □ 降级熔断策略                                                           │
│                                                                            │
│  【跨团队协作】⭐⭐                                                       │
│  □ SRE 作为协同枢纽的定位                                                │
│  □ 沟通模板和报告机制                                                     │
│                                                                            │
│  【项目经历】⭐⭐⭐⭐                                                   │
│  □ 准备 2-3 个 STAR 项目                                                 │
│  □ 能展示稳定性提升的量化结果                                            │
│  □ 能关联 K8s 经验到大模型 SRE                                           │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

---

*祝你面试顺利！*
