# Transform: LLM 训练流程完全指南

## 目录

1. [基础概念](#1-基础概念)
   - 1.1 Transformer 架构
   - 1.2 预训练 vs 微调
2. [预训练](#2-预训练)
   - 2.1 Next Token Prediction
   - 2.2 分布式训练
   - 2.3 多卡多机训练详解
3. [SFT 有监督微调](#3-sft-有监督微调)
   - 3.1 数据格式
   - 3.2 数据预处理
   - 3.3 微调方法
   - 3.4 LoRA 深入详解
     - 3.4.1 LoRA 基础概念
     - 3.4.2 LoRA 架构详解
     - 3.4.3 LoRA 超参数详解
     - 3.4.4 LoRA 训练配置 ← 【大幅扩展】
     - 3.4.5 LoRA 高级技巧
     - 3.4.6 LoRA 效果评估
     - 3.4.7 训练 Loss 解读 ← 【新增】
     - 3.4.8 超参数速查表 ← 【新增】
   - 3.5 QLoRA 详解
   - 3.6 Loss 设计
4. [RLHF](#5-rlhf)
   - 5.1 Reward Model
   - 5.2 PPO/DPO
5. [知识蒸馏](#6-知识蒸馏)
6. [其他任务类型](#7-其他任务类型)
   - 7.1 回归与分数预测
   - 7.2 文本检索
   - 7.3 多模态
7. [模型优化：量化和剪枝](#8-模型优化量化和剪枝)
   - 8.1 模型量化 (Quantization)
   - 8.2 模型剪枝 (Pruning)
8. [vLLM 推理部署](#9-vllm-推理部署)
   - 9.1 vLLM 简介
   - 9.2 快速上手
   - 9.3 多卡推理配置
   - 9.4 vLLM 高级配置
   - 9.5 SGLang 推理框架 ← 【新增】
   - 9.6 生产部署
9. [微调方法选型](#10-微调方法选型)
10. [Loss 选型](#11-loss-选型)
11. [常见问题与解决方案](#12-常见问题与解决方案)
12. [附录](#附录)

---

# 1. 基础概念

## 1.1 Transformer 架构

### 核心架构：Transformer

在进入训练流程前，我们需要理解 LLM 的心脏——**Transformer**。它改变了以往 AI 处理序列数据（如文字）的方式。

- **注意力机制 (Attention)：** 这是 Transformer 的灵魂。它允许模型在处理一个词时，自动计算这个词与句子中其他所有词的相关性。
- **并行处理：** 相比于旧的 RNN 架构，Transformer 可以同时处理整个句子，这使得大规模并行训练成为可能。

### 运行底层逻辑：三个关键阶段

我们可以通过以下三个维度来深入探讨：

1. **预训练 (Pre-training) - "无师自通"的博学者**
   - **目标：** 让模型学习语言规律和世界知识。
   - **逻辑：** 在数以万亿计的文本上进行"完形填空"。
   - **产出：** 基座模型 (Base Model)。

2. **有监督微调 (SFT) - "学徒式"的规矩养成**
   - **目标：** 让模型学会理解人的指令（Instruction Following）。
   - **逻辑：** 使用高质量的"问题-答案"对进行训练。
   - **产出：** 指令微调模型 (Instruct/Chat Model)。

3. **RLHF - "三观"与偏好的精雕细琢**
   - **目标：** 让回答更符合人类的偏好、安全且有用。
   - **逻辑：** 引入**奖励模型 (Reward Model)**，通过人类反馈优化。
   - **产出：** 最终对齐 (Alignment) 后的成品模型。

---

## 1.2 预训练 vs 微调

### 预训练 (Pre-training)

如果把大模型比作一个人，预训练就是把它关在一个拥有人类所有书籍、网页、代码的图书馆里，让它自学。

- **它的唯一任务：** 预测下一个词（Next-token prediction）。
- **神奇的涌现（Emergence）：** 当"文字接龙"在万亿级别的单词上重复几百亿次后，模型学会了语法、逻辑、甚至世界常识。

**产出物：基座模型 (Base Model)**

此时的模型，知识渊博但"桀骜不驯"。你让它写代码，它可能不是在写代码，而是在列举。

### 微调 (Fine-tuning)

微调是在预训练模型的基础上，使用特定任务的数据进行进一步训练。

```
┌────────────────────────────────────────────────────────────────────┐
│                        预训练 vs 微调对比                            │
├────────────────────────────────────────────────────────────────────┤
│                                                                    │
│  预训练                            │ 微调                           │
│  ────────────────────────────────┼──────────────────────────────    │
│  数据：数万亿 token               │ 数据：数万-数百万 token         │
│  目标：学习通用知识               │ 目标：学习特定任务能力          │
│  成本：极高（数百万美元）         │ 成本：较低（数千-数万美元）     │
│  时间：数月                       │ 时间：数小时-数天              │
│  硬件：千卡集群                  │ 硬件：单卡-多卡               │
│                                                                    │
└────────────────────────────────────────────────────────────────────┘
```

---

# 2. 预训练

## 2.1 Next Token Prediction

### 前向传播 (Forward Pass)

假设我们输入序列的前文是"**今天天气很**"，目标（真实的下一个词）是"**好**"。

1. 这 5 个字首先被转化为词向量（Embeddings），穿过几十层 Transformer Block。
2. 在最后一层，模型会输出一个包含了词表大小的向量，也就是 **Logits**。
3. **Softmax 激活：** 把 Logits 变成概率分布。

$$
\text{Softmax}(z_i) = \frac{e^{z_i}}{\sum_{j} e^{z_j}}
$$

此时，模型可能会给出预测："好"的概率是 0.1，"错"的概率是 0.6。

### 损失函数 (Loss Function)

在语言模型中，最常用的是**交叉熵损失 (Cross-Entropy Loss)**。

$$
L = -\sum_{i} y_i \log(\hat{y}_i)
$$

因为真实分布中只有目标词 $y_{true} = 1$，其余都是 0，所以公式简化为：$L = -\log(0.1)$。

### 反向传播 (Backpropagation)

核心是微积分中的**链式法则 (Chain Rule)**。误差信号从最后一层开始，一层一层向后传递。

### 优化器更新 (Optimizer Step)

最常用的是 **AdamW**：

$$
W_{new} = W_{old} - \eta \cdot \frac{\partial L}{\partial W}
$$

## 2.2 分布式训练

### 数据工程

| 数据类型 | 占比 | 特点 |
|---------|------|------|
| 网页抓取 | 60-70% | 体量大，噪声多 |
| 书籍语料 | 5-10% | 质量高，覆盖窄 |
| 代码 | 5-15% | 结构化，需去重 |

### 并行策略

- **数据并行 (DP)：** 多个样本并行处理，不同 GPU 处理不同 batch
- **张量并行 (TP)：** 将单个层的权重矩阵切分到多张卡
- **流水线并行 (PP)：** 将不同层放到不同设备
- **ZeRO 优化：** 将优化器状态、梯度、参数分片

## 2.3 多卡多机训练详解

### 单机多卡 vs 多机多卡

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         分布式训练架构对比                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【单机多卡】                           【多机多卡】                        │
│  ─────────────────────────              ─────────────────────────          │
│  • 所有 GPU 在同一台机器                 • GPU 分布在多台机器                │
│  • NVLink 高速互联（900 GB/s）           • 网络连接（InfiniBand / RoCE）     │
│  • 通信带宽高，延迟低                    • 通信带宽较低（100-400 Gb/s）      │
│  • 适合中小模型（7B-70B）                • 适合超大模型（100B+）            │
│  • 扩展性有限（8-16 卡）                • 可扩展到上千卡                    │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### DeepSpeed 分布式训练

DeepSpeed 是微软开源的深度学习优化库，支持 ZeRO、D Pipeline、Tensor Parallelism 等特性。

#### DeepSpeed 配置示例

```python
# ds_config.json
{
    "train_batch_size": 64,
    "gradient_accumulation_steps": 4,
    "fp16": {
        "enabled": true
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
        "contiguous_gradients": true
    },
    "gradient_clipping": 1.0,
    "wall_clock_breakdown": false
}
```

#### 启动多机训练

```bash
# 节点 0（master）
deepspeed --num_gpus=8 --num_nodes=2 --node_rank=0 --master_addr=192.168.1.1 \
    train.py --deepspeed ds_config.json

# 节点 1
deepspeed --num_gpus=8 --num_nodes=2 --node_rank=1 --master_addr=192.168.1.1 \
    train.py --deepspeed ds_config.json
```

#### ZeRO 三个阶段

| 阶段 | 分片内容 | 显存节省 | 通信量 |
|------|---------|---------|--------|
| **ZeRO-1** | 优化器状态 | ~4x | 少 |
| **ZeRO-2** | 优化器状态 + 梯度 | ~8x | 中 |
| **ZeRO-3** | 优化器状态 + 梯度 + 参数 | ~N倍（N=GPU数） | 多 |

```python
# ZeRO-3 配置示例
zero_optimization = {
    "stage": 3,
    "reduce_bucket_size": 1e6,
    "stage3_prefetch_bucket_size": 1e6,
    "stage3_param_persistence_threshold": 1e4,
    "stage3_max_live_parameters": 1e9,
    "stage3_max_reuse_distance": 1e9
}
```

### PyTorch FSDP (Fully Sharded Data Parallel)

FSDP 是 PyTorch 原生的分布式训练方案，与 DeepSpeed 功能类似。

```python
from torch.distributed.fsdp import FullyShardedDataParallel as FSDP
from torch.distributed.fsdp import MixedPrecision, ShardingStrategy
from torch.distributed.fsdp.wrap import transformer_auto_wrap_policy

# 混合精度配置
mp_policy = MixedPrecision(
    param_dtype=torch.float16,
    reduce_dtype=torch.float16,
    buffer_dtype=torch.float16,
)

# FSDP 包装模型
model = FSDP(
    model,
    sharding_strategy=ShardingStrategy.FULL_SHARD,  # ZeRO-3 等价
    mixed_precision=mp_policy,
    auto_wrap_policy=transformer_auto_wrap_policy,
    device_id=torch.cuda.current_device(),
)

# 多机启动脚本
# python -m torch.distributed.run \
#     --nnodes=2 \
#     --nproc_per_node=8 \
#     --rdzv_id=123 \
#     --rdzv_backend=c10d \
#     --rdzv_endpoint=192.168.1.1:29500 \
#     train.py
```

### Megatron-LM 张量并行

Megatron-LM 是 NVIDIA 开发的张量并行训练框架，适用于超大规模模型。

```python
# 张量并行配置
tensor_parallel = {
    'tp_size': 8,  # 8 卡并行
    'pipeline_model_parallel_size': 1,
}

# 模型并行初始化
model = parallelize_model(model, tensor_parallel)

# 启动命令
# torchrun --nproc_per_node=8 --nnodes=2 train.py
```

### 混合并行策略（推荐配置）

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         混合并行最佳实践                                    │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【千亿参数模型（100B+）】                                                  │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • 16 节点 × 8 卡 = 128 GPU                                               │
│  • 张量并行 TP=8：每张卡只存 1/8 层参数                                     │
│  • 流水线并行 PP=4：每个节点处理 1/4 层                                      │
│  • 数据并行 DP=4：batch size 分到 4 份                                       │
│  • ZeRO-3 + CPU Offload：参数卸载到内存                                    │
│                                                                            │
│  【百亿参数模型（70B）】                                                    │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • 8 节点 × 8 卡 = 64 GPU                                                 │
│  • 张量并行 TP=8：单节点内 TP                                                │
│  • 流水线并行 PP=8：多节点间 PP                                              │
│  • ZeRO-2：梯度分片                                                       │
│                                                                            │
│  【七十亿参数模型（7B）】                                                   │
│  ─────────────────────────────────────────────────────────────────────────  │
│  • 1-2 节点 × 8 卡 = 8-16 GPU                                             │
│  • ZeRO-2 或 ZeRO-3                                                      │
│  • TP=8（单节点内）                                                       │
│  • 无需 PP                                                                │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 通信优化

| 优化技术 | 说明 | 适用场景 |
|---------|------|---------|
| **NCCL** | NVIDIA GPU 通信库，支持多种网络 | InfiniBand/RoCE |
| **Gloo** | PyTorch 通用通信后端 | 以太网/本地网络 |
| **梯度压缩** | Top-K / Quantization 压缩梯度 | 带宽受限场景 |
| **异步通信** | 计算与通信重叠 | 所有场景 |
| **桶化通信** | 批量聚合梯度减少通信次数 | ZeRO-2/3 |

```python
# 启用异步 ZeRO 通信
zero_optimization = {
    "stage": 3,
    "overlap_comm": true,  # 计算与通信重叠
    "contiguous_gradients": true,
}
```

### 训练稳定性配置

```python
# 稳定训练关键配置
stability_config = {
    # 1. 混合精度
    "bf16": {"enabled": True},  # 优先使用 BF16
    # "fp16": {"enabled": True, "loss_scale": "dynamic"},
    
    # 2. 学习率调度
    "scheduler": {
        "type": "cosine",
        "warmup_ratio": 0.01,  # 1% warmup
    },
    
    # 3. 梯度处理
    "gradient_clipping": 1.0,
    "gradient_accumulation_steps": 4,
    
    # 4. 监控指标
    "monitoring": {
        "log_grad_norm": True,
        "log_param_norm": True,
        "log_loss_scale": True,
    }
}
```

---

# 3. SFT 有监督微调

## 3.1 数据格式

### 格式对比总览

| 格式 | 特点 | 适用场景 |
|-----|------|---------|
| **Alpaca** | 简单，指令-输入-输出 | 快速实验 |
| **ChatML** | 角色标记清晰 | 生产环境 |
| **ShareGPT** | 从真实对话收集 | 对话数据 |
| **Llama 3** | 特殊 token 丰富 | Llama 系列 |
| **Qwen** | 支持工具调用 | 阿里系模型 |

### ChatML 格式（推荐）

```json
{
  "messages": [
    {"role": "system", "content": "你是一个有帮助的AI助手。"},
    {"role": "user", "content": "请解释什么是量子计算。"},
    {"role": "assistant", "content": "量子计算是一种利用量子力学原理进行信息处理的计算方式..."}
  ]
}
```

### 训练时的 Loss 计算

**关键点：** SFT 训练时，**只计算 Response 部分的 Loss**，System 和 User 的 Loss 不参与反向传播。

## 3.2 数据预处理

### 预处理流水线

```
原始数据 → 清洗 → 去重 → 质量评估 → 格式转换 → 数据划分
```

### 数据清洗

```python
class DataCleaner:
    """基础数据清洗"""
    
    def clean(self, sample):
        # 1. 去除特殊字符
        sample['instruction'] = self.remove_special_chars(sample['instruction'])
        sample['output'] = self.remove_special_chars(sample['output'])
        
        # 2. 去除 HTML 标签
        sample['output'] = self.remove_html(sample['output'])
        
        # 3. 标准化空白字符
        sample['output'] = ' '.join(sample['output'].split())
        
        return sample
    
    def remove_html(self, text):
        import re
        return re.sub(r'<[^>]+>', '', text)
```

### 数据去重

```python
# MinHash 去重
from datasketch import MinHash, MinHashLSH

def deduplicate_minhash(documents, threshold=0.8):
    lsh = MinHashLSH(threshold=threshold, num_perm=128)
    
    for i, doc in enumerate(documents):
        tokens = doc.split()
        m = MinHash(num_perm=128)
        for token in tokens:
            m.update(token.encode('utf8'))
        lsh.insert(f"doc_{i}", m)
    
    return lsh  # 返回去重后的结果
```

### 质量评估

```python
class QualityScorer:
    """多维度质量评分"""
    
    def score(self, sample):
        scores = {
            # 长度评分
            'length_score': self.score_length(sample),
            
            # 重复度评分
            'repeat_score': self.score_repetition(sample),
            
            # 格式评分
            'format_score': self.score_format(sample),
            
            # 语言质量评分
            'language_score': self.score_language(sample),
        }
        
        # 综合评分
        final_score = sum(scores.values()) / len(scores)
        return final_score, scores
    
    def score_length(self, sample):
        output_len = len(sample.get('output', ''))
        # 太短或太长都不好
        if output_len < 20 or output_len > 5000:
            return 0.0
        return min(1.0, output_len / 500)
```

## 3.3 微调方法

### 方法对比

| 方法 | 参数量 | 显存占用 | 效果上限 | 适用场景 |
|-----|--------|---------|---------|---------|
| **全参微调** | 100% | 非常高 | 最高 | 大厂/研究 |
| **LoRA** | 0.1%~10% | 高 | 高 | 企业级应用 |
| **QLoRA** | 0.1%~5% | 中低 | 中高 | 个人/小团队 |
| **冻结微调** | 0.01%~1% | 低 | 中等 | 快速实验 |

### 显存估算

```
全参微调显存 ≈ (参数总量 × 2 + BatchSize × SeqLen² × 4) × 1.2 / 1024² GB
LoRA 显存 ≈ (原模型加载 + LoRA参数 × 4 + BatchSize × SeqLen² × 4) / 1024² GB
QLoRA 显存 ≈ (原模型加载 / 4 + LoRA参数 × 4 + BatchSize × SeqLen² × 4) / 1024² GB
```

### 硬件配置推荐

```
【消费级 GPU - RTX 3090/4090 (24GB)】
• 7B 模型：QLoRA (NF4) + LoRA
• 13B 模型：QLoRA (NF4) + LoRA（batch=1）

【专业级 GPU - A100 40GB】
• 7B 模型：LoRA / 全参微调
• 13B 模型：LoRA / QLoRA
• 70B 模型：QLoRA + LoRA

【多卡 A100 集群】
• 7B-70B：LoRA / 全参微调 + 分布式训练
```

---

## 3.4 LoRA 深入详解

### 3.4.1 LoRA 基础概念

#### 什么是 LoRA？

**LoRA (Low-Rank Adaptation)** 是一种参数高效微调方法，核心思想是：**冻结预训练模型的权重，只训练少量低秩矩阵**。

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              LoRA 核心思想                                 │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  传统全参微调:                                                            │
│  ─────────────                                                            │
│  原始权重 W₀ ∈ ℝ^(d×k)                                                   │
│  更新: W = W₀ + ΔW    (ΔW 同样是 d×k 矩阵)                               │
│  参数量: d × k                                                           │
│                                                                            │
│  LoRA:                                                                     │
│  ─────                                                                     │
│  原始权重 W₀ ∈ ℝ^(d×k)  【冻结，不更新】                                  │
│  新增: W = W₀ + BA    (B ∈ ℝ^(d×r), A ∈ ℝ^(r×k))                        │
│  参数量: d×r + r×k = r×(d+k)  << d×k                                     │
│                                                                            │
│  其中 r << min(d, k)，称为 "rank"（秩）                                   │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### 为什么 LoRA 有效？

**内在秩假说 (Intrinsic Rank Hypothesis)**：
- 研究发现预训练语言模型虽然参数量大，但其任务相关参数更新可能在一个**低秩子空间**中
- 即 ΔW 可以被低秩分解：ΔW ≈ BA，且 r 可以很小

**数学证明（简化版）**：
```
给定 ΔW ∈ ℝ^(d×k)，其奇异值分解为：
ΔW = U Σ V^T

取前 r 个奇异值：
ΔW_r = U_r Σ_r V_r^T

则 ||ΔW - ΔW_r||_F ≤ Σ_{i>r} σ_i ≤ √(d×k) × σ_{r+1}

当 ΔW 的秩 r' << min(d,k) 时，r 个奇异值就能很好地近似
```

#### LoRA 的前向传播流程

```
输入 x
    │
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                         前向传播 (Forward)                            │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  原始路径:                                                           │
│  x → [冻结 W₀] → W₀x → 输出                                          │
│                                                                     │
│  LoRA 路径:                                                         │
│  x → [冻结 W₀] → W₀x    ───→ 加法 ──→ 输出                         │
│          ↓                              ↑                            │
│         x → [LoRA: A×B] → BAx ─────────┘                          │
│                    │                                                │
│                    ↓                                                │
│               (r << d,k)                                            │
│                                                                     │
│  最终: h = W₀x + (α/r) × BAx                                       │
│        (α 是缩放因子，控制 LoRA 的影响强度)                          │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

#### LoRA 的反向传播流程

```
┌─────────────────────────────────────────────────────────────────────┐
│                         反向传播 (Backward)                           │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  Loss ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ← ←    │
│   │                                                                 │
│   │  ∂L/∂h                                                          │
│   ▼                                                                 │
│  ┌──────────┐                                                      │
│  │  损失函数  │                                                      │
│  └────┬─────┘                                                      │
│       │  ∂L/∂h                                                     │
│       ▼                                                             │
│  ┌──────────────────────────────────────────┐                        │
│  │  h = W₀x + (α/r) × BAx                  │                        │
│  │       │        │                         │                        │
│       │        │  ∂L/∂h 会被分叉            │                        │
│       │        ▼                            │                        │
│       │   传入 LoRA 路径 (A, B)              │                        │
│       │                                    │                        │
│       │   ∂L/∂B = (α/r) × ∂L/∂h × x^T × A^T │                     │
│       │   ∂L/∂A = (α/r) × B^T × ∂L/∂h × x^T │                     │
│       │                                    │                        │
│       │   ⚠️ W₀ 的梯度 = 0（冻结）         │                        │
│       └────────────────────────────────────┘                        │
│                                                                     │
│  梯度更新:                                                           │
│  A ← A - lr × ∂L/∂A                                               │
│  B ← B - lr × ∂L/∂B                                               │
│                                                                     │
│  ⚠️ 只有 A 和 B 被更新，W₀ 保持不变！                               │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

### 3.4.2 LoRA 架构详解

#### 完整的 LoRA 层

```python
class LoRALinear(nn.Module):
    """完整的 LoRA 层实现"""

    def __init__(self, in_features, out_features, r=8, lora_alpha=16, lora_dropout=0.0):
        super().__init__()
        self.r = r
        self.lora_alpha = lora_alpha
        self.scaling = lora_alpha / r  # 缩放因子

        # 原始权重（冻结）
        self.weight = nn.Parameter(
            torch.randn(out_features, in_features),
            requires_grad=False
        )
        self.bias = nn.Parameter(
            torch.zeros(out_features),
            requires_grad=False
        )

        # LoRA 参数（可训练）
        if r > 0:
            self.lora_A = nn.Parameter(torch.randn(r, in_features) * 0.01)
            self.lora_B = nn.Parameter(torch.zeros(out_features, r))
        else:
            self.lora_A = None
            self.lora_B = None

        # Dropout（可选）
        self.lora_dropout = nn.Dropout(p=lora_dropout)

    def forward(self, x):
        # 原始输出
        original_output = F.linear(x, self.weight, self.bias)

        # LoRA 输出
        if self.r > 0:
            # x @ A^T @ B^T = (B @ A) @ x
            # 但 PyTorch 中: x @ W^T, 所以是 (W = B @ A) 的转置
            lora_output = x @ self.lora_A.t() @ self.lora_B.t()
            # 缩放 + Dropout
            lora_output = self.lora_dropout(lora_output) * self.scaling
            # 合并
            return original_output + lora_output
        else:
            return original_output
```

#### 不同的 LoRA 变体

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              LoRA 变体对比                                 │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【LoRA】原始版本                                                          │
│  • 只在 QKV 的 Q、V 上应用                                                │
│  • 参数量: 2 × d_model × r                                                │
│                                                                            │
│  【LoRA+】改进版本                                                         │
│  • 引入学习率因子 λA, λB                                                  │
│  • 建议 λA = 1, λB = A_orig / B_orig 的初始奇异值                        │
│                                                                            │
│  【DoRA】权重分解                                                          │
│  • 将权重分解为 magnitude + direction                                     │
│  • W = m × (W₀ + ΔW) / ||W₀ + ΔW||                                      │
│  • 效果更好但略慢                                                         │
│                                                                            │
│  【QLoRA】量化 LoRA                                                       │
│  • 基础模型量化到 NF4，LoRA 参数 BF16                                      │
│  • 显存大幅减少，精度损失小                                               │
│                                                                            │
│  【LoRA-FA】Frozen-A                              │
│  • A 随机初始化，B 零初始化                                               │
│  • 训练更稳定                                                             │
│                                                                            │
│  【AdaLoRA】自适应秩                                                       │
│  • 动态调整不同层的 rank                                                  │
│  • 重要性高的层用大 rank                                                  │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### 3.4.3 LoRA 超参数详解

#### 核心参数

| 参数 | 说明 | 推荐值 | 调参建议 |
|------|------|--------|----------|
| **r (rank)** | 低秩维度 | 4-64 | 复杂任务用大值，简单任务用小值 |
| **lora_alpha** | 缩放因子 | 2×r | 通常设为 r 的 1-2 倍 |
| **lora_dropout** | dropout 率 | 0.0-0.1 | 通常 0.05 或 0.1 |
| **target_modules** | 应用目标 | q_proj, v_proj | 可扩展到 k, o, gate, up, down |

#### rank (r) 选择指南

```
┌────────────────────────────────────────────────────────────────────────────┐
│                            rank 选择参考表                                  │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  任务复杂度          │  推荐 r 值   │  参数量（相对）  │  效果             │
│  ────────────────────┼─────────────┼─────────────────┼─────────────────│
│  简单分类/情感分析   │  2-8        │  0.1%            │  尚可             │
│  指令微调/对话       │  8-16       │  0.5%            │  良好             │
│  领域微调           │  16-32      │  1%              │  优秀             │
│  复杂推理/代码       │  32-64      │  2%              │  最佳             │
│  多任务学习         │  64-128     │  3-5%            │  接近全参         │
│                                                                            │
│  ⚠️ rank 越大，LoRA 参数量越多，但并非越好                                 │
│  ⚠️ 超过一定阈值后，增加 rank 收益递减                                    │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### lora_alpha 与 scaling 的关系

```python
# scaling 的两种理解方式

# 方式 1: 直接设置 alpha
lora_alpha = 16
r = 8
scaling = lora_alpha / r  # = 2.0

# 前向传播: h = W₀x + scaling × BAx
# 即 h = W₀x + (16/8) × BAx = W₀x + 2.0 × BAx

# 方式 2: 在训练时动态调整 learning rate
"""
技巧:
- 如果 scaling 较小 (如 0.1)，LoRA 影响小，可以用大学习率
- 如果 scaling 较大 (如 16)，LoRA 影响大，应该用小学习率

推荐做法: 固定 scaling=1，只调整 alpha
lora_alpha = r  # 这样 scaling = 1
然后在训练时让 A, B 自然学习
"""
```

#### target_modules 选择

```python
# 推荐配置
target_modules_config = {

    # 【基础配置】适用于大多数场景
    "default": ["q_proj", "v_proj"],

    # 【扩展配置】适用于复杂任务
    "extended": ["q_proj", "k_proj", "v_proj", "o_proj"],

    # 【全面配置】接近全参效果
    "full": [
        "q_proj", "k_proj", "v_proj", "o_proj",  # Attention
        "gate_proj", "up_proj", "down_proj",       # FFN
    ],

    # 【极简配置】节省显存
    "minimal": ["q_proj"],
}
```

**参数量对比**：

| 配置 | 7B 模型可训练参数 | 相对比例 |
|------|-----------------|---------|
| q_proj, v_proj | ~4M | 0.05% |
| q, k, v, o proj | ~16M | 0.2% |
| 全 Attention + FFN | ~42M | 0.6% |

### 3.4.4 LoRA 训练配置

#### 完整的 LoRA 训练脚本

```python
from peft import LoraConfig, get_peft_model, TaskType
from transformers import (
    AutoModelForCausalLM,
    AutoTokenizer,
    TrainingArguments,
    Trainer,
)

# 1. 加载模型
model = AutoModelForCausalLM.from_pretrained(
    "meta-llama/Llama-2-7b-hf",
    device_map="auto",
    torch_dtype=torch.bfloat16,
)

tokenizer = AutoTokenizer.from_pretrained("meta-llama/Llama-2-7b-hf")
tokenizer.pad_token = tokenizer.eos_token

# 2. LoRA 配置
lora_config = LoraConfig(
    # 任务类型
    task_type=TaskType.CAUSAL_LM,

    # 核心参数
    r=16,                          # rank
    lora_alpha=32,                 # 缩放因子
    lora_dropout=0.05,             # dropout

    # 目标模块
    target_modules=[
        "q_proj",      # Query 投影
        "k_proj",      # Key 投影
        "v_proj",      # Value 投影
        "o_proj",      # Output 投影
        "gate_proj",   # FFN 门控
        "up_proj",     # FFN 上投影
        "down_proj",   # FFN 下投影
    ],

    # 高级参数
    bias="none",                   # 不训练 bias
    inference_mode=False,          # 训练模式
)

# 3. 应用 LoRA
model = get_peft_model(model, lora_config)
model.print_trainable_parameters()
# 输出: trainable params: 41,943,040 || all params: 6,738,415,616 || trainable%: 0.6225

# 4. 训练参数
training_args = TrainingArguments(
    output_dir="./lora_output",
    num_train_epochs=3,
    per_device_train_batch_size=4,
    gradient_accumulation_steps=4,       # 梯度累积
    learning_rate=2e-4,                  # 学习率（LoRA 通常用较大值）
    warmup_ratio=0.03,                  # 预热比例
    lr_scheduler_type="cosine",         # 学习率调度

    # 优化器
    optim="paged_adamw_32bit",         # 分页 AdamW（节省显存）

    # 显存优化
    fp16=False,
    bf16=True,                          # 使用 BF16
    gradient_checkpointing=True,         # 梯度检查点

    # 日志与保存
    logging_steps=10,
    save_strategy="epoch",
    save_total_limit=3,

    # 其他
    group_by_length=True,               # 按长度分组
    max_grad_norm=0.3,                   # 梯度裁剪
)

# 5. 开始训练
trainer = Trainer(
    model=model,
    args=training_args,
    train_dataset=train_dataset,
    eval_dataset=eval_dataset,
    tokenizer=tokenizer,
)

trainer.train()
```

#### 优化器详解

```python
# Transformers 支持的优化器
optimizers_config = {

    # 【AdamW】最常用
    "adamw_torch": {
        "optim": "adamw_torch",
        "weight_decay": 0.01,           # 权重衰减，防止过拟合
        # AdamW = Adam + L2正则化
        # 公式: θ = θ - lr × (∂L/∂θ + λθ)
    },

    # 【AdamW 8bit】节省显存
    "adamw_8bit": {
        "optim": "adamw_8bit",
        "weight_decay": 0.01,
        "betas": (0.9, 0.999),
        "eps": 1e-8,
    },

    # 【Paged AdamW】分页管理状态，显存利用率高
    "paged_adamw_32bit": {
        "optim": "paged_adamw_32bit",
        "weight_decay": 0.01,
    },

    # 【Adafactor】自适应学习率，适合大batch
    "adafactor": {
        "optim": "adafactor",
        "weight_decay": 0.01,
        "scale_parameter": True,
        "relative_step": False,
    },
}
```

**优化器对比**：

| 优化器 | 显存占用 | 收敛速度 | 适用场景 |
|--------|---------|---------|---------|
| AdamW | 高 | 快 | 通用，推荐 |
| AdamW 8bit | 中 | 快 | 显存不足时 |
| Paged AdamW | 低（最优） | 快 | 生产训练 |
| Adafactor | 低 | 中 | 大 batch / 长序列 |
| SGD + Momentum | 低 | 需调参 | 简单任务 |

#### 学习率详解（重点）

**原理**：

```
学习率 lr = 步长，每次更新的幅度

θ_new = θ_old - lr × ∂L/∂θ

lr 过大 → 参数更新幅度大，可能跳过最优点
lr 过小 → 参数更新幅度小，收敛极慢
```

**训练示例**：

```python
# ========== 场景 1: lr 过大 ==========
training_args = TrainingArguments(
    learning_rate=1e-2,  # ❌ 太大！全参微调的 lr 用到 LoRA 上
)

# 训练日志:
# Step 100: loss=2.34
# Step 200: loss=8.91    ← 开始爆炸
# Step 300: loss=156.23
# Step 400: loss=nan
# 
# 现象: loss 急剧上升或变成 nan
# 原因: 步长太大，在 loss 曲面上"跳过"最优点
# 解决: 减小到 1e-4 ~ 3e-4

# ========== 场景 2: lr 过大（有 warmup）==========
training_args = TrainingArguments(
    learning_rate=1e-3,
    warmup_ratio=0.1,   # 10% warmup 可以缓解
)
# 结果: warmup 期间可能还好，之后爆炸

# ========== 场景 3: lr 过小 ==========
training_args = TrainingArguments(
    learning_rate=1e-6,  # ❌ 太小！
)
# 
# 训练日志:
# Step 100: loss=2.34
# Step 1000: loss=2.28   ← 几乎没有下降
# Step 5000: loss=2.21
# Step 10000: loss=2.15  ← 还在缓慢下降
# 
# 现象: loss 下降极慢，训练 1 万步效果还一般
# 原因: 步长太小，需要更多步数才能收敛
# 解决: 增大到 1e-4 ~ 3e-4

# ========== 场景 4: 合适的 lr ==========
training_args = TrainingArguments(
    learning_rate=2e-4,  # ✅ 推荐值
)
# 
# 训练日志:
# Step 100: loss=2.34
# Step 500: loss=1.45   ← 快速下降
# Step 1000: loss=0.92
# Step 2000: loss=0.68
# Step 3000: loss=0.55  ← 趋于稳定
```

**推荐配置**：

| 场景 | 学习率 | 说明 |
|------|--------|------|
| LoRA r=8-16 | 2e-4 ~ 3e-4 | 默认推荐 |
| LoRA r=32-64 | 1e-4 ~ 2e-4 | rank 大可用稍小 |
| QLoRA | 1e-4 ~ 2e-4 | 量化后建议稍小 |
| 全参微调 | 1e-5 ~ 5e-5 | 需要很小 |

#### 学习率调度器详解

```python
scheduler_configs = {

    # 【余弦退火】最推荐
    "cosine": {
        "lr_scheduler_type": "cosine",
        "num_cycles": 0.5,              # 余弦周期，0.5 = 半个周期
        "warmup_ratio": 0.03,           # 前3%步预热
    },

    # 【余弦退火 + 保持】后期保持最低学习率
    "cosine_with_restarts": {
        "lr_scheduler_type": "cosine_with_restarts",
        "num_cycles": 2,                 # 重启次数
        "warmup_ratio": 0.05,
    },

    # 【线性预热 + 余弦衰减】
    "cosine_annealing_warmup": {
        "lr_scheduler_type": "cosine_annealing_warmup",
        "warmup_steps": 100,            # 预热步数（绝对值）
        "max_steps": 1000,              # 总步数
    },

    # 【线性衰减】
    "linear": {
        "lr_scheduler_type": "linear",
        "warmup_ratio": 0.1,           # 10% 预热
    },

    # 【常数（不衰减）】适合 LoRA 快速实验
    "constant": {
        "lr_scheduler_type": "constant",
        "warmup_ratio": 0.0,            # LoRA 可不用预热
    },
}
```

**学习率曲线对比**：

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           学习率调度曲线对比                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  LR                                                                    │
│  ▲                                                                      │
│  │╲                                                                  │
│  │  ╲                                                                │
│  │    ╲___                                                          │
│  │        ╲__         ← Cosine                                       │
│  │           ‾‾‾‾‾‾‾                                                │
│  │                                                                    │
│  │╲──                                                         │
│  │  ╲──        ← Linear                                              │
│  │    ╲──                                                          │
│  │      ╲──                                                         │
│  │        ╲──‾‾‾‾                                                   │
│  │                                                                    │
│  │        ┌────┐  ┌────┐  ← Cosine with Restarts                      │
│  │        │    │  │    │                                                │
│  │        └────┘  └────┘                                                │
│  │                                                                    │
│  └──────────────────────────────────────────────────────────────▶ Step │
│                                                                            │
│  推荐: Cosine（大多数场景）                                              │
│  推荐: Constant（LoRA 快速实验）                                         │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

**训练示例**：

```python
# ========== 场景 1: Cosine 调度 ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    lr_scheduler_type="cosine",
    warmup_ratio=0.03,
    num_train_epochs=3,
)
# 
# 训练日志 (lr_scheduler):
# Step 1-30: lr 从 0 上升到 2e-4 (warmup)
# Step 31-1000: lr 平滑下降到 1.5e-4
# Step 1001-2000: lr 继续下降到 5e-5
# Step 2001-3000: lr 下降到 1e-6 (最小值)
# 
# 现象: 初期快速学习，后期精细调优
# 优点: 学习率平滑过渡，效果稳定

# ========== 场景 2: Constant 调度 ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    lr_scheduler_type="constant",
    warmup_ratio=0.0,  # 常配合无 warmup
)
# 
# 训练日志:
# Step 1: lr=2e-4
# Step 100: lr=2e-4
# Step 1000: lr=2e-4
# Step 3000: lr=2e-4  ← 一直保持不变
# 
# 现象: 学习率恒定
# 优点: 实现简单，适合快速实验
# 缺点: 可能错过最佳收敛点

# ========== 场景 3: Linear 调度 ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    lr_scheduler_type="linear",
    warmup_ratio=0.1,
)
# 
# 训练日志:
# Step 1-300: lr 从 0 上升到 2e-4 (warmup)
# Step 301-3000: lr 线性下降到 0
# 
# 现象: 学习率线性衰减到 0
# 缺点: 最后阶段学习率太小，可能欠拟合

# ========== 场景 4: Cosine with Restarts ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    lr_scheduler_type="cosine_with_restarts",
    num_cycles=2,  # 2 次重启
    warmup_ratio=0.05,
)
# 
# 训练日志:
# Step 1-150: lr 上升到 2e-4
# Step 151-750: lr 下降到接近 0
# Step 751: lr 跳回 2e-4  ← 重启
# Step 752-1350: lr 再次下降
# Step 1351: lr 再次跳回 2e-4  ← 第二次重启
# 
# 现象: 有多个"重置"周期
# 优点: 可能跳出局部最优
# 缺点: 需要更多调参
```

#### Warmup 详解

**原理**：

```
Warmup 阶段：lr 从 0 线性增长到目标值
正常阶段：按调度器衰减

目的：让模型在开始大量更新前先"热身"
原因：早期梯度可能很大，直接用大学习率会不稳定
```

**训练示例**：

```python
# ========== 场景 1: 没有 warmup，大 lr 起始 ==========
training_args = TrainingArguments(
    learning_rate=3e-4,
    warmup_ratio=0.0,  # ❌ 没有 warmup
)
# 
# 训练日志:
# Step 1: grad_norm=15.32    ← 初始梯度爆炸
# Step 2: loss=nan
# 
# 现象: 第一步就梯度爆炸或 loss=nan
# 原因: 模型初始权重随机，梯度可能很大
# 解决: 添加 warmup 或减小初始 lr

# ========== 场景 2: warmup 太少 ==========
training_args = TrainingArguments(
    learning_rate=3e-4,
    warmup_ratio=0.01,  # ⚠️ 只有 1%
)
# 
# 训练日志:
# Step 1: lr=0.0003
# Step 2: lr=0.0006
# Step 3: lr=0.0009  ← 快速上升到最大值
# Step 4: lr=0.0012
# ...
# Step 50: loss=3.21
# Step 100: loss=nan
# 
# 现象: warmup 期间 loss 上升
# 原因: warmup 太短，还没稳定就到高 lr

# ========== 场景 3: 合适的 warmup ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    warmup_ratio=0.03,  # ✅ 3% 预热
)
# 
# 训练日志:
# Step 1-30: lr 逐渐上升到 2e-4（预热阶段）
# Step 31: loss=2.34
# Step 100: loss=1.89  ← 稳定下降
# Step 500: loss=0.92
# 
# 现象: 平滑过渡到正常训练

# ========== 场景 4: LoRA 可不用 warmup ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    warmup_ratio=0.0,  # ✅ LoRA 对 warmup 不敏感
)
# 
# 原因: LoRA 只训练少量参数，初始梯度不会太大
# 注意: 如果使用较大 lr (如 > 1e-3)，建议加 warmup
```

**推荐配置**：

| 场景 | warmup_ratio | 说明 |
|------|-------------|------|
| 全参微调 | 0.03 ~ 0.1 | 必须 |
| LoRA 快速实验 | 0.0 | 可不用 |
| LoRA 正式训练 | 0.0 ~ 0.03 | 小值即可 |
| 长训练 (>10 epochs) | 0.05 ~ 0.1 | 需要更多 warmup |

#### 权重衰减 (Weight Decay) 详解

**原理**：

```
Weight Decay = L2 正则化

损失函数: L_total = L_task + λ × ||θ||²/2

效果:
• 防止权重过大，提升泛化能力
• 相当于给权重施加"惩罚"，让模型学得更平滑
• λ 越大，权重越小
```

**训练示例**：

```python
# ========== 场景 1: weight_decay 过大 ==========
training_args = TrainingArguments(
    weight_decay=1.0,  # ❌ 太大！
    learning_rate=2e-4,
)
# 
# 训练日志:
# Step 100: loss=2.34
# Step 500: loss=2.18   ← 下降很慢
# Step 1000: loss=1.98
# Step 2000: loss=1.85  ← 几乎不动
# 
# 现象: loss 几乎不下降，模型欠拟合
# 原因: 权重衰减太强，限制了模型学习能力
# 解决: 减小到 0.01 ~ 0.1

# ========== 场景 2: weight_decay 过小 ==========
training_args = TrainingArguments(
    weight_decay=0.0,  # ⚠️ 没有正则化
    learning_rate=2e-4,
)
# 
# 训练日志:
# Step 100: loss=0.92
# Step 500: loss=0.45
# Step 1000: loss=0.23
# Step 2000: loss=0.08
# eval_loss: 0.85  ← 验证 loss 反而上升！
# 
# 现象: 训练 loss 很低，但验证 loss 升高
# 原因: 没有正则化，过拟合了
# 解决: 添加 weight_decay=0.01 ~ 0.1

# ========== 场景 3: 合适的 weight_decay ==========
training_args = TrainingArguments(
    weight_decay=0.01,  # ✅ 推荐值
)
# 
# 训练日志:
# Step 100: loss=1.89
# Step 500: loss=0.92
# Step 1000: loss=0.68
# eval_loss: 0.72  ← 训练和验证接近，不过拟合
```

**注意事项**：

```python
# 默认情况下，bias 和 LayerNorm 不应用 weight_decay
# 这是因为它们的参数不需要正则化

# 手动设置排除
training_args = TrainingArguments(
    weight_decay=0.01,
)
# Transformers 会自动排除: bias, LayerNorm.weight

# 如果手动实现:
optimizer_grouped_parameters = [
    {
        "params": [p for n, p in model.named_parameters() 
                   if "bias" not in n and "ln" not in n.lower()],
        "weight_decay": 0.01,
    },
    {
        "params": [p for n, p in model.named_parameters() 
                   if "bias" in n or "ln" in n.lower()],
        "weight_decay": 0.0,
    },
]
```

#### 显存优化配置

**训练示例**：

```python
# ========== 场景 1: FP16 vs BF16 ==========

# FP16 配置
training_args = TrainingArguments(
    fp16=True,       # 使用 FP16
    bf16=False,
)
# 
# 问题:
# • 精度损失较大
# • 容易溢出 (overflow)
# • 训练不稳定
# • 现在基本不推荐

# BF16 配置 (推荐)
training_args = TrainingArguments(
    fp16=False,
    bf16=True,       # ✅ 推荐
)
# 
# 优点:
# • 动态范围更大 (与 FP32 相当)
# • 精度损失小
# • 训练更稳定
# • 几乎不需要担心溢出

# ========== 场景 2: 梯度检查点 ==========

# 不使用梯度检查点
training_args = TrainingArguments(
    gradient_checkpointing=False,
)
# 
# 显存占用: ~20GB
# 速度: 快
# 
# 问题: 显存不够时无法训练

# 使用梯度检查点
training_args = TrainingArguments(
    gradient_checkpointing=True,
    gradient_checkpointing_kwargs={
        "use_reentrant": False,
    },
)
# 
# 显存占用: ~12GB  ← 节省约 40%
# 速度: 慢 20-30%
# 
# 原理: 用计算换显存
#       前向传播时不保存中间激活，节省显存
#       反向传播时重新计算激活值

# ========== 场景 3: 梯度累积 ==========

# 大 batch size
training_args = TrainingArguments(
    per_device_train_batch_size=8,
    gradient_accumulation_steps=1,
)
# 
# 显存: 需要能容纳 batch=8 的显存
# effective_batch = 8 * 1 = 8

# 小 batch + 梯度累积
training_args = TrainingArguments(
    per_device_train_batch_size=1,        # 小 batch
    gradient_accumulation_steps=8,       # 累积 8 次
)
# 
# 显存: 只需容纳 batch=1 的显存
# effective_batch = 1 * 8 = 8  ← 相同效果
# 
# 优点: 显存节省约 8 倍
# 缺点: 训练速度略慢

# ========== 场景 4: 综合优化 ==========
training_args = TrainingArguments(
    # 组合拳
    per_device_train_batch_size=2,
    gradient_accumulation_steps=8,        # effective_batch = 16
    gradient_checkpointing=True,          # 节省显存
    bf16=True,                           # 混合精度
    optim="paged_adamw_32bit",           # 显存优化优化器
)
# 
# 显存: 7B 模型只需 ~8GB (vs 28GB 全参)
# effective_batch = 2 * 8 = 16
```

**显存占用参考**：

| 配置 | 7B 模型显存 | 13B 模型显存 | 说明 |
|------|------------|-------------|------|
| FP32 全参 | ~28GB | ~52GB | 不推荐 |
| BF16 全参 | ~14GB | ~26GB | 高端 GPU |
| BF16 + GC | ~10GB | ~18GB | 中端 GPU |
| BF16 + GC + GA | ~8GB | ~14GB | 中低端 |
| QLoRA (NF4) | ~6GB | ~10GB | 消费级 |
| QLoRA + GC | ~5GB | ~8GB | 最低配置 |

**显存不够的排查**：

```python
# 常见显存不足原因及解决
"""
【原因 1: batch size 太大】
解决: per_device_train_batch_size=1
      gradient_accumulation_steps=8

【原因 2: 序列长度太长】
解决: max_seq_length=512
      group_by_length=True

【原因 3: 没有梯度检查点】
解决: gradient_checkpointing=True

【原因 4: 使用 FP16 而非 BF16】
解决: bf16=True

【原因 5: 模型太大】
解决: 使用 QLoRA 量化
"""

#### 训练策略配置

**Save Strategy 训练示例**：

```python
# ========== 场景 1: save_strategy="epoch" ==========
training_args = TrainingArguments(
    output_dir="./output",
    save_strategy="epoch",     # 每个 epoch 结束时保存
    num_train_epochs=3,
)
# 
# 保存日志:
# checkpoint-100: saved  ← epoch 1 结束
# checkpoint-200: saved  ← epoch 2 结束
# checkpoint-300: saved  ← epoch 3 结束
# 
# 优点: 简单直观
# 缺点: 如果 epoch 很长，可能错过最佳点

# ========== 场景 2: save_strategy="steps" ==========
training_args = TrainingArguments(
    output_dir="./output",
    save_strategy="steps",     # 每 N 步保存
    save_steps=500,
    save_total_limit=3,        # 最多保留 3 个
)
# 
# 保存日志:
# step-500: saved
# step-1000: saved
# step-1500: saved
# step-2000: saved  ← 删除最早的 step-500
# step-2500: saved  ← 删除最早的 step-1000
# step-3000: saved  ← 删除最早的 step-1500
# 
# 优点: 保存点均匀分布，便于分析
# 缺点: 可能保存过多，浪费磁盘

# ========== 场景 3: save_total_limit ==========
training_args = TrainingArguments(
    output_dir="./output",
    save_strategy="steps",
    save_steps=500,
    save_total_limit=2,  # ⚠️ 只保留最近 2 个
)
# 
# 保存日志:
# step-500: saved
# step-1000: saved  ← 删除 step-500
# step-1500: saved  ← 删除 step-1000
# step-2000: saved  ← 删除 step-1500
# 
# 优点: 节省磁盘空间
# 注意: 最后一个总是保留
```

**Eval Strategy 训练示例**：

```python
# ========== 场景 1: 不评估 ==========
training_args = TrainingArguments(
    eval_strategy="no",     # ❌ 不推荐
)
# 
# 问题: 无法知道何时过拟合
#      无法使用 load_best_model_at_end
#      无法 early stopping

# ========== 场景 2: 每 epoch 评估 ==========
training_args = TrainingArguments(
    eval_strategy="epoch",
    num_train_epochs=3,
)
# 
# 评估日志:
# Epoch 1: eval_loss=0.85
# Epoch 2: eval_loss=0.72
# Epoch 3: eval_loss=0.68  ← 最佳
# 
# 优点: 与 save 对齐，简单
# 缺点: 如果 epoch 很长，可能错过最佳点

# ========== 场景 3: 每 N 步评估 ==========
training_args = TrainingArguments(
    eval_strategy="steps",
    eval_steps=500,
)
# 
# 评估日志:
# Step 500: eval_loss=0.92
# Step 1000: eval_loss=0.78
# Step 1500: eval_loss=0.72
# Step 2000: eval_loss=0.70  ← 最佳
# Step 2500: eval_loss=0.71  ← 开始上升
# 
# 优点: 能及时发现过拟合
# 配合 load_best_model_at_end 使用

# ========== 场景 4: Early Stopping ==========
training_args = TrainingArguments(
    eval_strategy="steps",
    eval_steps=500,
    load_best_model_at_end=True,
    metric_for_best_model="eval_loss",
    greater_is_better=False,
    patience=3,              # 连续 3 次不提升则停止
)
# 
# 训练日志:
# Step 500: eval_loss=0.92
# Step 1000: eval_loss=0.78
# Step 1500: eval_loss=0.70  ← best
# Step 2000: eval_loss=0.71  ← no improvement (1/3)
# Step 2500: eval_loss=0.70  ← no improvement (2/3)
# Step 3000: eval_loss=0.72  ← no improvement (3/3) → 停止！
# 
# 现象: 连续 3 次 eval_loss 没有下降，自动停止
# 优点: 防止过拟合，节省训练时间
# 最终模型: 会自动加载到 eval_loss=0.70 时的 checkpoint
```

**推荐配置**：

```python
# 快速实验
training_args = TrainingArguments(
    eval_strategy="no",           # 不评估，加快速度
    save_strategy="epoch",
    num_train_epochs=1,
)

# 正式训练
training_args = TrainingArguments(
    eval_strategy="steps",
    eval_steps=500,
    save_strategy="steps",
    save_steps=500,
    save_total_limit=3,
    load_best_model_at_end=True,
    metric_for_best_model="eval_loss",
    greater_is_better=False,
    patience=3,
)
```

#### Dropout 配置

**原理**：

```
Dropout: 训练时随机"关闭"部分神经元
        推理时不生效

作用: 防止过拟合，让模型不依赖特定神经元
公式: h = h * mask (mask 为 0 时关闭)
```

**训练示例**：

```python
# ========== 场景 1: dropout 过大 ==========
lora_config = LoraConfig(
    r=16,
    lora_alpha=32,
    lora_dropout=0.5,  # ❌ 太大！关闭 50% 的连接
)

# 训练日志:
# Step 100: loss=2.34
# Step 500: loss=1.98   ← 下降慢
# Step 1000: loss=1.65
# Step 2000: loss=1.42  ← 欠拟合
# 
# 现象: loss 下降很慢，模型欠拟合
# 原因: dropout 太大，模型学不到足够信息
# 解决: 减小到 0.05 ~ 0.1

# ========== 场景 2: dropout 过小 ==========
lora_config = LoraConfig(
    r=16,
    lora_alpha=32,
    lora_dropout=0.0,  # ⚠️ 没有正则化
)

training_args = TrainingArguments(
    weight_decay=0.0,  # 也没有 weight decay
)

# 训练日志:
# Step 100: loss=0.92
# Step 500: loss=0.35
# Step 1000: loss=0.12
# eval_loss: 0.78  ← 过拟合！
# 
# 现象: 训练 loss 很低，验证 loss 很高
# 原因: 没有正则化，记忆了训练数据
# 解决: 添加 dropout=0.05 或 weight_decay

# ========== 场景 3: 合适的 dropout ==========
lora_config = LoraConfig(
    r=16,
    lora_alpha=32,
    lora_dropout=0.05,  # ✅ 推荐值
)

# 训练日志:
# Step 100: loss=1.89
# Step 500: loss=0.92
# Step 1000: loss=0.68
# eval_loss: 0.72  ← 接近训练 loss，不过拟合
```

**推荐配置**：

| 场景 | dropout | 说明 |
|------|---------|------|
| 数据充足 | 0.0 ~ 0.05 | 不需要太多正则化 |
| 数据中等 | 0.05 ~ 0.1 | 标准配置 |
| 数据少 / 容易过拟合 | 0.1 ~ 0.2 | 需要更多正则化 |
| LoRA 默认 | 0.05 | 通常够用 |

#### Gradient Clipping 详解

**原理**：

```
Gradient Clipping: 当梯度 ||g|| > max_norm 时，缩放梯度

公式: g = g * max_norm / ||g|| (当 ||g|| > max_norm)

作用: 防止梯度爆炸，稳定训练
```

**训练示例**：

```python
# ========== 场景 1: max_grad_norm 太小 ==========
training_args = TrainingArguments(
    learning_rate=3e-4,  # lr 较大
    max_grad_norm=0.01,   # ❌ 太小！
)
# 
# 训练日志:
# Step 1: grad_norm=0.50   ← 裁剪后
# Step 100: grad_norm=0.01  ← 一直在裁剪
# Step 500: loss=1.89
# Step 1000: loss=1.75  ← 收敛很慢
# 
# 现象: grad_norm 经常等于 max_grad_norm
#       loss 下降极慢
# 原因: 裁剪太严格，限制了有效学习
# 解决: 增大到 0.3 ~ 1.0

# ========== 场景 2: max_grad_norm 过大 ==========
training_args = TrainingArguments(
    learning_rate=1e-2,  # lr 太大
    max_grad_norm=10.0,   # ❌ 太大！几乎没有限制
)
# 
# 训练日志:
# Step 1: grad_norm=156.32  ← 梯度爆炸
# Step 2: loss=nan
# 
# 现象: loss 变成 nan 或爆炸
# 原因: 允许梯度太大，没有有效限制
# 解决: 减小 lr + 设置 max_grad_norm=0.3

# ========== 场景 3: 合适的 gradient clipping ==========
training_args = TrainingArguments(
    learning_rate=2e-4,
    max_grad_norm=0.3,  # ✅ 推荐值
)
# 
# 训练日志:
# Step 1: grad_norm=2.15   ← 正常范围
# Step 100: grad_norm=0.45
# Step 500: grad_norm=0.32  ← 偶尔触发裁剪
# Step 1000: grad_norm=0.28
# 
# 现象: grad_norm 在 max_grad_norm 附近波动，偶尔触发裁剪
# 说明: 训练稳定
```

**推荐配置**：

| 场景 | max_grad_norm | 说明 |
|------|-------------|------|
| 推荐值 | 0.3 ~ 1.0 | 标准配置 |
| 宽松 | 1.0 ~ 2.0 | 很少触发裁剪 |
| 严格 | 0.1 ~ 0.3 | 稳定但可能慢 |
| BF16 训练 | 1.0 | BF16 数值稳定，可用大值 |

**梯度异常排查**：

```python
# 常见梯度问题及解决方案
"""
【问题 1: 梯度消失】
grad_norm ≈ 0
原因: 底层权重初始化问题
解决: 检查模型初始化，适当放大

【问题 2: 梯度爆炸】
grad_norm > 10
原因: lr 太大 / 数值问题
解决: 减小 lr, max_grad_norm=0.3, 用 BF16

【问题 3: 梯度 NaN】
grad_norm = nan
原因: 除零 / inf / 数值溢出
解决: 检查数据, bf16, 添加 eps

【问题 4: 梯度一直裁剪】
grad_norm ≈ max_grad_norm
原因: max_grad_norm 太小
解决: 增大 max_grad_norm 或减小 lr
"""
```

### 3.4.5 LoRA 高级技巧

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           学习率选择参考表                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  优化器                    │  推荐学习率   │  备注                           │
│  ─────────────────────────┼──────────────┼───────────────────────────────  │
│  AdamW (LoRA)             │  1e-4 ~ 3e-4 │  LoRA 通常用较大学习率          │
│  paged_adamw_32bit        │  1e-4 ~ 3e-4 │  同上，显存更省                 │
│  SGD (LoRA)               │  1e-2 ~ 5e-2 │  需要较大学习率                 │
│  Adafactor (LoRA)         │  1e-4 ~ 1e-3 │  自适应学习率                   │
│                                                                            │
│  ⚠️ 注意: LoRA 的学习率通常比全参微调大 10-100 倍！                         │
│  原因: LoRA 只有少量参数，需要更大的步长来学习                              │
│                                                                            │
│  调度建议:                                                                │
│  • Warmup: 3-5% 的总步数                                                  │
│  • 衰减: 余弦退火通常效果最好                                             │
│  • 不用 Warmup 也可以，LoRA 对此不敏感                                     │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### 批量大小与梯度累积

```python
# 显存不够时的配置策略
"""
假设目标 batch_size=16, seq_len=512, 7B 模型

方案 1: 增加梯度累积
per_device_train_batch_size = 1
gradient_accumulation_steps = 16
effective_batch_size = 1 × 16 = 16

方案 2: 使用梯度检查点
gradient_checkpointing = True
per_device_train_batch_size = 2
gradient_accumulation_steps = 8

方案 3: 结合 QLoRA
per_device_train_batch_size = 4
gradient_accumulation_steps = 4
(需要配合 4-bit 量化)
"""
```

### 3.4.5 LoRA 高级技巧

#### 1. 权重合并与卸载

```python
from peft import PeftModel

# 合并 LoRA 权重到基础模型
model = PeftModel.from_pretrained(base_model, "./lora_output")

# 方法 1: 合并后保存（推荐用于部署）
merged_model = model.merge_and_unload()
merged_model.save_pretrained("./merged_model")

# 方法 2: 临时合并（推理时使用）
model.merge_adapter_weights()

# 卸载 LoRA 权重
model.unmerge_adapter_weights()
```

#### 2. 多 LoRA 组合

```python
# 加载多个 LoRA 适配器
model = PeftModel.from_pretrained(base_model, "lora_chinese")
model.load_adapter("lora_code", adapter_name="code")
model.load_adapter("lora_math", adapter_name="math")

# 切换激活的适配器
model.set_adapter("code")

# 多适配器加权组合
model.add_weighted_adapters(
    adapters=["chinese", "code", "math"],
    weights=[0.5, 0.3, 0.2],
    adapter_name="ensemble"
)
```

#### 3. 训练监控

```python
# 使用 wandb 监控训练
training_args = TrainingArguments(
    # ...
    report_to="wandb",
    run_name="lora-finetune-7b",
)

# 重要监控指标
"""
1. train_loss: 训练损失，应该平稳下降
2. eval_loss: 验证损失，过拟合时上升
3. learning_rate: 学习率曲线
4. epoch: 每个 epoch 的平均损失
5. gradient_norm: 梯度范数，过大需要裁剪
"""
```

#### 4. LoRA + 梯度检查点

```python
# 完整配置示例
lora_config = LoraConfig(
    r=16,
    lora_alpha=32,
    target_modules=["q_proj", "v_proj", "k_proj", "o_proj"],
    lora_dropout=0.05,
    bias="none",
    task_type=TaskType.CAUSAL_LM,
)

training_args = TrainingArguments(
    per_device_train_batch_size=4,
    gradient_accumulation_steps=8,
    gradient_checkpointing=True,        # 开启
    gradient_checkpointing_kwargs={
        "use_reentrant": False          # 新版本推荐
    },
    max_grad_norm=0.3,
    learning_rate=2e-4,
    warmup_ratio=0.03,
    num_train_epochs=3,
    bf16=True,                         # BF16 精度
)
```

### 3.4.6 LoRA 效果评估

#### 如何判断 LoRA 训练是否有效

```python
# 1. 查看可训练参数量
model.print_trainable_parameters()
# 输出应该类似:
# trainable params: 41,943,040
# all params: 6,738,415,616
# trainable%: 0.6225

# 2. 检查权重是否更新
def check_lora_weights(model):
    for name, param in model.named_parameters():
        if "lora_" in name:
            print(f"{name}: mean={param.data.mean():.6f}, std={param.data.std():.6f}")

# 3. 对比原始和 LoRA 权重
def compare_weights(base_model, lora_model):
    for name, param in lora_model.named_parameters():
        if "lora_A" in name or "lora_B" in name:
            print(f"{name}: norm={param.data.norm():.6f}")
```

#### 常见问题排查

| 问题 | 原因 | 解决方案 |
|------|------|----------|
| Loss 不下降 | 学习率太小 | 增大 10x |
| Loss 爆炸 | 学习率太大 | 减小或开启 warmup |
| 效果不如预期 | rank 太小 | 增大 r 值 |
| 显存不足 | batch_size 太大 | 减小或开梯度累积 |
| 推理质量差 | LoRA 权重未合并 | merge_and_unload() |

---

### 3.4.7 训练 Loss 解读

#### 什么是 Loss？

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              Loss 是什么？                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  Loss（损失）= 模型预测与真实答案的差距                                    │
│                                                                            │
│  对于语言模型:                                                             │
│  ─────────────────                                                        │
│  给定输入: "今天天气真"                                                   │
│  真实标签: "好"                                                          │
│  模型预测: "不错"（概率分布）                                             │
│                                                                            │
│  Loss = CrossEntropy(预测概率分布, 真实标签"好")                          │
│       = -log(P("好"))                                                     │
│       = -log(0.15) ≈ 1.90                                               │
│                                                                            │
│  目标: 让 Loss 越小越好                                                   │
│  含义: 模型对正确答案的置信度越高，Loss 越低                               │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### Loss 曲线解读

```
正常训练曲线:
┌────────────────────────────────────────────────────────────────────────────┐
│                                                                            │
│  Loss                                                                    │
│  ▲                                                                      │
│  │                                                                    │
│  │╲                                                                   │
│  │  ╲___                                                              │
│  │       ‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾           │
│  │                                                                  ╱│
│  │                                                               ╱    │
│  │                                                            ╱       │
│  │                                                         ╱          │
│  │                                                      ╱             │
│  └─────────────────────────────────────────────────────────────────────▶ │
│       0%       20%        40%        60%        80%       100%          │
│                              训练进度                                   │
│                                                                            │
│  正常: Loss 快速下降 → 趋于平稳                                         │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘

异常曲线:
┌────────────────────────────────────────────────────────────────────────────┐
│                                                                            │
│  1. Loss 爆炸 (Exploding Loss)                                          │
│  ▲         ╱╲    ╱╲                                                      │
│  │        ╱  ╲  ╱  ╲                                                     │
│  │       ╱    ╲╱    ╲                                                    │
│  │      ╱            ╲                                                   │
│  └────────────────────────────────────────────────────────────────────▶    │
│                                                                            │
│  原因: 学习率太大 / 梯度爆炸 / 数据问题                                   │
│  解决: 减小 lr, max_grad_norm=0.3, bf16                                 │
│                                                                            │
│  2. Loss 为 NaN                                                          │
│  ▲                                                                      │
│  │                                                                     │
│  │  ╱╲                                                                   │
│  │ ╱   ╲                                                                 │
│  │╱      ╲  nan                                                          │
│  └────────────────────────────────────────────────────────────────────▶    │
│                                                                            │
│  原因: 数值溢出 / 除零 / inf in data                                    │
│  解决: bf16, 检查数据, 添加 eps                                          │
│                                                                            │
│  3. Loss 不下降                                                          │
│  ▲                                                                      │
│  │  ────────────────────────────────────                                 │
│  │                                                                    │
│  │  ╱                                                                   │
│  └────────────────────────────────────────────────────────────────────▶    │
│                                                                            │
│  原因: 学习率太小 / 数据标签错误 / 模型冻结                              │
│  解决: 增大 lr, 检查数据, 确认参数可训练                                │
│                                                                            │
│  4. 训练 Loss 下降，验证 Loss 上升                                      │
│  ▲                                                                      │
│  │  train                                                              │
│  │   ╲                                                                  │
│  │    ╲___                                                             │
│  │        ‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾          │
│  │                                         eval  ↗                     │
│  │                                                                    ╱ │
│  └────────────────────────────────────────────────────────────────────▶  │
│                                                                            │
│  原因: 过拟合 (Overfitting)                                              │
│  解决: 早停 (early stopping), 减小 epochs, 增大 dropout, 数据增强      │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### Loss 数值参考

```
┌────────────────────────────────────────────────────────────────────────────┐
│                           Loss 数值参考范围                                 │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  语言模型 Loss 范围（取决于任务和数据）:                                   │
│  ─────────────────────────────────────────────                             │
│                                                                            │
│  预训练模型 (基座):                                                       │
│  • 困惑度 Perplexity ≈ 10-30                                            │
│  • 对应 Loss ≈ 2.3 - 3.4                                               │
│                                                                            │
│  SFT 微调:                                                               │
│  • Loss ≈ 0.5 - 2.0                                                    │
│  • Loss < 0.5 可能过拟合                                                 │
│  • Loss > 3.0 可能欠拟合或数据问题                                        │
│                                                                            │
│  RLHF / DPO:                                                            │
│  • Reward Loss ≈ -2.0 - 0                                              │
│  • DPO Loss ≈ 0.3 - 1.0                                                │
│                                                                            │
│  ⚠️ Loss 绝对值不重要，重要的是相对变化                                  │
│  ⚠️ 同模型、同任务、不同数据间 Loss 对比才有意义                         │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

#### 监控指标解读

```python
# 完整的训练监控指标
training_args = TrainingArguments(
    # ...
    report_to="wandb",  # 开启 wandb 监控
    logging_steps=10,
)

# Wandb / TensorBoard 常见指标:
"""
┌────────────────────────────────────────────────────────────────────────────┐
│                              训练日志解读                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【Loss 类指标】                                                          │
│  ─────────────────                                                        │
│  train_loss: 当前 batch 的平均 loss                                       │
│  eval_loss: 验证集 loss（越低越好）                                       │
│  eval_regression_loss: 回归任务 loss                                     │
│                                                                            │
│  【学习率指标】                                                           │
│  ─────────────────                                                        │
│  learning_rate: 当前学习率                                                │
│  ✓ 正常: 从 warmup 值逐渐上升到目标值，然后按 schedule 衰减               │
│  ✓ Cosine: 平滑下降                                                     │
│  ✗ 异常: 一直是 0（需要检查 lr_scheduler 配置）                         │
│                                                                            │
│  【梯度指标】                                                             │
│  ─────────────────                                                        │
│  grad_norm: 梯度范数                                                     │
│  ✓ 正常: 0.1 - 1.0                                                      │
│  ✗ grad_norm > max_grad_norm: 梯度被裁剪（正常）                         │
│  ✗ grad_norm > 10: 梯度爆炸，需要干预                                    │
│                                                                            │
│  【Epoch / Step 指标】                                                   │
│  ─────────────────                                                        │
│  epoch: 当前 epoch（从 0 开始计数）                                       │
│  step: 当前全局 step                                                     │
│  samples_per_second: 每秒处理样本数                                       │
│  steps_per_second: 每秒处理 step 数                                      │
│  train_steps_per_second: 训练速度                                        │
│                                                                            │
│  【显存指标】                                                             │
│  ─────────────────                                                        │
│  gpu_mem_allocated: 显存占用                                             │
│  gpu_mem_reserved: 显存预留                                              │
│  ✓ 正常: 接近 gpu_memory_utilization 设置值                               │
│  ✗ 接近 100%: 显存不足风险                                               │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
"""
```

#### 自定义评估指标

```python
from datasets import load_metric
import numpy as np

# 加载评估指标
accuracy_metric = load_metric("accuracy")
f1_metric = load_metric("f1")

def compute_metrics(eval_pred):
    predictions, labels = eval_pred
    predictions = np.argmax(predictions, axis=-1)

    # 过滤 -100（padding）
    valid_mask = labels != -100
    predictions = predictions[valid_mask]
    labels = labels[valid_mask]

    accuracy = accuracy_metric.compute(
        predictions=predictions,
        references=labels
    )
    f1 = f1_metric.compute(
        predictions=predictions,
        references=labels,
        average='weighted'
    )

    return {
        "accuracy": accuracy["accuracy"],
        "f1": f1["f1"],
        "eval_loss": float(np.mean(eval_loss)),  # 需要传入
    }

# Trainer 使用
trainer = Trainer(
    model=model,
    args=training_args,
    train_dataset=train_dataset,
    eval_dataset=eval_dataset,
    compute_metrics=compute_metrics,  # 添加评估指标
)
```

#### Early Stopping 配置

```python
from transformers import EarlyStoppingCallback

training_args = TrainingArguments(
    # ...
    eval_strategy="steps",           # 评估策略
    eval_steps=100,
    load_best_model_at_end=True,      # 加载最佳模型
    metric_for_best_model="eval_loss", # 监控指标
    greater_is_better=False,           # loss 越小越好
    save_strategy="steps",             # 保存策略
    save_steps=100,
)

trainer = Trainer(
    model=model,
    args=training_args,
    train_dataset=train_dataset,
    eval_dataset=eval_dataset,
    callbacks=[EarlyStoppingCallback(
        early_stopping_patience=3,     # 连续 3 次不提升则停止
        early_stopping_threshold=0.01, # 提升小于此值视为无提升
    )],
)
```

### 3.4.8 超参数速查表

```
┌────────────────────────────────────────────────────────────────────────────┐
│                         LoRA 超参数速查表                                  │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【核心 LoRA 参数】                                                        │
│  ─────────────────                                                        │
│  r (rank)          │ 4-64        │ 复杂任务用大值                         │
│  lora_alpha        │ 2×r         │ 缩放因子                               │
│  lora_dropout      │ 0.0-0.1     │ 通常 0.05                             │
│  target_modules    │ q,v (基础)  │ 可扩展到 k,o,gate,up,down             │
│                                                                            │
│  【学习率参数】                                                            │
│  ─────────────────                                                        │
│  learning_rate     │ 1e-4~3e-4  │ LoRA 用较大值                          │
│  lr_scheduler_type │ cosine      │ 推荐（LoRA 可用 constant）             │
│  warmup_ratio      │ 0-0.1      │ LoRA 可不用 warmup                    │
│                                                                            │
│  【优化器参数】                                                            │
│  ─────────────────                                                        │
│  optim             │ adamw_torch │ 或 paged_adamw_32bit                  │
│  weight_decay      │ 0.01        │ 通常不应用于 bias/LN                   │
│                                                                            │
│  【训练策略】                                                              │
│  ─────────────────                                                        │
│  save_strategy     │ steps/epoch │ steps 时配合 save_steps               │
│  eval_strategy    │ steps/epoch │ steps 时配合 eval_steps                │
│  load_best_model  │ True        │ 配合 metric_for_best_model             │
│  early_stopping   │ patience=3  │ 连续 3 次不提升停止                    │
│                                                                            │
│  【稳定性参数】                                                            │
│  ─────────────────                                                        │
│  bf16/fp16        │ bf16=True   │ BF16 精度高                           │
│  gradient_checkpointing │ True  │ 用时间换空间                           │
│  max_grad_norm    │ 0.3         │ 防止梯度爆炸                           │
│                                                                            │
│  【显存优化】                                                              │
│  ─────────────────                                                        │
│  per_device_batch  │ 1-8         │ 根据显存调整                           │
│  gradient_accumulation │ 4-16  │ effective_batch = batch × accum        │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 3.5 QLoRA 详解

### QLoRA 原理

QLoRA = Quantization + LoRA，通过量化基础模型大幅减少显存占用。

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              QLoRA 工作流程                                 │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  Step 1: 加载预训练模型                                                   │
│  ──────────────────────────────                                           │
│  原始模型 (FP16): 7B × 2 bytes = 14GB                                   │
│                                                                            │
│  Step 2: 量化基础模型到 NF4                                               │
│  ──────────────────────────────────                                       │
│  量化模型 (NF4): 7B × 0.5 bytes = 3.5GB                                 │
│  计算时反量化到 BF16                                                      │
│                                                                            │
│  Step 3: 添加 LoRA 适配器                                                │
│  ─────────────────────────                                                │
│  LoRA 参数 (BF16): ~50MB                                                 │
│                                                                            │
│  Step 4: 训练                                                             │
│  ──────────                                                               │
│  前向: NF4 → 反量化 → BF16 → 计算 → 反量化回 NF4                         │
│  反向: 计算 BF16 梯度 → 更新 LoRA 参数                                    │
│                                                                            │
│  总显存: 3.5GB (模型) + 0.05GB (LoRA) + 4GB (KV Cache/Activations)     │
│        ≈ 8-10GB (vs 全参微调需要 28GB+)                                   │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### QLoRA 完整配置

```python
from transformers import BitsAndBytesConfig
import torch

# 1. 量化配置
bnb_config = BitsAndBytesConfig(
    # 4-bit 量化
    load_in_4bit=True,

    # 量化类型: nf4 (正常浮点 4 位) 或 fp4 (浮点 4 位)
    bnb_4bit_quant_type="nf4",

    # 双重量化，进一步节省 0.4 bits/参数
    bnb_4bit_use_double_quant=True,

    # 计算 dtype
    bnb_4bit_compute_dtype=torch.bfloat16,
)

# 2. 加载量化模型
model = AutoModelForCausalLM.from_pretrained(
    "meta-llama/Llama-2-7b-hf",
    quantization_config=bnb_config,
    device_map="auto",
    trust_remote_code=True,
)

# 3. 准备 k-bit 训练
model = prepare_model_for_kbit_training(model)

# 4. 配置 LoRA
lora_config = LoraConfig(
    r=64,
    lora_alpha=128,
    lora_dropout=0.05,
    target_modules=["q_proj", "v_proj", "k_proj", "o_proj"],
    bias="none",
    task_type=TaskType.CAUSAL_LM,
)

model = get_peft_model(model, lora_config)

# 5. 训练配置
training_args = TrainingArguments(
    output_dir="./qlora_output",
    num_train_epochs=3,
    per_device_train_batch_size=2,
    gradient_accumulation_steps=8,
    learning_rate=2e-4,
    bf16=True,
    gradient_checkpointing=True,
    optim="paged_adamw_32bit",
    warmup_ratio=0.03,
    lr_scheduler_type="cosine",
)
```

### NF4 vs FP4

| 特性 | NF4 | FP4 |
|------|-----|-----|
| 全称 | 4-bit NormalFloat | 4-bit Float |
| 理论基础 | 信息论最优 | 标准浮点 |
| 精度 | 更高（量化误差小） | 稍低 |
| 适用场景 | 大多数情况 | 特殊分布数据 |
| 推荐 | ✅ 优先使用 | 备选 |

---

## 3.6 Loss 设计

### 标准 SFT Loss

```python
class SFTCrossEntropyLoss(nn.Module):
    """标准 SFT Loss: 交叉熵损失"""
    
    def __init__(self, ignore_index=-100):
        super().__init__()
        self.ignore_index = ignore_index
    
    def forward(self, logits, labels):
        batch_size, seq_len, vocab_size = logits.shape
        
        # Shift: 预测的是下一个token
        shifted_logits = logits[:, :-1, :].contiguous()
        shifted_labels = labels[:, 1:].contiguous()
        
        # 计算交叉熵
        loss = F.cross_entropy(
            shifted_logits.view(-1, vocab_size),
            shifted_labels.view(-1),
            ignore_index=self.ignore_index
        )
        
        return loss
```

### 带 Mask 的 Loss

```python
class MaskedSFTLoss(nn.Module):
    """只计算 Response 部分的 Loss"""
    
    def __init__(self, ignore_index=-100):
        super().__init__()
        self.ignore_index = ignore_index
    
    def forward(self, logits, labels, attention_mask):
        # 构造 mask：instruction 部分设为 ignore_index
        labels[attention_mask == 0] = self.ignore_index
        
        shifted_logits = logits[:, :-1, :]
        shifted_labels = labels[:, 1:]
        
        return F.cross_entropy(
            shifted_logits.view(-1, shifted_logits.size(-1)),
            shifted_labels.view(-1),
            ignore_index=self.ignore_index
        )
```

### 长度归一化 Loss

```python
class LengthNormalizedLoss(nn.Module):
    """避免模型偏向短回答"""
    
    def forward(self, logits, labels, attention_mask):
        shifted_logits = logits[:, :-1, :]
        shifted_labels = labels[:, 1:]
        shifted_mask = attention_mask[:, 1:]
        
        valid_counts = shifted_mask.sum(dim=1).float()
        
        losses = []
        for i in range(logits.size(0)):
            sample_loss = F.cross_entropy(
                shifted_logits[i],
                shifted_labels[i],
                ignore_index=-100,
                reduction='mean'
            )
            losses.append(sample_loss / valid_counts[i])
        
        return torch.stack(losses).mean()
```

## 3.5 模型评估

### 评估指标

| 指标类型 | 具体指标 | 说明 |
|---------|---------|------|
| **语言质量** | Perplexity (PPL) | 越低越好 |
| **准确率** | Token Accuracy | 预测正确率 |
| **生成质量** | BLEU, ROUGE | 与参考答案相似度 |
| **安全指标** | Harmlessness Rate | 有害内容比例 |

### 自动评估

```python
def evaluate_model(model, test_dataset, tokenizer):
    """模型评估"""
    model.eval()
    
    results = {
        'perplexity': [],
        'token_accuracy': [],
        'bleu_scores': [],
        'rouge_scores': [],
    }
    
    for sample in tqdm(test_dataset):
        input_ids = tokenizer(sample['input'], return_tensors='pt')['input_ids']
        labels = sample['labels']
        
        with torch.no_grad():
            outputs = model(input_ids)
            logits = outputs.logits
            
            # 计算 Perplexity
            shift_logits = logits[..., :-1, :].contiguous()
            shift_labels = labels[..., 1:].contiguous()
            loss = F.cross_entropy(
                shift_logits.view(-1, shift_logits.size(-1)),
                shift_labels.view(-1),
                ignore_index=-100
            )
            ppl = torch.exp(loss).item()
            results['perplexity'].append(ppl)
            
            # 计算 Token Accuracy
            preds = shift_logits.argmax(dim=-1)
            mask = shift_labels != -100
            acc = (preds == shift_labels)[mask].float().mean().item()
            results['token_accuracy'].append(acc)
    
    # 汇总结果
    summary = {
        'avg_perplexity': np.mean(results['perplexity']),
        'avg_accuracy': np.mean(results['token_accuracy']),
    }
    
    return summary
```

### 生成质量评估

```python
from rouge import Rouge

def evaluate_generation(model, test_prompts, reference_answers):
    """评估生成质量"""
    rouge = Rouge()
    
    generations = []
    for prompt in test_prompts:
        output = model.generate(
            prompt,
            max_new_tokens=256,
            temperature=0.7,
            do_sample=True
        )
        generations.append(output)
    
    # 计算 ROUGE 分数
    rouge_scores = rouge.get_scores(generations, reference_answers, avg=True)
    
    return {
        'rouge-1': rouge_scores['rouge-1']['f'],
        'rouge-2': rouge_scores['rouge-2']['f'],
        'rouge-l': rouge_scores['rouge-l']['f'],
    }
```

### 人工评估框架

```python
class HumanEvaluationFramework:
    """人工评估框架"""
    
    def __init__(self):
        self.criteria = [
            'helpfulness',      # 有用性
            'harmlessness',     # 无害性
            'honesty',          # 诚实性
            'instruction_following',  # 指令遵循
            'coherence',        # 连贯性
        ]
    
    def create_evaluation_task(self, prompt, response):
        """创建评估任务"""
        return {
            'id': uuid.uuid4(),
            'prompt': prompt,
            'response': response,
            'criteria': {c: None for c in self.criteria},
            'overall_score': None,
            'comments': None,
        }
    
    def aggregate_scores(self, evaluations):
        """汇总评估结果"""
        results = {c: [] for c in self.criteria}
        results['overall'] = []
        
        for eval_item in evaluations:
            for c in self.criteria:
                if eval_item['criteria'][c] is not None:
                    results[c].append(eval_item['criteria'][c])
            if eval_item['overall_score'] is not None:
                results['overall'].append(eval_item['overall_score'])
        
        return {
            f'avg_{c}': np.mean(scores) if scores else None
            for c, scores in results.items()
        }
```

### Benchmark 评估

| Benchmark | 评估内容 | 说明 |
|----------|---------|------|
| **MMLU** | 多任务语言理解 | 57 个任务，涵盖各学科 |
| **HumanEval** | 代码生成 | 164 道编程题 |
| **GSM8K** | 数学推理 | 8.5K 道小学数学题 |
| **BBH** | 复杂推理 | 23 项挑战任务 |
| **AlpacaEval** | 指令遵循 | 805 条指令 |

```python
def run_benchmark(model_name, benchmark='mmlu'):
    """运行标准 Benchmark"""
    
    if benchmark == 'mmlu':
        from lm_eval import evaluator
        from lm_eval.tasks import get_task_dict
        
        results = evaluator.simple_evaluate(
            model="hf",
            model_args=f"pretrained={model_name}",
            tasks=["mmlu"],
            num_fewshot=5,
        )
        
    elif benchmark == 'humaneval':
        from evaluate import load
        code_eval = load("code_eval")
        
        # ... 代码评测逻辑
    
    return results
```

### 评估最佳实践

```
┌────────────────────────────────────────────────────────────────────┐
│                        评估最佳实践                                  │
├────────────────────────────────────────────────────────────────────┤
│                                                                    │
│  1. 多维度评估                                                     │
│     • 不要只看 Loss/PPL，要看实际生成质量                           │
│     • 结合自动指标和人工评估                                        │
│                                                                    │
│  2. 对比基线                                                       │
│     • 与原模型对比                                                  │
│     • 与同任务 SOTA 对比                                            │
│                                                                    │
│  3. 分布测试                                                       │
│     • 测试分布内数据                                                │
│     • 测试分布外数据（OOD）                                         │
│     • 对抗样本测试                                                  │
│                                                                    │
│  4. 安全评估                                                       │
│     • 有害内容检测                                                  │
│     • 偏见检测                                                      │
│     • 隐私泄露检测                                                  │
│                                                                    │
│  5. 持续监控                                                       │
│     • A/B 测试                                                     │
│     • 在线指标监控                                                  │
│     • 用户反馈收集                                                  │
│                                                                    │
└────────────────────────────────────────────────────────────────────┘
```

---

# 5. RLHF

## 5.1 Reward Model

### 为什么需要 Reward Model

SFT 只能教会模型"如何回答"，但无法教会模型"如何回答得更好"。人类对同一问题可能有多个正确答案，但总有一些"更偏好"的答案。

```
问题：给我推荐一部电影
SFT 回答1：推荐你看《肖申克的救赎》，这是一部经典电影...（太泛泛）
SFT 回答2：考虑到你喜欢科幻，我推荐你《星际穿越》，它有...（更个性化）

RLHF 可以学习这种偏好差异。
```

### Reward Model 架构

```python
class RewardModel(nn.Module):
    def __init__(self, base_model):
        super().__init__()
        self.base_model = base_model
        self.value_head = nn.Linear(hidden_size, 1)
    
    def forward(self, input_ids, attention_mask):
        outputs = self.base_model(input_ids, attention_mask=attention_mask)
        last_hidden = outputs.last_hidden_state
        reward = self.value_head(last_hidden[:, -1, :])
        return reward.squeeze(-1)
```

### Reward Model Loss

```python
class RewardModelLoss(nn.Module):
    """Bradley-Terry 模型建模偏好概率"""
    
    def forward(self, chosen_rewards, rejected_rewards):
        # 目标：chosen_reward > rejected_reward
        logits = chosen_rewards - rejected_rewards
        labels = torch.ones_like(logits)
        
        loss = F.binary_cross_entropy_with_logits(logits, labels)
        accuracy = ((chosen_rewards - rejected_rewards) > 0).float().mean()
        
        return loss, {'accuracy': accuracy.item()}
```

## 4.2 PPO / DPO

### RLHF 流程

```
┌─────────────────────────────────────────────────────────────────┐
│                        RLHF 全流程                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Step 1: 训练 Reward Model (RM)                                  │
│  ┌──────────────────────────────────────────┐                   │
│  │  人类对同一个问题的多个回答进行排序       │                   │
│  │  ↓                                      │                   │
│  │  学习"哪个回答更好"的偏好函数             │                   │
│  └──────────────────────────────────────────┘                   │
│                           ↓                                      │
│  Step 2: PPO 微调策略                                            │
│  ┌──────────────────────────────────────────┐                   │
│  │  用 RM 的反馈作为奖励                    │                   │
│  │  用 PPO 算法优化语言模型                 │                   │
│  └──────────────────────────────────────────┘                   │
│                           ↓                                      │
│  Step 3: 对齐后的模型                                            │
│  ┌──────────────────────────────────────────┐                   │
│  │  回答更有帮助、更无害、更诚实             │                   │
│  └──────────────────────────────────────────┘                   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### PPO Loss

```python
class PPOLoss(nn.Module):
    def __init__(self, clip_eps=0.2, value_coef=0.5, entropy_coef=0.01):
        super().__init__()
        self.clip_eps = clip_eps
        self.value_coef = value_coef
        self.entropy_coef = entropy_coef
    
    def forward(self, old_log_probs, new_log_probs, rewards, values, returns):
        # 1. 策略比率
        ratio = torch.exp(new_log_probs - old_log_probs)
        
        # 2. Clipped Surrogate Objective
        ratio_clipped = torch.clamp(ratio, 1 - self.clip_eps, 1 + self.clip_eps)
        advantages = rewards
        
        surr1 = ratio * advantages
        surr2 = ratio_clipped * advantages
        policy_loss = -torch.min(surr1, surr2).mean()
        
        # 3. 价值损失
        value_loss = F.mse_loss(values, returns)
        
        # 4. 熵奖励
        entropy = -(new_log_probs.exp() * new_log_probs).mean()
        
        # 5. 总损失
        total_loss = (
            policy_loss +
            self.value_coef * value_loss -
            self.entropy_coef * entropy
        )
        
        return total_loss
```

### DPO (Direct Preference Optimization)

DPO 简化了 RLHF，不需要训练 Reward Model，直接用偏好数据优化。

```python
class DPOLoss(nn.Module):
    def __init__(self, beta=0.1):
        super().__init__()
        self.beta = beta
    
    def forward(self, policy_chosen, policy_rejected, ref_chosen, ref_rejected):
        chosen_log_ratio = policy_chosen - ref_chosen
        rejected_log_ratio = policy_rejected - ref_rejected
        
        logits = self.beta * (chosen_log_ratio - rejected_log_ratio)
        loss = -torch.log(torch.sigmoid(logits)).mean()
        
        accuracy = (logits > 0).float().mean()
        return loss, {'accuracy': accuracy.item()}
```

### PPO vs DPO 对比

| 特性 | PPO | DPO |
|------|-----|-----|
| 需要 Reward Model | ✅ | ❌ |
| 实现复杂度 | 高 | 低 |
| 训练稳定性 | 中 | 高 |
| 显存需求 | 高 | 低 |
| 适用场景 | 生产环境 | 快速实验 |

---

# 6. 知识蒸馏

## 知识蒸馏原理

将大模型（教师模型）的知识迁移到小模型（学生模型）。

```
┌────────────────────────────────────────────────────────────────┐
│                     知识蒸馏流程                                 │
├────────────────────────────────────────────────────────────────┤
│                                                                 │
│  教师模型（Large）          学生模型（Small）                    │
│       │                           │                             │
│       ↓                           │                             │
│  输出 logits ──────────→  学习软目标分布                       │
│       │                           │                             │
│       │                           ↓                             │
│       │                    组合 Loss                           │
│       │                    ┌─────────┐                         │
│       │                    │ α·CE +  │                         │
│       │                    │(1-α)·KL │                         │
│       │                    └─────────┘                         │
│       │                           │                             │
│       └───────────────────────────┘                             │
│                                                                 │
└────────────────────────────────────────────────────────────────┘
```

## Distillation Loss

```python
class DistillationLoss(nn.Module):
    def __init__(self, temperature=4.0, alpha=0.7):
        super().__init__()
        self.temperature = temperature
        self.alpha = alpha
    
    def forward(self, student_logits, teacher_logits, labels):
        # 硬目标 Loss
        ce_loss = F.cross_entropy(
            student_logits.view(-1, student_logits.size(-1)),
            labels.view(-1),
            ignore_index=-100
        )
        
        # 软目标 Loss
        student_soft = F.log_softmax(student_logits / self.temperature, dim=-1)
        teacher_soft = F.softmax(teacher_logits / self.temperature, dim=-1)
        
        kl_loss = F.kl_div(student_soft, teacher_soft, reduction='batchmean')
        kl_loss = kl_loss * (self.temperature ** 2)
        
        # 组合
        total_loss = self.alpha * ce_loss + (1 - self.alpha) * kl_loss
        
        return total_loss, {'ce_loss': ce_loss.item(), 'kl_loss': kl_loss.item()}
```

## 显存与配置

| 教师 → 学生 | 推荐方法 | 说明 |
|------------|---------|------|
| 70B → 7B | QLoRA + 增量蒸馏 | 阶段式蒸馏 |
| 7B → 1B | 全蒸馏 | 标准配置 |
| 7B → 3B | LoRA + KL散度 | 常用选择 |

---

# 7. 其他任务类型

## 6.1 回归与分数预测

### Reward Model（偏好分数预测）

```python
class RewardModelLoss(nn.Module):
    """预测文本质量分数"""
    
    def forward(self, chosen_rewards, rejected_rewards):
        # Pairwise Loss
        logits = chosen_rewards - rejected_rewards
        labels = torch.ones_like(logits)
        loss = F.binary_cross_entropy_with_logits(logits, labels)
        
        accuracy = ((chosen_rewards - rejected_rewards) > 0).float().mean()
        return loss, {'accuracy': accuracy.item()}
```

### 多任务回归

```python
class MultiTaskRegressionLoss(nn.Module):
    def __init__(self, task_weights=None):
        super().__init__()
        self.task_weights = task_weights or {}
    
    def forward(self, predictions_dict, targets_dict):
        total_loss = 0.0
        
        for task_name in self.task_weights.keys():
            if task_name in predictions_dict:
                weight = self.task_weights[task_name]
                task_loss = F.mse_loss(predictions_dict[task_name], targets_dict[task_name])
                total_loss += weight * task_loss
        
        return total_loss
```

## 6.2 文本检索

### Contrastive Learning Loss

```python
class ContrastiveLoss(nn.Module):
    def __init__(self, temperature=0.07):
        super().__init__()
        self.temperature = temperature
    
    def forward(self, embeddings_a, embeddings_b, labels):
        embeddings_a = F.normalize(embeddings_a, p=2, dim=1)
        embeddings_b = F.normalize(embeddings_b, p=2, dim=1)
        
        similarities = (embeddings_a * embeddings_b).sum(dim=1) / self.temperature
        loss = F.cross_entropy(similarities, labels)
        
        return loss
```

### CLIP Loss

```python
class CLIPLoss(nn.Module):
    """双向对比学习"""
    
    def forward(self, image_embeddings, text_embeddings):
        image_embeddings = F.normalize(image_embeddings, p=2, dim=1)
        text_embeddings = F.normalize(text_embeddings, p=2, dim=1)
        
        logits = torch.matmul(image_embeddings, text_embeddings.T) / self.temperature
        
        batch_size = image_embeddings.size(0)
        labels = torch.arange(batch_size, device=image_embeddings.device)
        
        loss_i2t = F.cross_entropy(logits, labels)
        loss_t2i = F.cross_entropy(logits.T, labels)
        
        return (loss_i2t + loss_t2i) / 2
```

## 6.3 多模态

### LLaVA Loss

```python
class LLaVALoss(nn.Module):
    """视觉-语言指令微调"""
    
    def forward(self, text_logits, labels):
        shifted_logits = text_logits[:, :-1, :]
        shifted_labels = labels[:, 1:]
        
        lm_loss = F.cross_entropy(
            shifted_logits.view(-1, shifted_logits.size(-1)),
            shifted_labels.view(-1),
            ignore_index=-100
        )
        
        return lm_loss
```

---

# 8. 模型优化：量化和剪枝

## 8.1 模型量化 (Quantization)

量化是将模型权重从高精度（FP32/BF16）转换为低精度（INT8/INT4）以减少显存占用和加速推理的技术。

### 量化方法对比

| 方法 | 精度 | 显存压缩 | 速度提升 | 精度损失 | 适用场景 |
|------|------|---------|---------|---------|---------|
| **FP16** | 16位 | 2x | 1.5x | 无 | 基线 |
| **INT8** | 8位 | 4x | 2-3x | 极小 | 推理加速 |
| **INT4** | 4位 | 8x | 3-4x | 较小 | 边缘部署 |
| **NF4** | 4位(非对称) | 8x | 3-4x | 极小 | QLoRA |

### 量化原理

```
原始权重: [1.23, -0.45, 2.78, -1.34, 0.89]
     ↓
量化因子: scale = max(abs(weights)) / 127  ≈ 0.022
     ↓
INT8值:   [56, -20, 127, -61, 41]
     ↓
反量化:   [1.23, -0.44, 2.79, -1.34, 0.90]  ≈ 原始值
```

### GGML / llama.cpp 量化

```python
# 使用 llama.cpp 量化模型
# 支持的量化类型: Q4_0, Q4_1, Q5_0, Q5_1, Q8_0, F16

# 命令行量化
# ./quantize models/llama-7b/ggml-model-f16.bin \
#     models/llama-7b/ggml-model-q4_0.bin Q4_0

# 量化类型说明
"""
Q4_0: 4位量化，0号版本，最常用
Q4_1: 4位量化，1号版本，精度稍好
Q5_0: 5位量化，0号版本
Q5_1: 5位量化，1号版本
Q8_0: 8位量化，几乎无损
"""
```

### GPTQ 量化

GPTQ 是一种一次性的 post-training 量化方法，适合大规模模型。

```python
from auto_gptq import AutoGPTQForCausalLM, BaseQuantizeConfig

# GPTQ 量化配置
quantize_config = BaseQuantizeConfig(
    bits=4,                    # 量化位数
    group_size=128,            # 每组大小
    desc_act=True,             # 激活顺序量化
)

# 量化模型
model = AutoGPTQForCausalLM.from_pretrained(
    "meta-llama/Llama-2-7b-hf",
    quantize_config=quantize_config,
)

# 校准数据
quantize_config.quantize_config.calibration_data = calibration_data

# 保存量化模型
model.save_quantized("llama-2-7b-4bit")
```

### AWQ (Activation-Aware Quantization)

AWQ 考虑激活分布，对权重进行非均匀量化。

```python
from awq import AutoAWQForCausalLM
from transformers import AutoTokenizer

# AWQ 量化
model = AutoAWQForCausalLM.from_pretrained("meta-llama/Llama-2-7b")
tokenizer = AutoTokenizer.from_pretrained("meta-llama/Llama-2-7b")

# 量化配置
quant_config = {
    "zero_point": True,
    "q_group_size": 128,
    "w_bit": 4,
    "version": "GEMM"
}

# 校准
model.quantize(tokenizer, quant_config=quant_config)
model.save_quantized("llama-2-7b-awq")
```

### ExLlamaV2 量化格式

ExLlamaV2 是专门为 LLaMA 系列优化的量化推理引擎。

```python
# ExLlamaV2 支持的量化格式
"""
GPTQ 格式 (.safetensors)
ExLlamaV2 格式 (.pt)
AWQ 格式 (.awq)

推荐配置:
• 7B 模型: Q4_K_M (4位，中等质量)
• 13B 模型: Q5_K_S (5位，快速)
• 70B 模型: Q4_K_M x 2 (4位，分片)
"""
```

## 8.2 模型剪枝 (Pruning)

剪枝是移除模型中不重要的权重或神经元以减少参数量和计算量。

### 剪枝方法分类

| 类型 | 说明 | 适用场景 |
|------|------|---------|
| **Unstructured Pruning** | 任意权重置零 | 稀疏加速需硬件支持 |
| **Structured Pruning** | 按结构（神经元/注意力头）剪枝 | 通用场景 |
| **Magnitude Pruning** | 基于权重绝对值大小 | 简单有效 |
| **Gradient-based Pruning** | 基于梯度重要性 | 精度更高 |
| **Sparse MoE** | 动态激活专家 | MoE 模型 |

### 常用剪枝工具

```python
# 使用 TorchPruning 进行结构化剪枝
import torch_pruning as tp

# 重要性准则
def magnitude_criterion(model, layer):
    return torch.abs(layer.weight).sum(dim=(1, 2, 3)).mean()

# 创建剪枝器
pruner = tp.pruner.MagnitudePruner(
    model,
    example_inputs,
    importance=magnitude_criterion,
    ch_sparsity=0.5,  # 剪枝 50% 的通道
)

# 执行剪枝
pruner.step()
```

### SparseGPT 剪枝

SparseGPT 是一种针对 LLM 的高效剪枝方法。

```python
# SparseGPT 剪枝流程
"""
1. 输入校准数据
2. 逐层分析重要性
3. 使用 OBD/OBS 算法重构权重
4. 剪枝不重要权重
5. 恢复精度损失
"""

from sparsegpt import SparseGPT
from transformers import AutoModelForCausalLM

model = AutoModelForCausalLM.from_pretrained("meta-llama/Llama-2-7b")

# SparseGPT 剪枝
sparse_model = SparseGPT(model, sparsity=0.5)
sparse_model.quantize_and_prune(calibration_data)
```

### Wanda (Pruning by Initialization)

Wanda 是一种无需训练的剪枝方法，基于权重和激活的乘积。

```python
# Wanda 剪枝原理
"""
重要性分数 = |W| × ||激活值||
• W: 权重矩阵
• 激活值: 下一层输入

分数低的权重被剪枝
"""

# 使用 transformers 自带的剪枝功能
from transformers import AutoModelForCausalLM, TrainingArguments

model = AutoModelForCausalLM.from_pretrained("meta-llama/Llama-2-7b")

# 配置剪枝
pruning_config = {
    "method": "wanda",
    "sparsity": 0.5,
    "sparsity_schedule": "constant",
}

# 剪枝
model.prune(pruning_config)
```

### 剪枝与量化结合

```python
# 剪枝 + 量化 最佳实践
"""
推荐流程:
1. 原始模型
2. SparseGPT 剪枝 (50% 稀疏度)
3. GPTQ 量化 (INT4)
4. 部署到 exllamav2

效果:
• 原始 70B: 140GB
• 剪枝后: 70GB
• 量化后: 18GB
• 推理速度: 3-4x 加速
"""
```

---

# 9. vLLM 推理部署

## 9.1 vLLM 简介

vLLM 是 PagedAttention 高效推理引擎，支持 Continuous Batching、Prefix Caching 等优化。

### 核心特性

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              vLLM 核心特性                                   │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【PagedAttention】                                                        │
│  • 类似操作系统虚拟内存管理 KV Cache                                        │
│  • 显存利用率提升 2-4x                                                     │
│  • 支持长上下文（最高 128K tokens）                                        │
│                                                                            │
│  【Continuous Batching】                                                    │
│  • 动态批处理，不等待所有请求完成                                          │
│  • 吞吐量提升 10-20x vs HuggingFace                                      │
│                                                                            │
│  【Prefix Caching】                                                        │
│  • 复用相同前缀的 KV Cache                                                 │
│  • 系统提示词场景加速明显                                                  │
│                                                                            │
│  【量化推理】                                                               │
│  • 支持 AWQ、GPTQ、SqueezeLLM                                              │
│  • INT4/INT8 加速推理                                                      │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

## 9.2 vLLM 快速上手

### 安装

```bash
# 推荐安装
pip install vllm

# 从源码安装（最新特性）
git clone https://github.com/vllm-project/vllm.git
cd vllm
pip install -e .
```

### 基本推理

```python
from vllm import LLM, SamplingParams

# 初始化模型
llm = LLM(
    model="meta-llama/Llama-2-7b-chat-hf",
    tensor_parallel_size=2,  # 使用 2 张卡
    gpu_memory_utilization=0.9,
)

# 采样参数
sampling_params = SamplingParams(
    temperature=0.7,
    top_p=0.95,
    max_tokens=256,
)

# 批量推理
outputs = llm.generate(["请介绍一下北京", "什么是人工智能？"], sampling_params)

for output in outputs:
    print(f"Input: {output.prompt}")
    print(f"Output: {output.outputs[0].text}")
```

### OpenAI 兼容 API

```bash
# 启动 API 服务
python -m vllm.entrypoints.openai.api_server \
    --model meta-llama/Llama-2-7b-chat-hf \
    --tensor-parallel-size 2 \
    --port 8000
```

```python
# 调用 API
import openai

client = openai.OpenAI(
    api_key="EMPTY",
    base_url="http://localhost:8000/v1"
)

response = client.chat.completions.create(
    model="meta-llama/Llama-2-7b-chat-hf",
    messages=[
        {"role": "system", "content": "你是一个有帮助的助手"},
        {"role": "user", "content": "解释一下什么是机器学习"}
    ],
    temperature=0.7,
    max_tokens=512,
)
```

## 9.3 多卡推理配置

### Tensor Parallelism (张量并行)

```python
from vllm import LLM

# 8 卡张量并行
llm = LLM(
    model="meta-llama/Llama-2-70b-hf",
    tensor_parallel_size=8,
    gpu_memory_utilization=0.95,
    trust_remote_code=True,
)
```

### Pipeline Parallelism (流水线并行)

```python
# 混合并行: TP=4 + PP=2 = 8 卡
llm = LLM(
    model="meta-llama/Llama-2-70b-hf",
    tensor_parallel_size=4,
    pipeline_parallel_size=2,
    gpu_memory_utilization=0.9,
)
```

### 多节点推理

```bash
# 多节点启动脚本
# Node 0 (master)
python -m vllm.entrypoints.openai.api_server \
    --model meta-llama/Llama-2-70b-hf \
    --tensor-parallel-size 8 \
    --pipeline-parallel-size 2 \
    --nodelist "node0,node1" \
    --host 0.0.0.0 \
    --port 8000
```

## 9.4 vLLM 高级配置

### 量化推理

```python
from vllm import LLM

# AWQ 量化推理
llm = LLM(
    model="meta-llama/Llama-2-7b/",
    quantization="awq",
    tensor_parallel_size=1,
)

# SqueezeLLM 量化
llm = LLM(
    model="meta-llama/Llama-2-7b/",
    quantization="squeezellm",
    tensor_parallel_size=1,
)
```

### 长上下文配置

```python
# 支持 128K 上下文的配置
llm = LLM(
    model="meta-llama/Llama-2-7b-32k/",
    max_model_len=32768,  # 最大上下文长度
    gpu_memory_utilization=0.85,
    enable_prefix_caching=True,  # 启用前缀缓存
)

# Sampling 参数
sampling_params = SamplingParams(
    max_tokens=4096,  # 最大生成长度
    temperature=0.0,   # 确定性输出
    stop=["<|endoftext|>"],
)
```

### 性能调优

```python
# 生产环境推荐配置
llm = LLM(
    model="meta-llama/Llama-2-70b-chat-hf",

    # 并行策略
    tensor_parallel_size=8,
    pipeline_parallel_size=1,

    # 显存管理
    gpu_memory_utilization=0.95,
    max_model_len=4096,

    # 性能优化
    enable_prefix_caching=True,
    enable_chunked_prefill=True,  # 分块预填充

    # 量化
    # quantization="awq",

    # dtype
    dtype="bfloat16",
)
```

### 请求调度配置

```python
# Continuous Batching 配置
engine_args = AsyncEngineArgs(
    model="meta-llama/Llama-2-7b-chat-hf",

    # 调度器
    max_num_seqs=256,        # 最大并发序列数
    max_num_batched_tokens=8192,  # 最大批处理 tokens

    # 前缀缓存
    enable_prefix_caching=True,
    prefix_guided_prefix_sampling=True,

    # 分布式
    tensor_parallel_size=2,
    pipeline_parallel_size=1,
)
```

## 9.5 SGLang 推理框架

SGLang 是新一代高性能 LLM 推理框架，基于 RadixAttention 技术，在多轮对话和结构化输出场景有显著优势。

### 核心特性

```
┌────────────────────────────────────────────────────────────────────────────┐
│                              SGLang 核心特性                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  【RadixAttention】                                                        │
│  • 前缀树（Radix Tree）管理 KV Cache                                      │
│  • 自动复用跨请求的共享前缀                                                │
│  • 极致利用系统提示词的缓存                                                │
│                                                                            │
│  【结构化输出】                                                             │
│  • 原生支持 JSON Schema / 正则表达式约束                                   │
│  • 高效的有限状态机解码                                                    │
│  • 超越基于采样的方法                                                      │
│                                                                            │
│  【连续批处理 + 前缀复用】                                                  │
│  • 支持动态结构化输入（多模态、工具调用）                                   │
│  • 更好的公平性调度                                                        │
│                                                                            │
│  【支持后端】                                                               │
│  • vLLM（推荐）、TensorRT-LLM、LightLLM                                     │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

### SGLang vs vLLM

| 特性 | SGLang | vLLM |
|------|--------|------|
| **前缀缓存** | RadixAttention（自动） | Prefix Caching（手动） |
| **结构化输出** | 原生支持 FSM | 需 guided decoding |
| **吞吐量** | 多轮对话场景更优 | 单轮推理更强 |
| **API 兼容性** | OpenAI + 扩展 | OpenAI |
| **学习曲线** | 稍高 | 低 |

### 快速上手

```python
from sglang import instruct, generate

@instruct
def chatbot():
    system "你是一个有帮助的AI助手"
    user "{question}"
    assistant

# 单轮对话
result = chatbot(question="解释一下什么是量子计算")
print(result)

# 多轮对话（自动复用 KV Cache）
messages = [
    {"role": "system", "content": "你是一个Python编程助手"},
    {"role": "user", "content": "写一个快速排序"},
]
result = generate(messages, max_tokens=512)
```

### 结构化输出（核心优势）

```python
from sglang import define_random_format

# 定义输出格式
class MovieReview(BaseModel):
    sentiment: str = Field(description="情感: positive/negative/neutral")
    score: int = Field(description="评分 1-10")
    key_points: List[str] = Field(description="关键点，最多3条")

# 使用
@sglang.function
def review_movie(movie: str):
    system "你是一个专业的影评人"
    user f"评论电影: {movie}"
    assistant JSON MovieReview

# 调用
result = review_movie(movie="阿凡达")
# result.sentiment, result.score, result.key_points 自动提取
```

### 启用 vLLM 后端

```bash
# 安装
pip install sglang

# 启动服务器（使用 vLLM 后端）
python -m sglang.launch_server \
    --model-path meta-llama/Llama-2-7b-chat-hf \
    --port 30000 \
    --random-seed 42
```

```python
from sglang import SglangEngine

# 创建引擎
engine = SglangEngine(
    model_path="meta-llama/Llama-2-7b-chat-hf",
    tp_size=2,  # 张量并行
)

# 批量推理
prompts = ["问题1", "问题2", "问题3"]
results = engine.generate(prompts, max_tokens=256)

for r in results:
    print(r["text"])
```

### 带约束的生成

```python
from sglang import gen

# JSON Schema 约束
result = gen(
    "解释量子计算",
    temperature=0.7,
    response_format={
        "type": "json_object",
        "schema": {
            "topic": {"type": "string"},
            "difficulty": {"type": "string", "enum": ["easy", "medium", "hard"]},
            "summary": {"type": "string"}
        }
    }
)

# 正则表达式约束
result = gen(
    "生成一个IP地址",
    regex=r"\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}"
)

# 关键词约束
result = gen(
    "解释机器学习",
    keywords=["算法", "数据", "模型"]
)
```

### 生产部署

```yaml
# docker-compose.yml
version: '3.8'
services:
  sglang:
    image: lmsysorg/sglang:latest
    ports:
      - "30000:30000"
    volumes:
      - ./models:/models
    environment:
      - CUDA_VISIBLE_DEVICES=0,1
    command: >
      python -m sglang.launch_server
      --model-path /models/llama-2-7b
      --port 30000
      --tp 2
      --mem-fraction-static 0.9
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 2
              capabilities: [gpu]
```

### 最佳实践

```
┌────────────────────────────────────────────────────────────────────────────┐
│                          SGLang 最佳使用场景                               │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  ✅ 强烈推荐                                                              │
│  ─────────────────────────────────────────────────────────────────────────│
│  • 多轮对话系统（聊天机器人、客服）                                        │
│  • 结构化输出（JSON、Schema 约束）                                         │
│  • 工具调用 / 函数执行                                                     │
│  • Agent 多步推理任务                                                      │
│                                                                            │
│  ⚠️ 可选                                                                  │
│  ─────────────────────────────────────────────────────────────────────────│
│  • 长上下文任务（>32K）                                                   │
│  • 批量单轮推理                                                           │
│                                                                            │
│  ❌ 不推荐                                                                │
│  ─────────────────────────────────────────────────────────────────────────│
│  • 简单单轮问答（vLLM 更快）                                              │
│  • 非结构化输出场景                                                       │
│                                                                            │
└────────────────────────────────────────────────────────────────────────────┘
```

## 9.6 vLLM vs 其他推理框架

| 特性 | SGLang | vLLM | Text Generation Inference | llama.cpp |
|------|--------|------|--------------------------|-----------|
| **吞吐量** | 高 | 最高 | 高 | 中 |
| **显存效率** | RadixAttention | PagedAttention | Default | 手动管理 |
| **前缀缓存** | 自动（RadixTree） | 需开启 | 部分支持 | 无 |
| **结构化输出** | 原生 FSM | guided decoding | 部分支持 | 无 |
| **API 兼容** | OpenAI + | OpenAI | OpenAI | 无 |
| **多轮对话** | 最优 | 一般 | 一般 | 低 |
| **适用场景** | Agent/多轮 | 高吞吐单轮 | 生产 | 本地/边缘 |

## 9.6 生产部署最佳实践

### Docker 部署

```dockerfile
# Dockerfile
FROM nvidia/cuda:12.1-devel-ubuntu22.04

WORKDIR /app

# 安装 vLLM
RUN pip install vllm

# 复制模型（可选）
COPY models /models

# 启动服务
CMD ["python", "-m", "vllm.entrypoints.openai.api_server", \
     "--model", "/models/llama-2-7b", \
     "--tensor-parallel-size", "2", \
     "--port", "8000"]
```

```bash
# 运行容器
docker run --gpus all \
    -p 8000:8000 \
    -v /models:/models \
    --ipc=host \
    vllm-image
```

### Kubernetes 部署

```yaml
# deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: vllm-inference
spec:
  replicas: 2
  template:
    spec:
      containers:
      - name: vllm
        image: vllm:latest
        resources:
          limits:
            nvidia.com/gpu: 2
            memory: "100Gi"
          requests:
            nvidia.com/gpu: 2
            memory: "80Gi"
        args:
        - "--model"
        - "/models/llama-2-70b"
        - "--tensor-parallel-size"
        - "2"
        - "--gpu-memory-utilization"
        - "0.9"
        volumeMounts:
        - name: model-volume
          mountPath: /models
      volumes:
      - name: model-volume
        persistentVolumeClaim:
          claimName: model-pvc
```

### 负载均衡配置

```nginx
# nginx.conf
upstream vllm_backend {
    server vllm-1:8000;
    server vllm-2:8000;
    least_conn;  # 最少连接优先
}

server {
    listen 80;

    location /v1/chat/completions {
        proxy_pass http://vllm_backend/v1/chat/completions;
        proxy_buffering off;
        proxy_set_header Host $host;
    }
}
```

---

# 10. 微调方法选型

## 综合选型表

### 硬件配置 × 微调方法

| 硬件 | 7B 模型 | 13B 模型 | 34B 模型 | 70B 模型 |
|------|---------|----------|----------|----------|
| **RTX 4090 (24GB)** | QLoRA + LoRA | QLoRA + LoRA | - | - |
| **A100 40GB** | LoRA / 全参 | LoRA | QLoRA + LoRA | QLoRA + LoRA |
| **A100 80GB** | 全参 | LoRA / 全参 | LoRA | QLoRA + LoRA |
| **多卡 A100** | 全参 | 全参 | 全参 | 全参 / LoRA |

### 数据规模 × 微调方法

| 数据规模 | 推荐方法 | 说明 |
|---------|---------|------|
| **< 1K** | Freeze + Embedding | 避免过拟合 |
| **1K - 10K** | QLoRA / LoRA | 平衡效果和效率 |
| **10K - 100K** | LoRA / 全参 | 根据硬件选择 |
| **> 100K** | 全参微调 | 数据充足 |

### 任务需求 × 微调方法

| 任务需求 | 推荐方法 | 说明 |
|---------|---------|------|
| **保持原有能力** | LoRA / QLoRA | 改动小 |
| **快速迭代** | Freeze + Embedding | 训练快 |
| **极致效果** | 全参微调 | 上限最高 |
| **边缘部署** | QLoRA + INT8 | 体积小 |

---

# 11. Loss 选型

## 任务 × Loss 选型表

| 任务类型 | 推荐 Loss | 微调方法 | 核心指标 |
|---------|---------|---------|---------|
| **通用对话** | Cross Entropy + Response Mask | QLoRA/LoRA | PPL, Accuracy |
| **领域微调** | Weighted CE + Length Norm | LoRA/全参 | PPL, 领域准确率 |
| **思维链推理** | Full CE | LoRA | 推理正确率 |
| **知识蒸馏** | KL Divergence + CE | LoRA/QLoRA | 分布相似度 |
| **Reward Model** | BCE / Pairwise Margin | LoRA/全参 | 排序准确率 |
| **PPO** | PPO Loss | LoRA/全参 | 人类偏好分数 |
| **DPO** | DPO Loss | QLoRA/LoRA | 偏好准确率 |
| **文本检索** | Contrastive / InfoNCE | LoRA/全参 | Recall@K |
| **图文对齐** | CLIP Loss | LoRA | 检索 Recall |

## 完整选型指南

### SFT Loss 选择

```
任务类型 → 推荐 Loss

通用对话 → Cross Entropy + Response Mask
领域微调 → Weighted CE + Length Normalization
思维链 → Full CE (计算整个回答)
高质量数据 → CE + Label Smoothing
```

### RLHF Loss 选择

```
需求 → 推荐 Loss

生产环境 → PPO Loss
快速实验 → DPO Loss
防止过度优化 → IPO Loss
灵活场景 → KTO Loss
```

---

# 12. 常见问题与解决方案

## 训练问题速查表

| 症状 | 可能原因 | 解决方案 |
|-----|---------|---------|
| Loss = NaN | 梯度爆炸/数据问题 | 梯度裁剪、BF16、动态 Loss Scale |
| Loss 不下降 | 学习率/数据问题 | 调整学习率、检查数据格式 |
| Loss 震荡 | 学习率太高 | 降低学习率、添加 warmup |
| 准确率不提升 | 模型容量不足 | 换更大的模型 |
| 向量归一化 = 0 | 表示崩溃 | 强制归一化、添加正则化 |
| 验证 Loss 上升 | 过拟合 | 减少 epochs、使用 LoRA |
| KL 散度爆炸 | PPO 更新太大 | 增强 KL 惩罚 |

## Loss 不下降排查

```python
# 1. 检查数据格式
print(f"Input shape: {input_ids.shape}")
print(f"Label sample: {labels[0, :10]}")  # 确认 -100 mask 位置

# 2. 检查 Loss 计算
valid_labels = labels[labels != -100]
print(f"Valid label count: {len(valid_labels)}")

# 3. 检查学习率
print(f"Current LR: {optimizer.param_groups[0]['lr']}")

# 4. 检查梯度
for name, param in model.named_parameters():
    if param.grad is not None:
        print(f"{name}: grad_norm={param.grad.norm()}")
```

## DPO 过度优化

**症状：** 回答变得不自然，过于"啰嗦"或"过度礼貌"。

**解决方案：**

```python
# 1. 使用 IPO Loss 替代 DPO
class IPOLoss(nn.Module):
    def __init__(self, tau=0.1):
        super().__init__()
        self.tau = tau
    
    def forward(self, policy_chosen, policy_rejected, ref_chosen, ref_rejected):
        chosen_log_ratio = policy_chosen - ref_chosen
        rejected_log_ratio = policy_rejected - ref_rejected
        dpo_logits = chosen_log_ratio - rejected_log_ratio
        
        # IPO 正则化
        regularization = (chosen_log_ratio - rejected_log_ratio) ** 2
        loss = (torch.sigmoid(dpo_logits - 0.5 * self.tau) - 0.5) ** 2
        loss = loss + self.tau * regularization
        
        return loss.mean()

# 2. 添加标签平滑
dpo_config = {
    "label_smoothing": 0.1,
}

# 3. 减少训练步数
dpo_config = {
    "num_train_epochs": 1,  # 通常 1-2 个 epoch
    "max_steps": 1000,
}
```

## 向量表示崩溃

**症状：** 所有向量趋近于零或相同。

**解决方案：**

```python
# 强制归一化
class NormalizedContrastiveLoss(nn.Module):
    def forward(self, embeddings_a, embeddings_b):
        embeddings_a = F.normalize(embeddings_a, p=2, dim=1)
        embeddings_b = F.normalize(embeddings_b, p=2, dim=1)
        
        similarity = (embeddings_a * embeddings_b).sum(dim=1) / self.temperature
        loss = F.cross_entropy(similarity, torch.arange(len(similarity)))
        
        # 范数正则化
        norm_penalty = torch.abs(embeddings_a.norm(dim=1) - 1.0).mean()
        
        return loss + 0.1 * norm_penalty
```

## 训练监控

```python
class TrainingDiagnostics:
    """训练诊断工具"""
    
    def check_training_health(self, step, loss, model):
        issues = []
        
        # Loss 检查
        if math.isnan(loss) or math.isinf(loss):
            issues.append("CRITICAL: Loss is NaN/Inf")
        
        # 梯度检查
        grad_norm = self._compute_grad_norm(model)
        if grad_norm > 10.0:
            issues.append(f"WARNING: Large gradient norm: {grad_norm:.2f}")
        if grad_norm < 0.001:
            issues.append(f"WARNING: Small gradient norm: {grad_norm:.4f}")
        
        # 输出诊断结果
        if issues:
            print(f"\nStep {step} Diagnostics:")
            for issue in issues:
                print(f"  ⚠️  {issue}")
        
        return issues
    
    def _compute_grad_norm(self, model):
        total_norm = 0.0
        for p in model.parameters():
            if p.grad is not None:
                param_norm = p.grad.data.norm(2)
                total_norm += param_norm.item() ** 2
        return total_norm ** 0.5
```

---

# 附录

## 关键概念速查表

| 概念 | 全称 | 说明 |
|-----|------|------|
| **Base Model** | 基座模型 | 预训练完成，知识丰富但不懂指令 |
| **Instruct Model** | 指令模型 | SFT 后，能理解并遵循指令 |
| **Aligned Model** | 对齐模型 | RLHF 后，符合人类偏好 |
| **RM** | Reward Model | 学习人类偏好的奖励模型 |
| **KL Divergence** | KL 散度 | 衡量两个分布的差异 |
| **PPO** | Proximal Policy Optimization | 主流强化学习算法 |
| **DPO** | Direct Preference Optimization | 简化的偏好优化方法 |
| **LoRA** | Low-Rank Adaptation | 低秩适配器微调 |
| **QLoRA** | Quantized LoRA | 量化 LoRA |
| **Loss Spike** | 损失突变 | 训练不稳定的表现 |
| **Catastrophic Forgetting** | 灾难性遗忘 | 微调时忘记预训练知识 |
| **Reward Hacking** | 奖励黑客 | 模型找到"取巧"得高分的方法 |

## 训练流程回顾

```
┌────────────────────────────────────────────────────────────────────┐
│                        完整训练流程                                 │
├────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  Stage 1: 预训练 (Pre-training)                                     │
│  ┌────────────────────────────────────────────────────────────┐   │
│  │  数据：数万亿 token 的互联网文本                              │   │
│  │  任务：Next Token Prediction                                │   │
│  │  优化器：AdamW，LR ~ 1e-4                                    │   │
│  │  产出：Base Model                                            │   │
│  └────────────────────────────────────────────────────────────┘   │
│                           ↓                                        │
│  Stage 2: SFT (有监督微调)                                          │
│  ┌────────────────────────────────────────────────────────────┐   │
│  │  数据：指令-回答 对（10K-100K 条）                          │   │
│  │  任务：监督学习，只计算 response loss                        │   │
│  │  微调：LoRA / QLoRA / 全参                                  │   │
│  │  产出：Instruct Model                                       │   │
│  └────────────────────────────────────────────────────────────┘   │
│                           ↓                                        │
│  Stage 3: RLHF (人类反馈强化学习)                                   │
│  ┌────────────────────────────────────────────────────────────┐   │
│  │  Step 1: 训练 Reward Model                                 │   │
│  │  Step 2: PPO/DPO 微调                                      │   │
│  │  产出：Aligned Model                                        │   │
│  └────────────────────────────────────────────────────────────┘   │
│                                                                     │
│  成本对比（以 70B 模型为例）：                                       │
│  - 预训练：~$200万                                                 │
│  - SFT：~$10-50万                                                  │
│  - RLHF：~$50-100万                                                │
│                                                                     │
└────────────────────────────────────────────────────────────────────┘
```
