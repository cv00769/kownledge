# RAG应用开发

RAG 已经进化出了几种截然不同的架构模式。

我们可以按照**复杂程度**和**处理逻辑**把它们分为以下四大类：

------

### 1. 基础型 RAG (Naive RAG) 

这是最原始的版本，流程非常线性：**切分文档 -> 向量化 -> 检索 -> 生成**。

- **痛点：** 容易搜到不相关的“噪音”，或者因为文档切得太碎，导致模型看不懂上下文。
- **适用：** 简单的个人知识库，对准确度要求不算极高的场景。

主要有三个步骤

**索引:**

文档 --> 分块 --> 向量化 --> 存储

**检索:**

用户提问 --> 向量化 --> 检索数据库 --> 得到top-K个相关文档块

**增强生成 

增强提示词 --> **送入大语言模型 (LLM)** --> **多头注意力计算 (Attention Calculation)** --> **逐字预测输出 (Next-Token Prediction)**



 1. 组装“增强提示词” (Prompt Construction)

你不能直接把检索到的 Top-K 文档和用户问题扔给模型，必须用一种**对机器极度友好**的结构封装起来。优秀的 Prompt 工程在这里起决定性作用。

一个工业级的 RAG 提示词通常包含三个独立的分区（推荐使用 XML 标签来做物理隔离，防止模型搞混）：

- **System Directive (系统指令)：** 设定绝对规则。
  - *示例：* “你是一个严谨的金融数据提取器。你的唯一知识来源是 `<context>` 标签中的内容。如果答案不在其中，必须输出 `[NOT_FOUND]`，严禁使用自身权重中的先验知识。”
- **Context Block (上下文区块)：** 这里就是那 Top-K 个文档块的栖息地。
  - *结构：* `<context> [Doc 1]: ... [Doc 2]: ... </context>`
- **User Query (用户意图)：** 原始问题。
  - *结构：* `<question> 2025年Q3的营收是多少？ </question>`

🧮 2. 模型的“阅读”与计算 (Attention Calculation)

当这个庞大的“增强提示词”变成一长串 Token 喂给 LLM 后，大模型的底层（Transformer 架构）开始疯狂运转。

在这里，核心起作用的是 **自注意力机制 (Self-Attention)**。它的数学本质决定了模型能不能从 Top-K 个文档中“揪出”正确的答案：
$$
\text{Attention}(Q, K, V) = \text{softmax}\left(\frac{QK^T}{\sqrt{d_k}}\right)V
$$


- **大白话解释：** 模型在处理 `<question>` 里的每一个字时，都会回头去和 `<context>` 里的每一个字计算“相关性权重”（就是公式里的乘积）。
- **现实问题：** 如果你塞进去的 Top-K 文档太长（比如塞了 20 个 Chunk），这个计算量会呈平方级爆炸。更致命的是，大模型会产生**“迷失在中间 (Lost in the Middle)”**效应——它通常对 Prompt 开头（System指令）和结尾（User问题）的注意力权重最高，而放在中间的参考文档，即使包含了正确答案，其 Attention 权重也可能被稀释到接近于 0，导致模型视而不见。

🖨️ 3. 逐字生成 (Decoding & Output)

计算完权重后，模型开始输出。这其实是一个概率游戏：

- **Logits 计算：** 结合前面所有的信息，模型会计算词表中每一个词（比如几万个汉字）作为下一个输出字的概率分布。
- **采样策略控制：** 为了保证 RAG 的严谨性，我们通常在代码里把 `Temperature` 参数压低到 `0.0` 到 `0.1` 之间，并且限制 `Top-p`。这相当于拿枪指着模型说：“不许发挥创意，选概率最高、最确定的那个字输出！”
- **生成终止：** 直到模型预测出了一个特殊的 `<EOS>` (End of Sentence) Token，或者达到了你设定的最大输出长度，这个回合才算真正结束。





#### 阶段一：数据管道 (Data Pipeline) 的底层逻辑

##### 1. 极其棘手的“文档解析” (Parsing)

在工程界，读文件绝不是 `open(file).read()` 这么简单。

- **PDF 解析的灾难：** PDF 底层是绘制指令（“在 x:100, y:200 画一个字符 A”），它根本没有“段落”的概念。如果你用基础的库（如 PyPDF2），读出来的多栏文本会串行，表格会变成一堆乱码。
- **深度解析方案：** 真正落地时，必须用基于视觉的解析器（如 Unstructured.io 或 PDFMiner），甚至引入小型版视觉模型来识别边界框（Bounding Box），还原真实的阅读顺序（Layout Parser）。

##### 2. 切分算法的微观视角 (Chunking Mechanics)

切分不是切菜，核心是**“语义边界的保留”**。

- **Token 级切分 vs 字符级切分：** 大模型按 Token 计费和理解（比如 "Apple" 可能是一个 Token，而某些生僻字会被拆成多个）。严格的切分器（如 OpenAI 的 `tiktoken`）会直接在 Token 层面进行计算，确保切分后的文本刚好填满窗口。

- **滑动窗口切分 (Sliding Window)：**

  假设 Chunk size 设置为 500 tokens，Overlap（重叠度）设置为 50 tokens。

  系统会从头抓取 500 个 token 作为 Chunk 1；然后**回退** 50 个 token，从第 451 个 token 开始抓取下一个 500 作为 Chunk 2。这在数学上保证了任何跨越切分点的关键实体都能完整保留在至少一个 Chunk 中。

##### 切分的方式:

###### 固定字符切分 (Fixed-size Character Chunking) 🪓

这是最简单粗暴的方法。就像用菜刀切香肠，不管香肠里的肉块是怎么分布的，严格按照设定的长度（比如每 50 个字符）切一刀。

```python
def fixed_size_chunking(text: str, chunk_size: int, overlap: int) -> list:
    """
    纯 Python 实现带重叠的固定长度切分
    """
    if chunk_size <= overlap:
        raise ValueError("切分大小必须大于重叠大小！")
        
    chunks = []
    start = 0
    text_length = len(text)
    
    # 当起点还没到达文本末尾时，继续切
    while start < text_length:
        # 计算当前块的终点
        end = start + chunk_size
        
        # 截取文本块并存入列表
        chunk = text[start:end]
        chunks.append(chunk)
        
        # 核心逻辑：计算下一个块的起点
        # 前进的步长 = 设定的块大小 - 重叠的大小
        step = chunk_size - overlap
        start += step
        
    return chunks

# --- 测试一下 ---
sample_text = "人工智能是计算机科学的一个分支。它企图了解智能的实质，并生产出一种新的能以人类智能相似的方式做出反应的机器。"
print(f"总字数: {len(sample_text)}")

# 我们设定每块最多 15 个字，相邻两块重叠 5 个字
result_chunks = fixed_size_chunking(sample_text, chunk_size=15, overlap=5)

for i, c in enumerate(result_chunks):
    print(f"块 {i+1} (长度 {len(c)}): {c}")
```

- **🟢 优点：** 极其简单，计算速度极快，不需要任何复杂的逻辑。
- **🔴 缺点：** “极其弱智”。它完全不理解语言的结构。如果设定不好，经常会把一个完整的专有名词或者半句话硬生生切成两半，导致语义严重丢失。

------

###### 递归字符切分 (Recursive Character Chunking) 🌲 (🌟 行业默认推荐)

为了解决“暴力切分”破坏语义的问题，递归切分诞生了。它像一个聪明的剥洋葱机器：先尝试按**段落**切（`\n\n`）；如果切出来还是太大，就按**句子**切（`\n`）；如果还大，再按**单词**切（空格）；最后逼不得已，才按**单字**切。

**Python 代码示例：**

```python
import re

def rule_based_chunking(text: str, max_chunk_size: int) -> list:
    """
    纯 Python 实现基于规则的智能切分（优先保段落，其次保句子）
    """
    chunks = []
    
    # 第一步：先按双换行符（段落）强行拆开
    paragraphs = text.split('\n\n')
    
    current_chunk = ""
    
    for para in paragraphs:
        # 剥离多余空白
        para = para.strip()
        if not para:
            continue
            
        # 场景 A：当前暂存块 + 新段落 没有超标，那就把新段落拼进来
        if len(current_chunk) + len(para) <= max_chunk_size:
            current_chunk += para + "\n"
        
        # 场景 B：拼进来会超标，而且这个段落本身就特别长
        elif len(para) > max_chunk_size:
            # 先把已经攒好的暂存块存起来
            if current_chunk:
                chunks.append(current_chunk.strip())
                current_chunk = ""
                
            # 对这个超长段落进行“降级打击”：按句号切分
            # 用正则保留句号本身
            sentences = re.split(r'(?<=[。！？])', para)
            
            for sentence in sentences:
                if len(current_chunk) + len(sentence) <= max_chunk_size:
                    current_chunk += sentence
                else:
                    if current_chunk:
                        chunks.append(current_chunk.strip())
                    current_chunk = sentence
                    
        # 场景 C：拼进来会超标，但新段落本身不长
        else:
            chunks.append(current_chunk.strip())
            current_chunk = para + "\n"
            
    # 把循环结束后还留在暂存区里的最后一点文本存起来
    if current_chunk:
        chunks.append(current_chunk.strip())
        
    return chunks

# --- 测试一下 ---
long_text = """
这是第一段话，非常简短。

这是第二段话，我会把它写得非常非常长。因为我们需要测试当一个段落超过了设定的最大限制时，代码能不能聪明地去寻找句子与句子之间的标点符号。如果找到了句号，它就会从句号这里断开。这样就能防止把一个词切成两半了。

这是第三段话。
"""

# 我们设定每块最多只能装 50 个字
smart_chunks = rule_based_chunking(long_text, max_chunk_size=50)

for i, c in enumerate(smart_chunks):
    print(f"块 {i+1} (长度 {len(c)}): {c}")
```

- **🟢 优点：** 性价比极高！它能在保证 Chunk 大小合适的同时，**最大程度地保持段落和句子的完整性**。这是目前构建 RAG 系统时 90% 场景下的首选方案。
- **🔴 缺点：** 依然是基于标点符号的规则切分，对于排版极其混乱的文档（比如没格式的 PDF 提取文本）效果会打折扣。

------

###### 按 Token 切分 (Token-based Chunking) 🔢

大语言模型（如 GPT-4）收费和计算的单位不是“字符”，而是 **Token**（词元）。一个汉字可能算 1~2 个 Token，一个英文单词可能是 0.7 个 Token。按 Token 切分能严格保证送给模型的文本**绝对不会超出上下文窗口限制**。

**Python 代码示例：** *(注意：运行此代码需要安装 `tiktoken` 库，这是 OpenAI 官方的 Tokenizer)*

```python
import tiktoken

def token_based_chunking(text: str, chunk_size: int, overlap: int) -> list:
    """
    底层逻辑：先将文本翻译成机器懂的数字（Token ID），按数字数组切分，再翻译回人类文本。
    """
    # 1. 加载大模型的“字典”（这里用 GPT-4 的编码标准）
    enc = tiktoken.get_encoding("cl100k_base")
    
    # 2. 将人类文本转化为 Token ID 数组 (例如：[345, 8976, 23, ...])
    tokens = enc.encode(text)
    
    chunks = []
    start = 0
    total_tokens = len(tokens)
    
    # 3. 经典的滑动窗口逻辑，但这次滑动的单位是 Token，不是字符
    while start < total_tokens:
        end = start + chunk_size
        # 截取 Token 数组的一段
        chunk_tokens = tokens[start:end]
        
        # 4. 将切好的 Token 数组，反向解码回人类可读的字符串
        chunk_text = enc.decode(chunk_tokens)
        chunks.append(chunk_text)
        
        # 前进步长
        start += chunk_size - overlap
        
    return chunks

# --- 测试一下 ---
# 注意：跑这段代码需要先 pip install tiktoken
sample_text = "Token切分能极其精准地控制输入给大语言模型的长度，一分钱都不会多花。"
# 我们设定每块最多 10 个 Token，重叠 2 个 Token
result_chunks = token_based_chunking(sample_text, chunk_size=10, overlap=2)

for i, c in enumerate(result_chunks):
    print(f"块 {i+1}: {c}")
```

- **🟢 优点：** **对大模型最友好**。精准控制成本和 Context 窗口，绝不会发生 `Token limit exceeded` 的报错。
- **🔴 缺点：** 破坏力较强。因为 Token 经常把一个词切成两半（比如把 "hamburger" 切成 "ham", "bur", "ger"），单看某一个切分块，人类可能都看不懂，影响相似度检索的精度。

------

###### 语义切分 (Semantic Chunking) 🧠 (前沿高阶玩法)

这是目前最前沿的方法。它不再依赖标点符号，而是**利用一个小型的 Embedding 模型**来实时计算相邻句子的“语义相似度”。如果发现两句话讲的不是一回事（相似度暴跌），就在这里切一刀！

**Python 代码示例（伪代码逻辑概括，具体实现依赖实验性库）：**

```python
import math
import re

# 辅助函数：纯手工计算余弦相似度 (Cosine Similarity)
def cosine_similarity(vec1, vec2):
    dot_product = sum(a * b for a, b in zip(vec1, vec2))
    magnitude1 = math.sqrt(sum(a * a for a in vec1))
    magnitude2 = math.sqrt(sum(b * b for b in vec2))
    if magnitude1 == 0 or magnitude2 == 0: return 0.0
    return dot_product / (magnitude1 * magnitude2)

# 辅助函数：模拟大模型的 Embedding 转化
def mock_get_embedding(sentence):
    # 真实场景下，你需要调用 OpenAI API 获取真实的 1536 维向量
    # 这里为了演示，我们伪造几个方向极其明确的 3 维向量
    if "苹果" in sentence or "好吃" in sentence: 
        return [0.9, 0.1, 0.1] # 代表“水果/食物”方向
    if "火箭" in sentence or "轨道" in sentence: 
        return [0.1, 0.9, 0.1] # 代表“航天/科技”方向
    return [0.5, 0.5, 0.5] # 兜底向量

def semantic_chunking(text: str, similarity_threshold: float = 0.5) -> list:
    """
    底层逻辑：计算相邻句子的数学夹角，发现语义“断崖式下跌”就切断。
    """
    # 1. 物理粉碎：先把文章切成最细的颗粒度 —— 句子
    sentences = re.split(r'(?<=[。！？])', text)
    sentences = [s.strip() for s in sentences if s.strip()]
    if not sentences: return []

    chunks = []
    current_chunk = [sentences[0]] # 先把第一句话放进篮子

    # 2. 遍历所有句子，对比它和上一句话的“语义距离”
    for i in range(1, len(sentences)):
        prev_sentence = sentences[i-1]
        curr_sentence = sentences[i]
        
        # 将句子变成向量
        vec_prev = mock_get_embedding(prev_sentence)
        vec_curr = mock_get_embedding(curr_sentence)
        
        # 计算相似度得分 (越接近 1 越相似)
        sim = cosine_similarity(vec_prev, vec_curr)
        
        # 3. 核心裁决！
        if sim >= similarity_threshold:
            # 相似度高，说明还在聊同一个话题，放进同一个篮子
            current_chunk.append(curr_sentence)
        else:
            # 相似度暴跌！说明话题变了（比如从吃苹果跳到了造火箭），在这里切断！
            chunks.append("".join(current_chunk))
            current_chunk = [curr_sentence] # 换个新篮子装新话题
            
    # 收尾工作
    if current_chunk:
        chunks.append("".join(current_chunk))
        
    return chunks

# --- 测试一下 ---
sample_text = "这个红富士苹果真好吃，又脆又甜。马斯克的星舰火箭昨天发射了，成功进入了预定轨道。"
# 我们设定相似度阈值为 0.5
result_chunks = semantic_chunking(sample_text, similarity_threshold=0.5)

for i, c in enumerate(result_chunks):
    print(f"话题块 {i+1}: {c}")
```

- **🟢 优点：** **理论上的完美解**。每一个 Chunk 都是一个极其完整的独立思想（Idea），检索出来的精确度奇高，几乎没有噪音。
- **🔴 缺点：** **太贵、太慢了！** 文本切分原本是一个本地的字符串处理过程，现在为了切分，你居然要调用昂贵的 Embedding 模型计算几万次相似度，时间成本和金钱成本直线上升。



##### 3. 向量化 (Embedding) 的数学本质

大模型看不懂汉字，它只懂多维空间里的坐标。

- **转换过程：** 当你把一段文字送入 Embedding 模型（如 `text-embedding-3-small`），经过 Transformer 的多层注意力机制计算后，模型会输出一个固定维度的浮点数数组。

- **维度 (Dimensions)：** 通常是 d = 768 或 d = 1536 维。这意味着每一段文字在计算机眼里，是 1536 维空间中的一个点。向量 
  $$
  v \in \mathbb{R}^d
  $$





#### 阶段二：向量数据库 (Vector DB) 的硬核索引

你以为向量数据库只是个 Excel 表格？其实它是一个极度复杂的空间检索引擎。如果是精确查找（暴力遍历匹配），数据量一大，算力直接崩溃。所以必须用**近似最近邻 (ANN, Approximate Nearest Neighbor)** 算法。

##### HNSW 算法 (Hierarchical Navigable Small World)

这是目前最主流的底层索引结构：

- 它在内存中构建了一个**多层级的图结构**。
- 最上层只有极少数的“高速公路”节点（长连接），越往下层节点越密集（短连接）。
- **查找逻辑：** 当你的问题向量进来时，系统先在最上层快速跳跃，找到大概的区域，然后逐层往下“降落”，最终在最底层找到距离最近的几个节点。这种结构把检索时间复杂度从 O(N) 直接降到了 O(log N)。



##### HNSW 深入详解 🎯

**核心参数**

| 参数 | 作用 | 推荐值 |
|------|------|-------|
| **m** | 每层连接数 | 8-64 |
| **ef_construction** | 构建时搜索范围 | 100-500 |
| **ef_search** | 搜索候选集大小 | 20-500 |

```python
# FAISS HNSW
index = faiss.IndexHNSWFlat(768, 32)
index.hnsw.efConstruction = 200
index.hnsw.efSearch = 64

# Milvus HNSW
index_params = {"index_type": "HNSW", "params": {"M": 32, "efConstruction": 200}}

# Qdrant HNSW
HnswConfigDiff(m=32, ef_construct=200)
```

**索引对比**：HNSW(高精度) vs IVF(大规模) vs PQ(超大规模压缩) vs Flat(小数据)

**内存估算**：100万条768维向量≈3.7GB

---

#### CRAG vs Self-RAG：RAG 自我修正策略 🎯

在 RAG 系统中，检索和生成都可能出错。CRAG 和 Self-RAG 是两种主流的**自我修正**策略。

##### 核心概念对比

```
┌─────────────────────────────────────────────────────────────────┐
│                    RAG 修正策略对比                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  【Self-RAG】（自我反思）                                        │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                                                         │   │
│  │  用户问题 ──→ 检索 ──→ 生成                              │   │
│  │                ↓         ↓                             │   │
│  │           评估检索   评估答案                            │   │
│  │                ↓         ↓                             │   │
│  │           是否相关？  是否完整？                         │   │
│  │                ↓         ↓                             │   │
│  │           反思 token → 决定是否重检索/改写               │   │
│  │                                                         │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  【CRAG】（轻量修正）                                           │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                                                         │   │
│  │  用户问题 ──→ 检索 ──→ 置信度判断                        │   │
│  │                         ↓                                │   │
│  │                    高/中/低置信度                        │   │
│  │                    ↓      ↓      ↓                      │   │
│  │                   直接  知识  外部  → 重新检索            │   │
│  │                   使用  精炼  搜索                        │   │
│  │                                                         │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

##### Self-RAG 详解

Self-RAG 由斯坦福大学提出，核心是让 LLM **自我评估**检索结果和生成质量。

```python
# ===== Self-RAG 实现 =====

class SelfRAG:
    """
    Self-RAG: Self-Reflective Retrieval-Augmented Generation

    核心思想：让 LLM 在生成过程中输出特殊 token 进行自我评估
    """

    def __init__(self, llm, retriever):
        self.llm = llm
        self.retriever = retriever

        # 评估提示模板
        self.retrieval_prompt = """给定用户问题，评估是否需要检索外部知识。

用户问题: {question}

评估标准:
- 如果问题需要最新信息或特定事实 → 需要检索
- 如果问题可以基于常识回答 → 不需要检索

输出格式:
[Retrieval: Yes/No]
"""

        self.is_relavent_prompt = """评估检索到的文档是否与问题相关。

问题: {question}
文档: {document}

评估标准:
- 文档包含回答问题所需信息 → Relevant
- 文档部分相关 → Partially Relevant
- 文档不相关 → Irrelevant

输出格式:
[Utility: 1-5]
"""

        self.is_supported_prompt = """评估答案是否被检索到的文档支持。

答案: {answer}
文档: {document}

评估标准:
- 答案的事实完全由文档支持 → Supported
- 答案包含文档未提及的信息 → Parially Supported
- 答案与文档矛盾 → Contradicted

输出格式:
[Supported: Yes/No/Parial]
"""

    def query(self, question: str, max_retries: int = 2) -> Dict:
        """
        Self-RAG 查询流程
        """
        attempts = 0
        best_response = None

        while attempts < max_retries:
            # Step 1: 判断是否需要检索
            need_retrieval = self._evaluate_retrieval_need(question)

            if need_retrieval:
                # Step 2: 检索文档
                docs = self.retriever.retrieve(question, top_k=5)
                contexts = [doc["content"] for doc in docs]
            else:
                contexts = []

            # Step 3: 生成答案
            answer = self._generate_with_context(question, contexts)

            # Step 4: 评估答案质量
            quality = self._evaluate_answer_quality(question, answer, contexts)

            if quality["is_good"]:
                best_response = {
                    "answer": answer,
                    "contexts": contexts,
                    "quality_score": quality["score"],
                    "retrieval_needed": need_retrieval,
                    "attempts": attempts + 1
                }
                break
            else:
                # Step 5: 改进重试
                attempts += 1
                if attempts < max_retries:
                    # 改写问题，重新检索
                    question = self._rewrite_question(question)

        return best_response or {"answer": "无法生成满意答案", "attempts": attempts}

    def _evaluate_retrieval_need(self, question: str) -> bool:
        """评估是否需要检索"""
        prompt = self.retrieval_prompt.format(question=question)
        response = self.llm.invoke(prompt).content

        return "Yes" in response

    def _evaluate_answer_quality(self, question: str, answer: str, contexts: List[str]) -> Dict:
        """评估答案质量"""
        if not contexts:
            # 没有上下文，给低分
            return {"is_good": False, "score": 0.0}

        context_text = "\n\n".join(contexts)

        # 评估相关性和支持度
        is_relevant = self._evaluate_relevance(question, context_text)
        is_supported = self._evaluate_support(answer, context_text)

        # 综合评分
        score = (is_relevant * 0.4 + is_supported * 0.6)

        return {
            "is_good": score >= 0.6,
            "score": score,
            "is_relevant": is_relevant,
            "is_supported": is_supported
        }

    def _evaluate_relevance(self, question: str, document: str) -> float:
        """评估文档相关性"""
        prompt = self.is_relavent_prompt.format(question=question, document=document)
        response = self.llm.invoke(prompt).content

        # 提取评分
        import re
        match = re.search(r'Utility:\s*(\d)', response)
        if match:
            return int(match.group(1)) / 5
        return 0.5

    def _evaluate_support(self, answer: str, document: str) -> float:
        """评估答案支持度"""
        prompt = self.is_supported_prompt.format(answer=answer, document=document)
        response = self.llm.invoke(prompt).content

        if "Supported: Yes" in response:
            return 1.0
        elif "Supported: Partial" in response:
            return 0.5
        else:
            return 0.0

    def _generate_with_context(self, question: str, contexts: List[str]) -> str:
        """使用上下文生成答案"""
        if contexts:
            context_text = "\n\n".join([f"文档{i+1}:\n{c}" for i, c in enumerate(contexts)])
            prompt = f"""基于以下文档回答问题。如果没有足够信息，说明无法回答。

文档:
{context_text}

问题: {question}

回答:"""
        else:
            prompt = f"问题: {question}\n\n回答:"

        return self.llm.invoke(prompt).content

    def _rewrite_question(self, question: str) -> str:
        """改写问题以改进检索"""
        prompt = f"""改写以下问题，使其更容易被检索到相关信息。

原问题: {question}

改写要求:
1. 提取核心概念
2. 使用更通用的表述
3. 保持原意

改写后:"""

        return self.llm.invoke(prompt).content
```

##### CRAG 详解

CRAG (Corrective RAG) 是一种轻量级的修正策略，核心是根据**置信度**决定下一步行动。

```python
# ===== CRAG 实现 =====

class CRAG:
    """
    CRAG: Corrective Retrieval-Augmented Generation

    核心思想：根据检索结果置信度，动态选择下一步行动
    """

    def __init__(self, llm, retriever):
        self.llm = llm
        self.retriever = retriever

        # 置信度阈值
        self.thresholds = {
            "high": 0.7,    # >0.7 直接使用
            "low": 0.3,    # <0.3 外部搜索
            # 0.3-0.7 之间：知识精炼
        }

    def query(self, question: str) -> Dict:
        """
        CRAG 查询流程
        """
        # Step 1: 检索
        docs = self.retriever.retrieve(question, top_k=10)
        contexts = [doc["content"] for doc in docs]
        scores = [doc["score"] for doc in docs]

        # Step 2: 计算置信度
        confidence = self._calculate_confidence(scores)

        # Step 3: 根据置信度选择行动
        action = self._decide_action(confidence)

        # Step 4: 执行行动
        result = self._execute_action(question, contexts, action, docs)

        return result

    def _calculate_confidence(self, scores: List[float]) -> float:
        """
        计算检索置信度
        """
        if not scores:
            return 0.0

        # Top-3 平均分
        top_scores = sorted(scores, reverse=True)[:3]
        avg_top3 = np.mean(top_scores)

        # 分数差距
        if len(scores) >= 2:
            score_gap = scores[0] - scores[1]
        else:
            score_gap = 0

        # 综合置信度
        confidence = avg_top3 * (1 + score_gap) / 2

        return min(confidence, 1.0)

    def _decide_action(self, confidence: float) -> str:
        """根据置信度决定行动"""
        if confidence >= self.thresholds["high"]:
            return "use_retrieved"
        elif confidence <= self.thresholds["low"]:
            return "web_search"
        else:
            return "knowledge_refine"

    def _execute_action(self, question: str, contexts: List[str], action: str, docs: List[Dict]) -> Dict:
        """执行修正行动"""
        if action == "use_retrieved":
            refined_context = contexts[:3]
            answer = self._generate_answer(question, refined_context)
            return {
                "answer": answer,
                "action": "直接使用检索结果",
                "confidence": "high",
                "contexts": refined_context
            }

        elif action == "knowledge_refine":
            refined_context = self._refine_knowledge(question, contexts, docs)
            answer = self._generate_answer(question, refined_context)
            return {
                "answer": answer,
                "action": "知识精炼后生成",
                "confidence": "medium",
                "contexts": refined_context
            }

        elif action == "web_search":
            web_results = self._web_search(question)
            combined_context = self._combine_with_web(contexts, web_results)
            answer = self._generate_answer(question, combined_context)
            return {
                "answer": answer,
                "action": "结合外部搜索",
                "confidence": "low",
                "contexts": combined_context
            }

    def _refine_knowledge(self, question: str, contexts: List[str], docs: List[Dict]) -> List[str]:
        """知识精炼"""
        relevant_docs = []
        for ctx, doc in zip(contexts, docs):
            is_relevant = self._check_relevance(question, ctx)
            if is_relevant:
                relevant_docs.append((ctx, doc.get("score", 0)))
            else:
                relevant_fragments = self._extract_relevant_parts(question, ctx)
                if relevant_fragments:
                    relevant_docs.append((relevant_fragments, doc.get("score", 0) * 0.5))

        relevant_docs.sort(key=lambda x: x[1], reverse=True)
        return [ctx for ctx, _ in relevant_docs[:3]]

    def _check_relevance(self, question: str, document: str) -> bool:
        """检查文档相关性"""
        prompt = f"""评估以下文档是否与问题相关。

问题: {question}
文档: {document}

回答"是"或"否":"""

        response = self.llm.invoke(prompt).content
        return "是" in response

    def _extract_relevant_parts(self, question: str, document: str) -> str:
        """从文档中提取相关片段"""
        prompt = f"""从以下文档中提取与问题相关的片段。

问题: {question}
文档: {document}

如果找到相关片段，返回该片段；如果没有，返回"无相关内容"。"""

        result = self.llm.invoke(prompt).content
        if "无相关内容" not in result:
            return result
        return ""

    def _web_search(self, question: str) -> List[str]:
        """外部搜索"""
        return ["从网络搜索获取的最新信息..."]

    def _combine_with_web(self, contexts: List[str], web_results: List[str]) -> List[str]:
        """合并本地检索和网络搜索结果"""
        return contexts[:2] + web_results[:2]

    def _generate_answer(self, question: str, contexts: List[str]) -> str:
        """生成答案"""
        if not contexts:
            return "未找到相关信息"

        context_text = "\n\n".join(contexts)
        prompt = f"""基于以下信息回答问题。

信息:
{context_text}

问题: {question}

回答:"""

        return self.llm.invoke(prompt).content
```

##### CRAG vs Self-RAG 对比

| 维度 | CRAG | Self-RAG |
|------|------|----------|
| **修正时机** | 检索后修正 | 生成时持续评估 |
| **修正粒度** | 文档级别 | Token 级别 |
| **计算成本** | 低（轻量级） | 高（多次 LLM 调用） |
| **实现复杂度** | 低 | 高 |
| **依赖模型** | 任意 LLM | 需要支持特殊 token |
| **修正能力** | 有限 | 强 |
| **适用场景** | 快速部署 | 高质量需求 |

---

#### Sentence Window Retrieval 策略 🎯

Sentence Window Retrieval 是一种**上下文感知**的分块和检索策略，核心思想是：检索时返回包含目标句子的完整上下文窗口。

##### 核心思想

```
┌─────────────────────────────────────────────────────────────────┐
│               Sentence Window Retrieval                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  【原始文档】                                                    │
│  "人工智能是计算机科学的一个分支，它试图全面了解智能的本质，│      │
│   并生产出一种新的能以人类智能相似的方式做出反应的智能机器。"    │
│                                                                 │
│  【分块策略】                                                   │
│  块1: "人工智能是计算机科学的一个分支，"                          │
│  块2: "它试图全面了解智能的本质，"                               │
│  块3: "并生产出一种新的能以人类智能相似的方式做出反应的智能机器。"  │
│                                                                 │
│  【检索+扩展】                                                  │
│  用户问题: "什么是人工智能？"                                    │
│                     ↓                                            │
│  检索到的块: 块1                                                │
│                     ↓                                            │
│  Window 扩展: 包含前后各3个句子                                   │
│                     ↓                                            │
│  最终上下文:                                                    │
│  "自然语言处理是人工智能的重要应用。"                             │
│  "人工智能是计算机科学的一个分支，"     ← 命中                    │
│  "它试图全面了解智能的本质，"           ← 扩展                    │
│  "并生产出一种新的能以人类智能相似的方式做出反应的智能机器。"     │
│  "该领域包括机器人、语言识别等领域。"                             │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

##### 实现代码

```python
# ===== Sentence Window Retrieval 实现 =====

class SentenceWindowRetriever:
    """
    句子窗口检索器
    """

    def __init__(self, embedding_model, window_size: int = 3):
        self.embedding_model = embedding_model
        self.window_size = window_size
        self.sentences = []
        self.windows = []
        self.embeddings = None

    def process_document(self, document: str) -> List[Dict]:
        """处理文档，生成句子和窗口"""
        # 句子分割
        sentences = self._split_into_sentences(document)

        # 生成窗口上下文
        windows = []
        for i, sentence in enumerate(sentences):
            start_idx = max(0, i - self.window_size)
            end_idx = min(len(sentences), i + self.window_size + 1)

            window_sentences = sentences[start_idx:end_idx]
            window_context = " ".join(window_sentences)

            windows.append({
                "sentence": sentence,
                "window_context": window_context,
                "position": i,
                "total_sentences": len(sentences)
            })

        # 编码
        self.sentences = sentences
        self.windows = windows
        self.embeddings = self.embedding_model.encode(
            sentences,
            normalize_embeddings=True
        )

        return windows

    def _split_into_sentences(self, text: str) -> List[str]:
        """分割句子"""
        try:
            import spacy
            nlp = spacy.load("zh_core_web_sm")
            doc = nlp(text)
            return [sent.text.strip() for sent in doc.sents if sent.text.strip()]
        except ImportError:
            import re
            return [s.strip() for s in re.split(r'[。！？\n]+', text) if s.strip()]

    def retrieve(self, query: str, top_k: int = 3) -> List[Dict]:
        """检索相关句子，返回扩展后的上下文"""
        query_embedding = self.embedding_model.encode([query], normalize_embeddings=True)
        scores = np.dot(self.embeddings, query_embedding.T).flatten()
        top_indices = np.argsort(scores)[::-1][:top_k]

        results = []
        for idx in top_indices:
            window = self.windows[idx]
            results.append({
                "sentence": window["sentence"],
                "window_context": window["window_context"],
                "score": float(scores[idx]),
                "position": window["position"]
            })

        return results


class AdaptiveSentenceWindowRetriever(SentenceWindowRetriever):
    """
    自适应句子窗口检索器
    根据句子长度和查询类型动态调整窗口大小
    """

    def __init__(self, embedding_model, base_window: int = 3, min_window: int = 1, max_window: int = 5):
        super().__init__(embedding_model, window_size=base_window)
        self.base_window = base_window
        self.min_window = min_window
        self.max_window = max_window

    def _calculate_adaptive_window(self, sentence_length: int, query_complexity: str) -> int:
        """计算自适应窗口大小"""
        window = self.base_window

        if sentence_length > 100:
            window += 1
        elif sentence_length < 30:
            window -= 1

        if query_complexity == "complex":
            window += 1
        elif query_complexity == "simple":
            window -= 1

        return max(self.min_window, min(self.max_window, window))

    def _estimate_query_complexity(self, query: str) -> str:
        """估计查询复杂度"""
        complexity_words = ["为什么", "如何", "分析", "比较", "解释"]
        question_words = ["什么", "谁", "哪里", "什么时候", "多少"]

        if any(w in query for w in complexity_words):
            return "complex"
        elif any(w in query for w in question_words):
            return "moderate"
        else:
            return "simple"

    def retrieve_adaptive(self, query: str, top_k: int = 3) -> List[Dict]:
        """自适应检索"""
        query_complexity = self._estimate_query_complexity(query)
        base_results = self.retrieve(query, top_k=top_k * 2)

        final_results = []
        for result in base_results:
            sentence_length = len(result["sentence"])
            adaptive_window = self._calculate_adaptive_window(sentence_length, query_complexity)

            position = result["position"]
            start_idx = max(0, position - adaptive_window)
            end_idx = min(len(self.sentences), position + adaptive_window + 1)
            adaptive_context = " ".join(self.sentences[start_idx:end_idx])

            final_results.append({
                **result,
                "adaptive_window": adaptive_window,
                "window_context": adaptive_context
            })

        final_results.sort(key=lambda x: x["score"], reverse=True)
        return final_results[:top_k]
```

##### Sentence Window vs 标准分块对比

| 维度 | Sentence Window | 标准固定分块 |
|------|----------------|-------------|
| **分块大小** | 句子级 | 固定字符数 |
| **上下文保留** | ✅ 完整（可配置） | ❌ 可能截断 |
| **检索精度** | ✅ 高（句子级别） | ⚠️ 中等 |
| **存储开销** | 略高 | 低 |
| **适用场景** | 需要精细检索 | 通用场景 |

##### 最佳实践配置

```python
# ===== Sentence Window 最佳实践配置 =====

WINDOW_CONFIGS = {
    "short": {
        "window_size": 2,
        "min_sentence_length": 20,
        "use_case": "简短问答"
    },
    "standard": {
        "window_size": 3,
        "min_sentence_length": 50,
        "use_case": "技术文档问答"
    },
    "long": {
        "window_size": 5,
        "min_sentence_length": 100,
        "use_case": "深度问答"
    },
    "critical": {
        "window_size": 7,
        "min_sentence_length": 30,
        "use_case": "医疗法律问答"
    }
}
```

##### 句子分割工具对比

| 工具 | 准确性 | 速度 | 中文支持 | 推荐场景 |
|------|--------|------|---------|---------|
| **spaCy** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ✅ | 生产环境 |
| **HanLP** | ⭐⭐⭐⭐⭐ | ⭐⭐⭐ | ✅ | 高准确性需求 |
| **jieba** | ⭐⭐⭐ | ⭐⭐⭐⭐⭐ | ✅ | 快速原型 |
| **nltk** | ⭐⭐⭐⭐ | ⭐⭐⭐⭐ | ❌ | 英文为主 |
| **正则表达式** | ⭐⭐ | ⭐⭐⭐⭐⭐ | ⚠️ | 简单场景 |

---

##### 文档向量化 (Embedding)的过程

```mermaid
flowchart LR
    A[知识,文档] --> B[通过代码]
    B --> C[chunk分块]
    C --> D[向量模型1]
    D --> E[向量]
    F[用户问题] --> D[向量模型1]
    C --> I[向量数据库]
    E --> I
    I --> J[返回对应的原始分块]
```

RAG中,文档分块后,一个文本块对应一个向量模型.  

```mermaid
flowchart LR
    A[需要向量化的文本] --> B[分词]
    
    %% 定义子图样式
    classDef subgraphStyle fill:#f0f8ff,stroke:#4169e1,stroke-width:2px
    
    subgraph 向量模型
        B --> C[token分块计算]
        C --> D[多个token合并为一个向量输出]
    end
    %% 给子图应用样式
    class 向量模型 subgraphStyle
    
    D --> E[文本块向量]
```

多个token合成一个向量输出.



------

#### 阶段三：检索 (Retrieval) 的数学公式

数据库怎么判断两段话“意思相近”？通常使用 **余弦相似度 (Cosine Similarity)** 或者 **内积 (Dot Product)**。

以余弦相似度为例，它计算的是两个向量在多维空间中的**夹角**，而不是它们之间的绝对直线距离（欧式距离 L2）。公式如下：
$$
\text{Cosine Similarity} = \frac{A \cdot B}{\|A\| \|B\|} = \frac{\sum_{i=1}^{n} A_i B_i}{\sqrt{\sum_{i=1}^{n} A_i^2} \sqrt{\sum_{i=1}^{n} B_i^2}}
$$


- A 是用户问题的向量，B 是数据库中某一个文本块的向量。
- n 就是维度（比如 1536）。
- 计算结果是一个 [-1, 1] 之间的值。值越接近 1，说明夹角越小，这两段话的语义越高度相关。
- 系统会计算所有节点，并按这个值从大到小排序，提取出 Top-K（比如前 5 个）。

------

#### 阶段四：生成 (Generation) 的控制参数

当拿到了 Top-K 的文档后，我们进入 LLM 生成阶段。在这个阶段，为了防止 AI 产生“幻觉”，必须在 API 层面锁死一些参数：

- **Temperature (温度) = 0 或 0.1：** 常规对话可能设为 0.7 让 AI 有创造力。但在 Naive RAG 中，必须设为接近 0。让模型进入“绝对确定性”的查词典模式，不允许发散思维。

- **Top-P (核采样) = 0.1：** 进一步限制 AI 生成下一个词时的概率分布，强制它只从最确定的几个词里选。

- **System Prompt 注入：**

  底层的 Prompt 通常会写得非常苛刻，例如：

  > "你是一个严格的 QA 机器。只允许使用 `<context>` 标签内的信息。如果在 `<context>` 中找不到答案，输出精确的字符串 'INFORMATION_NOT_FOUND'。禁止推理，禁止使用你的预训练知识。"

------

#### Naive RAG 的结构性绝症

当你把底层拆开，你就会明白为什么 Naive RAG 在生产环境中一定是不够用的：

1. **语义碰撞的局限：** 余弦相似度只能计算字面语义的距离。如果用户问“马化腾的公司”，而文档里只有“腾讯”，虽然它们有一定相似度，但如果没有在 Embedding 层面做过专门对齐，这段文档的相似度得分依然会被“公司有哪些”这种废话文档挤下去。
2. **Top-K 的噪音污染：** 就算你把 Top-K 设为 10，这 10 个 Chunk 塞进 Prompt 里，LLM 会遭遇**注意力涣散**。它很难从 10 个毫无关联的文本块里准确抓取唯一的真相。





### 2. 高级型 RAG (Advanced RAG) 🚀

为了弥补基础型的不足，高级型在“检索前”和“检索后”动了手术。

- **检索前 (Pre-Retrieval)：** 比如**查询扩展（Query Expansion）**，如果你搜“苹果”，它会自动帮你补全为“苹果公司财报分析”，让搜索更精准。
- **检索后 (Post-Retrieval)：** 核心是 **重排序 (Reranking)**。先粗选出 100 条，再用更精密的模型选出最相关的 3 条喂给 AI。

---

#### 2.1 负样本挖掘 (Negative Sample Mining) 🎯

负样本挖掘是提升 RAG 检索质量的核心技术之一，通过让模型学习区分"真正相关"与"看起来相关但实际不相关"的内容，显著提升检索精度。

##### 什么是负样本？

| 类型 | 定义 | 示例 |
|------|------|------|
| **正样本 (Positive)** | 与查询真正相关的文档 | 问"苹果公司财报"，返回苹果公司2024年财务报告 |
| **负样本 (Negative)** | 与查询不相关的文档 | 问"苹果公司财报"，返回水果苹果的营养成分文章 |
| **硬负样本 (Hard Negative)** | 看起来相关但实际不相关，最具训练价值 | 问"特斯拉自动驾驶"，返回特斯拉汽车销量报道 |

##### 为什么需要负样本挖掘？

1. **解决"语义幻觉"问题**：Embedding模型可能认为"苹果"和"苹果公司"高度相似，却匹配到水果相关内容
2. **提升排序能力**：让模型学会区分"还行"和"完美匹配"
3. **增强重排序模型**：为训练重排序模型提供高质量的训练数据
4. **减少Top-K噪音**：过滤掉"看起来相关但答非所问"的干扰文档

##### 负样本的类型与难度分级

```mermaid
graph LR
    A[查询: 特斯拉财报] --> B[Easy Negative<br/>明显不相关<br/>相似度<0.3]
    A --> C[Hard Negative<br/>看似相关<br/>相似度0.5-0.8]
    A --> D[Very Hard Negative<br/>几乎相关<br/>相似度0.8-0.95]

    B --> E[🎯 训练价值: 低]
    C --> F[🎯 训练价值: 高 ⭐]
    D --> G[🎯 训练价值: 中]
```

| 难度级别 | 相似度范围 | 特点 | 训练价值 |
|---------|-----------|------|---------|
| **Easy Negative** | < 0.3 | 明显不相关，如跨领域内容 | 低，模型很快学会排除 |
| **Hard Negative** | 0.5 ~ 0.8 | 语义模糊，关键词重叠但主题不同 | 高，最能提升模型区分能力 |
| **Very Hard Negative** | 0.8 ~ 0.95 | 几乎就是正确答案，只是细节不匹配 | 中，可能误导模型 |

##### 负样本挖掘方法

###### 方法一：基于相似度分布挖掘

```python
def mine_hard_negatives(query_embedding, all_embeddings, top_k=10, hard_range=(0.3, 0.8)):
    """
    基于Embedding相似度挖掘硬负样本

    Args:
        query_embedding: 查询的向量表示
        all_embeddings: 知识库中所有文档的向量
        top_k: 初始检索数量
        hard_range: 硬负样本的相似度范围
    """
    import numpy as np

    # 1. 先用向量检索召回top_k个候选
    similarities = cosine_similarity([query_embedding], all_embeddings)[0]
    top_indices = np.argsort(similarities)[-top_k:][::-1]

    hard_negatives = []
    for idx in top_indices:
        sim = similarities[idx]
        # 筛选出"看似相关但实际不相关"的硬负样本
        if hard_range[0] <= sim <= hard_range[1]:
            hard_negatives.append({
                'index': idx,
                'similarity': sim,
                'type': 'hard_negative'
            })

    return hard_negatives
```

###### 方法二：BM25 + Embedding 交叉挖掘

```python
def mine_with_bm25_and_embedding(query, documents, embedding_model):
    """
    结合BM25词匹配和语义向量，精确定位硬负样本
    """
    from rank_bm25 import BM25Okapi

    # 1. Tokenize文档
    tokenized_corpus = [doc.split() for doc in documents]
    bm25 = BM25Okapi(tokenized_corpus)

    # 2. BM25检索（关注词匹配）
    bm25_scores = bm25.get_scores(query.split())
    bm25_top = set(np.argsort(bm25_scores)[-20:][::-1])  # BM25认为相关的

    # 3. Embedding检索（关注语义）
    query_emb = embedding_model.embed_query(query)
    doc_embs = embedding_model.embed_documents(documents)
    emb_scores = cosine_similarity([query_emb], doc_embs)[0]
    emb_top = set(np.argsort(emb_scores)[-20:][::-1])  # 语义相关的

    # 4. 硬负样本 = BM25认为相关 但 Embedding认为不相关
    hard_negatives = []
    for idx in range(len(documents)):
        bm25_score = bm25_scores[idx]
        emb_score = emb_scores[idx]

        # 典型硬负样本：BM25高分 + Embedding中低分
        if bm25_score > 5 and 0.3 < emb_score < 0.6:
            hard_negatives.append({
                'index': idx,
                'bm25_score': bm25_score,
                'embedding_score': emb_score,
                'reason': 'BM25词匹配强但语义不匹配'
            })

    return hard_negatives
```

###### 方法三：基于LLM判断的智能挖掘

```python
def llm_based_negative_mining(query, candidate_docs, llm):
    """
    使用LLM判断文档是否真正相关，挖掘真正的负样本
    """
    prompt = """判断以下文档片段是否真正回答了用户问题。

用户问题: {query}

文档内容:
{doc_content}

判断标准：
- 回答"是"：文档包含直接回答问题的信息
- 回答"否"：文档包含相关关键词但不回答问题，或完全不相关

只输出一个字：是 或 否
"""

    negatives = []
    for i, doc in enumerate(candidate_docs):
        response = llm.invoke(prompt.format(
            query=query,
            doc_content=doc[:500]  # 只看前500字
        ))

        if "否" in response.content:
            negatives.append({
                'index': i,
                'doc_preview': doc[:200],
                'reason': 'LLM判断不直接回答问题'
            })

    return negatives
```

##### 负样本在RAG中的具体应用

###### 1. 训练更优的Embedding模型

```python
# 对比学习训练三元组 (Query, Positive, Negative)
def contrastive_training(query, positive_doc, negative_doc, embedding_model):
    """
    使用三元组损失训练Embedding
    """
    q_emb = embedding_model.embed_query(query)
    p_emb = embedding_model.embed_document(positive_doc)
    n_emb = embedding_model.embed_document(negative_doc)

    # 三元组损失：正样本距离要小，负样本距离要大
    pos_dist = cosine_distance(q_emb, p_emb)  # 越小越好
    neg_dist = cosine_distance(q_emb, n_emb)  # 越大越好

    # 损失 = max(0, pos_dist - neg_dist + margin)
    margin = 0.5
    loss = max(0, pos_dist - neg_dist + margin)

    return loss
```

###### 2. 构建高质量重排序训练集

```python
def build_reranker_training_data(queries, top_docs, hard_negatives):
    """
    为重排序模型构建训练数据

    训练数据格式: (query, doc, label)
    label: 1=相关, 0=不相关
    """
    training_data = []

    for query in queries:
        # 正样本：原始Top-K中真正相关的（需要人工标注或LLM判断）
        for doc in top_docs[query]['positives']:
            training_data.append({
                'query': query,
                'document': doc,
                'label': 1
            })

        # 负样本：硬负样本
        for doc in hard_negatives[query]:
            training_data.append({
                'query': query,
                'document': doc,
                'label': 0
            })

    return training_data
```

###### 3. 检索结果过滤

```python
def filter_retrieval_with_negatives(query, retrieved_docs, hard_negatives):
    """
    用负样本知识过滤低质量检索结果
    """
    filtered_docs = []

    for doc in retrieved_docs:
        is_negative = False

        # 检查是否匹配已知负样本模式
        for neg_pattern in hard_negatives:
            if is_semantically_similar(doc, neg_pattern):
                is_negative = True
                break

        if not is_negative:
            filtered_docs.append(doc)

    return filtered_docs
```

##### 负样本挖掘的最佳实践

| 原则 | 说明 | 示例 |
|------|------|------|
| **多样性优先** | 负样本应来自不同主题/领域 | 不要只用"水果苹果"做负样本，也要包含其他领域的 |
| **难度递进** | 训练时从Easy→Hard逐步提升 | 先用明显不相关的，再用硬负样本 |
| **比例平衡** | 正负样本比例建议 1:1 ~ 1:3 | 负样本过多会矫枉过正 |
| **动态更新** | 定期用用户反馈更新负样本库 | 将用户标记的bad case加入负样本池 |
| **领域适配** | 针对特定领域定制负样本策略 | 法律RAG需要更细粒度的负样本 |

##### 常见问题与解决

```python
# 问题1：负样本太简单，模型学不到东西
# 解决：使用Hard Negative，相似度控制在0.4-0.7区间

# 问题2：负样本太难，模型产生"对抗过度"
# 解决：混合Easy + Hard Negative，比例约1:1

# 问题3：负样本覆盖不足，边缘case漏掉
# 解决：多轮迭代挖掘，结合用户反馈持续扩充

# 问题4：硬负样本质量参差不齐
# 解决：用LLM二次验证，或人工审核关键case
```

##### 实战：完整的负样本挖掘流程

```python
def full_negative_mining_pipeline(queries, vectorstore, bm25_index, embedding_model, llm):
    """
    完整的负样本挖掘生产流程
    """
    all_negatives = {}

    for query in queries:
        negatives = []

        # Step 1: Embedding召回Top-50
        emb_results = vectorstore.similarity_search(query, k=50)

        # Step 2: BM25召回Top-50
        bm25_results = bm25_index.search(query, k=50)

        # Step 3: 找出"两边都中"但实际不相关的文档（硬负样本）
        emb_set = set([r['index'] for r in emb_results])
        bm25_set = set([r['index'] for r in bm25_results])

        # 交集 = BM25和Embedding都认为是"相关"的
        potential_hard = emb_set & bm25_set

        # Step 4: LLM验证这些候选中哪些是真正的负样本
        for idx in potential_hard:
            doc = get_doc_by_index(idx)

            # 用LLM判断是否真的回答了问题
            is_relevant = llm_judge(query, doc, llm)

            if not is_relevant:
                negatives.append({
                    'index': idx,
                    'doc': doc,
                    'type': 'hard_negative',
                    'emb_score': get_emb_score(idx),
                    'bm25_score': get_bm25_score(idx)
                })

        # Step 5: 补充Easy Negative（随机采样明显不相关的）
        all_indices = set(range(total_docs))
        easy_negatives = random.sample(
            list(all_indices - emb_set - bm25_set),
            k=min(10, len(all_indices - emb_set - bm25_set))
        )

        for idx in easy_negatives:
            negatives.append({
                'index': idx,
                'doc': get_doc_by_index(idx),
                'type': 'easy_negative'
            })

        all_negatives[query] = negatives

    return all_negatives
```

---

#### 2.2 Reciprocal Rank Fusion (RRF) 倒数排名融合 🎯

RRF 是一种简单而强大的多检索结果融合算法，通过综合多个检索系统的排名来提升整体召回质量。

##### 为什么需要 RRF？

单一检索方式往往存在局限性：

| 检索方式 | 优势 | 劣势 |
|---------|------|------|
| **向量检索 (Embedding)** | 语义理解强，支持同义词扩展 | 对专有名词、专业术语匹配较差 |
| **BM25 关键词检索** | 精确匹配关键词，解释性强 | 无法理解语义，忽略同义词 |
| **混合检索** | 兼顾语义和关键词 | 如何融合多个结果？ |

RRF 就是解决"如何融合"的答案。

##### RRF 算法原理

**核心公式：**
$$
\text{RRF\_score}(d) = \sum_{r \in R} \frac{1}{k + \text{rank}_r(d)}
$$

其中：
- $d$ 是文档
- $R$ 是所有检索系统的集合
- $\text{rank}_r(d)$ 是文档 $d$ 在检索系统 $r$ 中的排名
- $k$ 是常数参数（通常设为 60）

**简化理解：** 如果一个文档在多个检索系统中都排在前几名，它最终得分就高；如果只在某个系统中排名靠前，得分会被稀释。

##### RRF 的特性

| 特性 | 说明 |
|------|------|
| **无需训练** | 不需要学习权重，纯规则驱动 |
| **计算简单** | 只需排名信息，不需要原始分数 |
| **鲁棒性强** | 对单个检索系统的噪声不敏感 |
| **可扩展** | 可以轻松添加更多检索源 |

##### RRF 实现代码

```python
def reciprocal_rank_fusion(results_list: list, k: int = 60) -> list:
    """
    RRF 多检索融合算法

    Args:
        results_list: 多个检索系统的结果列表，每个元素是按相关性排序的文档ID列表
                     例如: [['doc1', 'doc2', 'doc3'], ['doc2', 'doc1', 'doc4']]
        k: RRF 公式中的常数参数，默认60

    Returns:
        按融合分数排序的文档列表
    """
    from collections import defaultdict

    # 1. 初始化每个文档的RRF得分
    doc_scores = defaultdict(float)

    # 2. 遍历每个检索系统的结果
    for results in results_list:
        for rank, doc_id in enumerate(results):
            # RRF 公式: 1 / (k + rank)
            # rank 从 0 开始，所以第1名 rank=0，第2名 rank=1，以此类推
            rrf_score = 1.0 / (k + rank + 1)  # +1 因为rank从0开始
            doc_scores[doc_id] += rrf_score

    # 3. 按RRF得分排序
    sorted_docs = sorted(doc_scores.items(), key=lambda x: x[1], reverse=True)

    return sorted_docs


# ===== 更完整的实现 =====
def advanced_rrf(vector_results: list, bm25_results: list, k: int = 60,
                  weights: tuple = None) -> list:
    """
    带权重的 RRF 融合

    Args:
        vector_results: 向量检索结果 [(doc_id, score), ...]
        bm25_results: BM25检索结果 [(doc_id, score), ...]
        k: RRF 常数
        weights: 各检索系统的权重 (w1, w2)，如 (0.7, 0.3)
    """
    from collections import defaultdict

    # 默认等权重
    if weights is None:
        weights = (1.0, 1.0)

    doc_scores = defaultdict(float)

    # 向量检索结果 - 按排名计分
    for rank, (doc_id, _) in enumerate(vector_results):
        doc_scores[doc_id] += weights[0] / (k + rank + 1)

    # BM25检索结果 - 按排名计分
    for rank, (doc_id, _) in enumerate(bm25_results):
        doc_scores[doc_id] += weights[1] / (k + rank + 1)

    # 按融合分数排序
    sorted_docs = sorted(doc_scores.items(), key=lambda x: x[1], reverse=True)

    return sorted_docs
```

##### 在 LangChain 中使用 RRF

```python
from langchain_community.retrievers import EnsembleRetriever
from langchain_community.vectorstores import Chroma
from langchain_community.retrievers import BM25Retriever
from langchain.text_splitter import RecursiveCharacterTextSplitter

# ===== 1. 准备检索器 =====

# 向量检索器
vectorstore = Chroma.from_documents(documents, embedding)
vector_retriever = vectorstore.as_retriever(search_kwargs={"k": 10})

# BM25检索器
text_splitter = RecursiveCharacterTextSplitter()
texts = text_splitter.split_documents(documents)
bm25_retriever = BM25Retriever.from_documents(texts)
bm25_retriever.k = 10  # 返回Top-10

# ===== 2. 使用 LangChain 内置的 Ensemble Retriever（RRF融合）=====
ensemble_retriever = EnsembleRetriever(
    retrievers=[vector_retriever, bm25_retriever],
    weights=[0.5, 0.5]  # 可选：设置各检索器的权重
)

# ===== 3. 查询 =====
# 底层自动使用 RRF 融合两个检索器的结果
results = ensemble_retriever.get_relevant_documents("用户查询")
```

##### RRF vs 其他融合方法

| 方法 | 公式 | 特点 |
|------|------|------|
| **RRF** | $\sum \frac{1}{k+rank}$ | 只需排名，简单高效 |
| **Score Average** | $\sum score_i / n$ | 需要归一化分数，受极端值影响 |
| **Borda Count** | $N - rank$ | 适合选举类场景 |
| **CombMNZ** | 分数之和 × 非零分数数量 | 强调多系统一致认同的文档 |

##### RRF 参数调优

```python
def test_rrf_k_values():
    """
    测试不同 k 值对 RRF 结果的影响
    """
    # 模拟两个检索系统的结果
    system_a = ['doc1', 'doc2', 'doc3', 'doc4', 'doc5']
    system_b = ['doc3', 'doc1', 'doc5', 'doc2', 'doc4']

    # k 值的影响：
    # - k 越小：高排名文档的优势越明显
    # - k 越大：排名差异的影响越小，更均衡

    print("k=1 时：")
    for k in [1, 10, 30, 60, 100]:
        result = reciprocal_rank_fusion([system_a, system_b], k=k)
        print(f"  k={k}: {result[:5]}")

    # 输出示例：
    # k=1 时：排名差异放大，高排名文档优势明显
    # k=60 时：相对均衡，60是个经验默认值
    # k=100 时：几乎变成简单的投票
```

##### 实际应用场景

```python
# ===== 场景1：语义+关键词融合 =====
def semantic_keyword_fusion(query: str):
    """
    结合语义理解和关键词匹配
    """
    # 语义检索（Embedding）
    semantic_results = vectorstore.similarity_search_with_score(query, k=20)

    # 关键词检索（BM25）
    bm25_results = bm25_index.search(query, k=20)

    # RRF融合
    fused_results = advanced_rrf(
        vector_results=[(doc.page_content, score) for doc, score in semantic_results],
        bm25_results=[(doc, score) for doc, score in bm25_results],
        k=60,
        weights=(0.6, 0.4)  # 给语义检索稍高的权重
    )

    return fused_results[:10]


# ===== 场景2：多知识库融合 =====
def multi_kb_fusion(query: str):
    """
    从多个知识库检索并融合
    """
    kb1_results = kb1_vectorstore.similarity_search(query, k=10)
    kb2_results = kb2_vectorstore.similarity_search(query, k=10)
    kb3_results = kb3_vectorstore.similarity_search(query, k=10)

    # 统一格式
    all_results = [
        [doc['id'] for doc in kb1_results],
        [doc['id'] for doc in kb2_results],
        [doc['id'] for doc in kb3_results],
    ]

    # RRF融合
    fused = reciprocal_rank_fusion(all_results, k=60)

    # 返回融合后的文档
    return get_documents_by_ids([doc_id for doc_id, _ in fused[:10]])
```

##### RRF 最佳实践

| 原则 | 说明 |
|------|------|
| **归一化输入** | 确保不同检索系统的结果格式一致 |
| **合理权重** | 根据业务场景调整不同检索源的权重 |
| **Top-K 选择** | 每个检索源返回足够多的结果（通常20-50），让RRF有足够信息 |
| **结果验证** | 融合后随机抽样验证，确保融合结果合理 |
| **k 值选择** | 默认60效果良好，可根据数据规模微调 |

---

#### 2.3 RAG 检索优化：嵌入模型选型 🎯

嵌入模型是 RAG 系统的核心，直接决定检索质量。本节介绍特别适合 RAG 检索任务的嵌入模型。

##### 为什么嵌入模型对 RAG 如此重要？

```
用户问题 ──[Embedding]──> 查询向量 ──[相似度搜索]──> 相关文档 ──> LLM 生成答案
                         ↑
                    嵌入模型决定
                    语义表达的准确性
```

**检索失败的常见原因：**
- 查询"苹果" → 可能匹配到水果而非公司
- 专业术语无法识别 → 找不到相关论文
- 长文档压缩后丢失关键信息

##### 嵌入模型核心评估指标

| 指标 | 说明 | RAG 场景重要性 |
|------|------|---------------|
| **MRR@K** | 平均倒数排名，衡量首位相关结果的位置 | ⭐⭐⭐⭐⭐ |
| **Recall@K** | 召回率，K个结果中包含相关文档的比例 | ⭐⭐⭐⭐⭐ |
| **NDCG@K** | 归一化折损累计增益，综合考虑排名和相关性 | ⭐⭐⭐⭐ |
| **Embedding 维度** | 向量维度，影响存储和计算效率 | ⭐⭐⭐ |
| **推理延迟** | 单次查询耗时，影响实时体验 | ⭐⭐⭐ |

##### 适合 RAG 的嵌入模型分类

###### 1. 通用领域嵌入模型

适合**没有特定领域知识**的通用场景。

| 模型 | 维度 | 特点 | 推荐场景 |
|------|------|------|---------|
| **text-embedding-3-large** (OpenAI) | 3072/2560/1024 | 性能最佳，支持维度缩减 | 通用场景，预算充足 |
| **text-embedding-3-small** (OpenAI) | 1536/256/1024 | 性价比高，体积小 | 成本敏感场景 |
| **embed-english-v3.0** (Cohere) | 1024 | 多语言支持好 | 多语言 RAG |
| **BGE-large-zh** (BAAI) | 1024 | 中文优化，开源免费 | 中文 RAG |
| **Jina Embeddings** | 1024 | 开源，中英双语 | 成本敏感 + 中英混合 |

```python
# ===== OpenAI Embedding 使用 =====
from openai import OpenAI

client = OpenAI()

def get_openai_embedding(text: str, model: str = "text-embedding-3-large"):
    """
    使用 OpenAI 嵌入模型
    """
    response = client.embeddings.create(
        input=text,
        model=model
    )
    return response.data[0].embedding

# text-embedding-3-large 支持维度缩减
# 从3072维压缩到256维，仍保持较好性能
def get_dimensionality_reduced_embedding(text: str, dimensions: int = 256):
    response = client.embeddings.create(
        input=text,
        model="text-embedding-3-large",
        dimensions=dimensions  # 主动指定输出维度
    )
    return response.data[0].embedding
```

```python
# ===== 开源嵌入模型使用 =====
from sentence_transformers import SentenceTransformer

# BAAI BGE-large（中文优化）
model = SentenceTransformer('BAAI/bge-large-zh-v1.5')

# 生成嵌入
documents = ["文档1内容", "文档2内容"]
query = "用户查询"

doc_embeddings = model.encode(documents)
query_embedding = model.encode(query)

# 计算相似度
from sklearn.metrics.pairwise import cosine_similarity
similarity = cosine_similarity([query_embedding], [doc_embeddings[0]])[0][0]
```

###### 2. 领域专用嵌入模型

适合**垂直领域**的 RAG 系统。

| 领域 | 推荐模型 | 说明 |
|------|---------|------|
| **金融/财报** | FinGPT/sentfin | 金融术语、财报结构理解 |
| **医疗/健康** | BiomedBERT, PubMedBERT | 医学术语、诊疗流程 |
| **法律** | LegalBERT | 法律条文、判例理解 |
| **代码** | codegeex, StarCoder | 代码语义、API理解 |
| **学术论文** | SciBERT, SPECTER | 学术术语、引用关系 |
| **中文优化** | TEXT2VEC-BGE, Chinese-RoBERTa | 中文语义、中华文化 |

```python
# ===== 医疗领域嵌入 =====
from transformers import AutoTokenizer, AutoModel

# PubMedBERT - 医学文献专用
model_name = "microsoft/BiomedNLP-PubMedBERT-base-uncased-abstract-fulltext"
tokenizer = AutoTokenizer.from_pretrained(model_name)
model = AutoModel.from_pretrained(model_name)

def embed_medical_text(text: str):
    """嵌入医疗相关文本"""
    inputs = tokenizer(text, return_tensors="pt", truncation=True, max_length=512)
    outputs = model(**inputs)
    # 使用 [CLS] token 的输出作为嵌入
    return outputs.last_hidden_state[:, 0, :].detach().numpy()


# 医疗 RAG 示例
medical_docs = [
    "患者出现发热、咳嗽症状，白细胞计数升高",
    "2型糖尿病的诊断标准包括空腹血糖≥7.0mmol/L",
    "阿司匹林用于预防心血管疾病的推荐剂量为75-100mg/天"
]

query = "糖尿病患者的血糖控制目标是多少？"
query_emb = embed_medical_text(query)
doc_embs = [embed_medical_text(doc) for doc in medical_docs]
```

```python
# ===== 法律领域嵌入 =====
# LegalBERT - 法律文书专用
model = SentenceTransformer('nlpaueb/legal-bert-base-uncased')

def embed_legal_text(text: str):
    return model.encode(text)

# 法律文档示例
legal_corpus = [
    "《中华人民共和国劳动合同法》第三十七条规定，劳动者提前三十日以书面形式通知用人单位，可以解除劳动合同。",
    "根据《民法典》第一千一百六十五条，行为人因过错侵害他人民事权益造成损害的，应当承担侵权责任。",
    "公司应当在成立后三十日内向登记机关申请设立登记。"
]

query = "员工主动辞职需要提前多久通知公司？"
```

###### 3. 重排序模型 (Cross-Encoder) 🎯

不同于向量检索（双塔模型），重排序模型需要**查询和文档同时输入**，计算更精确但更慢。

```
┌─────────────────────────────────────────────────────────────────┐
│                     检索流程对比                                   │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  【双塔模型 - Bi-Encoder】                                       │
│                                                                 │
│  查询 ──→ [Encoder] ──→ 向量                                      │
│                            ↓                                     │
│  文档 ──→ [Encoder] ──→ 向量 ──→ 相似度计算                       │
│                                                                 │
│  特点：预计算文档向量，检索快，但查询和文档分别编码                  │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  【Cross-Encoder】                                               │
│                                                                 │
│  [查询, 文档1] ──→ [Encoder] ──→ 分数1                          │
│  [查询, 文档2] ──→ [Encoder] ──→ 分数2                          │
│  [查询, 文档3] ──→ [Encoder] ──→ 分数3                          │
│  ...                                                            │
│                                                                 │
│  特点：查询和文档联合编码，能捕获更细粒度的交互                     │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

##### Cross-Encoder vs Bi-Encoder 对比

| 维度 | Bi-Encoder | Cross-Encoder |
|------|-----------|----------------|
| **编码方式** | 查询/文档独立编码 | 查询+文档联合编码 |
| **计算速度** | 快（可预计算） | 慢（需实时计算） |
| **检索精度** | 中等 | 高 |
| **适用场景** | 粗召回 | 精排序 |
| **典型延迟** | <100ms | 500-2000ms |

##### 主流 Cross-Encoder 模型

| 模型 | 特点 | 适用场景 | 开源 |
|------|------|---------|------|
| **bge-reranker-large** (BAAI) | 开源，中文优化，效果好 | 中文 RAG 精排 | ✅ |
| **bge-reranker-base** | 轻量版，速度快 | 资源受限场景 | ✅ |
| **Cohere Rerank** | 云服务，无需本地部署 | 快速集成 | ❌ |
| **OpenAI Rerank** | GPT 驱动，效果好 | 高质量需求 | ❌ |
| **ms-marco-MiniLM** | 微软官方，轻量 | 通用场景 | ✅ |
| **monobert** | 原始 BERT 重排序 | 研究场景 | ✅ |
| **mDeBERTa-v3-base** | 多语言支持 | 跨语言 RAG | ✅ |

```python
# ===== 两阶段检索 + 重排序 =====
from sentence_transformers import SentenceTransformer, CrossEncoder
from rank_bm25 import BM25Okapi
import numpy as np

class TwoStageRetriever:
    """
    第一阶段：向量检索（快速召回）
    第二阶段：重排序（精确排序）
    """

    def __init__(self, documents: list):
        self.documents = documents
        self.dimension = 1024

        # 第一阶段：向量检索模型（Bi-Encoder）
        self.bi_encoder = SentenceTransformer('BAAI/bge-large-zh-v1.5')

        # 第二阶段：重排序模型（Cross-Encoder）
        self.cross_encoder = CrossEncoder('BAAI/bge-reranker-large')

        # 预处理
        self.corpus_embeddings = self.bi_encoder.encode(
            documents,
            normalize_embeddings=True,
            show_progress_bar=True
        )

    def retrieve(self, query: str, top_k: int = 20, rerank_top_k: int = 5):
        """
        两阶段检索
        """
        # ===== 第一阶段：向量检索召回 Top-50 =====
        query_embedding = self.bi_encoder.encode(query, normalize_embeddings=True)
        similarities = np.dot(self.corpus_embeddings, query_embedding)

        # 召回 Top-K
        top_indices = np.argsort(similarities)[-top_k:][::-1]
        candidate_docs = [self.documents[i] for i in top_indices]

        # ===== 第二阶段：重排序 =====
        # 构建 (query, doc) 对
        pairs = [[query, doc] for doc in candidate_docs]

        # 计算相关性分数
        cross_scores = self.cross_encoder.predict(pairs)

        # 按分数排序
        reranked_indices = np.argsort(cross_scores)[::-1][:rerank_top_k]
        final_docs = [candidate_docs[i] for i in reranked_indices]

        return final_docs


# ===== Cross-Encoder 高级用法 =====

class AdvancedReranker:
    """
    高级重排序器：支持多种策略
    """

    def __init__(self):
        # 多个重排序模型（集成）
        self.rerankers = {
            "bge": CrossEncoder('BAAI/bge-reranker-large'),
            "cohere": None,  # 需要 Cohere API
        }

    def rerank_with_ensemble(
        self,
        query: str,
        candidates: List[str],
        strategy: str = "weighted"
    ) -> List[Dict]:
        """
        集成重排序：结合多个模型的结果

        策略：
        - weighted: 加权平均
        - reciprocal_rank: RRF 融合
        - max: 取最大值
        """
        all_scores = {}

        # 获取各模型分数
        for name, reranker in self.rerankers.items():
            if reranker is None:
                continue
            pairs = [[query, doc] for doc in candidates]
            scores = reranker.predict(pairs)
            all_scores[name] = scores

        # 融合分数
        final_scores = []
        for i in range(len(candidates)):
            if strategy == "weighted":
                # 加权平均（BGE 权重更高）
                score = 0.7 * all_scores["bge"][i] + 0.3 * all_scores.get("cohere", [0]*len(candidates))[i]
            elif strategy == "reciprocal_rank":
                # RRF 融合
                bge_rank = self._get_rank(all_scores["bge"], i)
                cohere_rank = self._get_rank(all_scores.get("cohere", [0]*len(candidates)), i)
                score = 1 / (60 + bge_rank) + 1 / (60 + cohere_rank)
            else:
                score = all_scores["bge"][i]

            final_scores.append(score)

        # 按最终分数排序
        results = [
            {"doc": doc, "score": score}
            for doc, score in zip(candidates, final_scores)
        ]
        return sorted(results, key=lambda x: x["score"], reverse=True)

    def _get_rank(self, scores: List[float], index: int) -> int:
        """获取元素在排序后的位置（从1开始）"""
        sorted_indices = np.argsort(scores)[::-1]
        rank = np.where(sorted_indices == index)[0][0] + 1
        return rank


# 使用示例
retriever = TwoStageRetriever(documents)
results = retriever.retrieve("糖尿病的诊断标准是什么？", top_k=50, rerank_top_k=5)
```

##### Cross-Encoder 训练与微调

```python
# ===== 微调 Cross-Encoder =====
"""
使用标注数据微调重排序模型
"""

from sentence_transformers import CrossEncoder, CrossEncoderTrainer, evaluation
from datasets import Dataset

# 准备训练数据
train_data = [
    {"query": "苹果公司CEO", "positive": "蒂姆·库克是苹果公司的CEO", "negative": "苹果是一种水果"},
    {"query": "如何申请年假", "positive": "年假申请需提前3天在OA系统提交", "negative": "年假是带薪假期"},
    # ... 更多训练样本
]

# 转换为训练格式
train_pairs = [[d["query"], d["positive"]] for d in train_data]
train_labels = [1] * len(train_data)  # 正样本 label=1

# 添加负样本
for d in train_data:
    train_pairs.append([d["query"], d["negative"]])
    train_labels.append(0)  # 负样本 label=0

# 创建数据集
train_dataset = Dataset.from_dict({
    "text-a": [p[0] for p in train_pairs],
    "text-b": [p[1] for p in train_pairs],
    "label": train_labels
})

# 初始化模型
model = CrossEncoder('BAAI/bge-reranker-base', max_length=512)

# 配置训练器
trainer = CrossEncoderTrainer(
    model=model,
    train_dataset=train_dataset,
    eval_dataset=eval_dataset,
    epochs=3,
    batch_size=16,
    warmup_steps=100
)

# 开始训练
trainer.train()

# 保存模型
model.save("models/my-reranker")
```

##### Cross-Encoder 部署优化

```python
# ===== 模型量化与加速 =====

class OptimizedCrossEncoder:
    """
    优化后的 Cross-Encoder 推理
    """

    def __init__(self, model_name: str):
        self.model = CrossEncoder(model_name)

        # 量化配置（INT8 量化，减小模型体积，加速推理）
        # 使用 ONNX Runtime 加速
        self.model.model.max_length = 512

    def batch_predict(self, pairs: List[Tuple[str, str]]) -> List[float]:
        """
        批量预测 - 比逐条预测更快
        """
        return self.model.predict(pairs, show_progress_bar=True)

    def cached_predict(self, query: str, docs: List[str]) -> List[float]:
        """
        带缓存的预测 - 避免重复计算
        """
        cache_key = hashlib.md5(f"{query}:{docs}".encode()).hexdigest()

        if hasattr(self, '_cache') and cache_key in self._cache:
            return self._cache[cache_key]

        pairs = [[query, doc] for doc in docs]
        scores = self.batch_predict(pairs)

        if not hasattr(self, '_cache'):
            self._cache = {}
        self._cache[cache_key] = scores

        return scores


# ===== ONNX 导出 =====
def export_to_onnx():
    """
    将模型导出为 ONNX 格式以加速推理
    """
    from optimum.onnxruntime import ORTModelForSequenceClassification

    model = ORTModelForSequenceClassification.from_pretrained(
        "BAAI/bge-reranker-base",
        export=True
    )
    model.save_pretrained("onnx_reranker")

    # 加载 ONNX 模型
    onnx_model = ORTModelForSequenceClassification.from_pretrained("onnx_reranker")
```

##### Cross-Encoder 使用最佳实践

| 建议 | 说明 |
|------|------|
| **召回阶段用 Bi-Encoder** | Cross-Encoder 太慢，不适合大规模检索 |
| **Top-K 建议 50-100** | 太多影响速度，太少可能遗漏相关文档 |
| **批处理预测** | 一次性预测所有候选对，比循环调用快 |
| **缓存热查询** | 相同查询的文档更新时复用部分结果 |
| **模型微调** | 用领域数据微调可显著提升效果 |
| **集成多个模型** | 多模型融合比单一模型更鲁棒 |

---

#### 2.4 SPLADE：Sparse Embedding（稀疏嵌入）🎯

SPLADE (Sparse Lexical and Dense Retrieval with Expansion) 是一种介于**传统 BM25** 和**稠密向量嵌入**之间的检索方法。

##### Dense vs Sparse vs BM25 对比

```
┌─────────────────────────────────────────────────────────────────┐
│                      检索方法对比                                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  【Dense (稠密向量)】                                            │
│  · 所有维度都是实数                                             │
│  · 语义相似度高                                                 │
│  · 例: [0.123, -0.456, 0.789, ...]  (1024维)                   │
│                                                                 │
│  【Sparse (稀疏向量)】                                           │
│  · 大部分维度为0，只有少数关键词有值                              │
│  · 结合词匹配和语义扩展                                          │
│  · 例: {"苹果": 0.8, "公司": 0.6, "CEO": 0.9, ...} (词袋)     │
│                                                                 │
│  【BM25】                                                       │
│  · 纯词匹配，无语义理解                                          │
│  · 精确关键词命中                                                │
│  · 例: TF-IDF 分数                                              │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

##### 为什么需要 Sparse Embedding？

| 方法 | 优点 | 缺点 |
|------|------|------|
| **BM25** | 精确匹配、可解释、无需训练 | 无法理解语义、同义词 |
| **Dense Embedding** | 语义理解、同义词泛化 | 难以精确匹配、部署成本高 |
| **SPLADE** | 两者兼顾：词匹配 + 语义扩展 | 稀疏向量存储稍大 |

##### SPLADE 核心原理

```python
# ===== SPLADE 核心原理 =====

class SPLADE:
    """
    SPLADE: Sparse Lexical and Dense Retrieval with Expansion

    核心思想：使用 BERT 输出预测每个词的重要性，生成稀疏向量
    """

    def __init__(self, model_name: str = "naver/splade-v3"):
        from transformers import AutoModelForMaskedLM, AutoTokenizer
        import torch

        self.model = AutoModelForMaskedLM.from_pretrained(model_name)
        self.tokenizer = AutoTokenizer.from_pretrained(model_name)
        self.device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        self.model.to(self.device)

    def encode(self, text: str) -> Dict[str, float]:
        """
        将文本编码为稀疏向量

        返回: {token: weight, ...}
        例如: {"苹果": 0.8, "公司": 0.6, "apple": 0.7, ...}
        """
        import torch.nn.functional as F

        # Tokenize
        inputs = self.tokenizer(
            text,
            return_tensors="pt",
            truncation=True,
            max_length=512
        ).to(self.device)

        # 前向传播
        with torch.no_grad():
            outputs = self.model(**inputs)
            logits = outputs.logits  # [batch, seq_len, vocab_size]

        # 获取每个位置的 log probabilities
        probs = F.softmax(logits, dim=-1)

        # 计算每个词的权重（使用 ReLU 激活 + L1 正则化）
        # SPLADE 使用 max(0, log(1 + prob)) 作为权重
        weights = torch.log(1 + torch.relu(probs))

        # 取最大值池化（跨所有位置）
        sparse_weights = weights.max(dim=1)[0].squeeze()

        # 只保留非零权重
        top_weights, top_indices = torch.topk(sparse_weights, k=min(100, sparse_weights.size(-1)))

        # 转换为 token → weight 字典
        tokens = self.tokenizer.convert_ids_to_tokens(top_indices.cpu())

        sparse_vector = {
            token: float(weight)
            for token, weight in zip(tokens, top_weights.cpu())
            if weight > 0  # 只保留正权重
        }

        return sparse_vector


    def compute_similarity(self, query_sparse: Dict[str, float],
                          doc_sparse: Dict[str, float]) -> float:
        """
        计算稀疏向量之间的相似度（使用点积）
        """
        # 找共同词汇
        common_terms = set(query_sparse.keys()) & set(doc_sparse.keys())

        if not common_terms:
            return 0.0

        # 加权点积
        similarity = sum(query_sparse[t] * doc_sparse[t] for t in common_terms)

        return similarity
```

##### 使用官方 SPLADE 库

```python
# ===== 使用 splade 官方库 =====

# 安装: pip install splade

from splade import load_pretrained_model
from scipy.sparse import csr_matrix
import numpy as np

class SPLADERetriever:
    """
    SPLADE 检索器
    """

    def __init__(self, model_name: str = "naver/splade-v3"):
        # 加载预训练模型
        self.model, self.tokenizer = load_pretrained_model(model_name)
        self.model.to("cuda" if torch.cuda.is_available() else "cpu")

    def encode_text(self, text: str) -> Dict[str, float]:
        """
        编码单个文本
        """
        # 使用模型的 get_dense_weight 方法
        dict_rep = self.model.get_dense_weight(text, self.tokenizer)

        # dict_rep 包含 sparse 和 dense 表示
        sparse_dict = dict_rep["sparse"]  # Dict[str, float]

        return sparse_dict

    def encode_corpus(self, texts: List[str], batch_size: int = 32) -> List[Dict]:
        """
        批量编码语料库
        """
        from tqdm import tqdm

        sparse_vectors = []

        for i in tqdm(range(0, len(texts), batch_size)):
            batch = texts[i:i+batch_size]
            batch_reps = self.model.get_dense_weight(batch, self.tokenizer)
            sparse_vectors.extend(batch_reps["sparse"])

        return sparse_vectors

    def retrieve(self, query: str, corpus: List[str],
                 sparse_corpus: List[Dict] = None, top_k: int = 10) -> List[Dict]:
        """
        检索相关文档
        """
        # 1. 编码查询
        query_sparse = self.encode_text(query)

        # 2. 如果语料库未编码，先编码
        if sparse_corpus is None:
            sparse_corpus = self.encode_corpus(corpus)

        # 3. 计算相似度
        scores = []
        for i, doc_sparse in enumerate(sparse_corpus):
            sim = self.compute_similarity(query_sparse, doc_sparse)
            scores.append((i, sim, corpus[i]))

        # 4. 排序返回 Top-K
        scores.sort(key=lambda x: x[1], reverse=True)

        return [
            {"index": idx, "score": score, "doc": doc}
            for idx, score, doc in scores[:top_k]
        ]


# ===== 与向量检索结合 =====

class HybridSPLADERetriever:
    """
    混合检索：SPLADE + Dense Embedding
    """

    def __init__(self):
        # SPLADE 模型
        self.splade = SPLADERetriever()

        # Dense 模型
        self.bi_encoder = SentenceTransformer('BAAI/bge-large-zh-v1.5')

    def hybrid_retrieve(
        self,
        query: str,
        corpus: List[str],
        dense_weights: float = 0.5,
        sparse_weights: float = 0.5,
        top_k: int = 10
    ) -> List[Dict]:
        """
        混合检索
        """
        # Dense 检索
        query_dense = self.bi_encoder.encode(query)
        corpus_embeddings = self.bi_encoder.encode(corpus)

        dense_scores = np.dot(corpus_embeddings, query_dense)

        # SPLADE 检索
        query_sparse = self.splade.encode_text(query)
        sparse_corpus = self.splade.encode_corpus(corpus)
        sparse_scores = [
            self.splade.compute_similarity(query_sparse, doc_sparse)
            for doc_sparse in sparse_corpus
        ]

        # 归一化
        dense_scores_norm = (dense_scores - dense_scores.min()) / (dense_scores.max() - dense_scores.min() + 1e-8)
        sparse_scores_norm = (np.array(sparse_scores) - np.min(sparse_scores)) / (np.max(sparse_scores) - np.min(sparse_scores) + 1e-8)

        # 加权融合
        final_scores = dense_weights * dense_scores_norm + sparse_weights * sparse_scores_norm

        # 排序
        top_indices = np.argsort(final_scores)[::-1][:top_k]

        return [
            {"index": idx, "score": final_scores[idx], "doc": corpus[idx]}
            for idx in top_indices
        ]
```

##### BM25 vs SPLADE vs Dense 对比

| 维度 | BM25 | SPLADE | Dense (BGE) |
|------|------|--------|-------------|
| **表示方式** | TF-IDF 稀疏 | Learned 稀疏 | 稠密向量 |
| **语义理解** | ❌ 无 | ✅ 有限 | ✅ 强 |
| **精确匹配** | ✅ 强 | ✅ 强 | ❌ 弱 |
| **同义词处理** | ❌ 无 | ✅ 部分 | ✅ 强 |
| **扩展能力** | ❌ 无 | ✅ 自动扩展 | ✅ 强 |
| **可解释性** | ✅ 高 | ⚠️ 中 | ❌ 低 |
| **计算速度** | 快 | 中等 | 快（预计算） |
| **存储大小** | 小 | 中 | 大 |

##### 向量相似度计算方法 🎯

向量相似度是 RAG 检索的核心，决定了如何衡量查询和文档的"相关性"。

###### 四种主流相似度度量

```
┌─────────────────────────────────────────────────────────────────┐
│                    向量相似度度量方法                               │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  1. 余弦相似度 (Cosine Similarity)                             │
│     ┌─────────────────────────────────────────┐                │
│     │  cos(θ) = (A · B) / (||A|| × ||B||)   │                │
│     │                                         │                │
│     │  • 值域: [-1, 1]                       │                │
│     │  • 衡量方向，不关注 magnitude           │                │
│     │  • ⭐ 归一化后等价于点积                │                │
│     └─────────────────────────────────────────┘                │
│                                                                 │
│  2. 点积 (Dot Product / Inner Product)                          │
│     ┌─────────────────────────────────────────┐                │
│     │  A · B = Σ(Aᵢ × Bᵢ)                    │                │
│     │                                         │                │
│     │  • 值域: [-∞, +∞]                      │                │
│     │  • 同时考虑方向和 magnitude             │                │
│     │  • 归一化后等价于余弦相似度             │                │
│     └─────────────────────────────────────────┘                │
│                                                                 │
│  3. 欧氏距离 (L2 Distance)                                     │
│     ┌─────────────────────────────────────────┐                │
│     │  d(A,B) = √(Σ(Aᵢ - Bᵢ)²)              │                │
│     │                                         │                │
│     │  • 值域: [0, +∞]                       │                │
│     │  • 衡量绝对距离                         │                │
│     │  • 距离越小越相似                       │                │
│     └─────────────────────────────────────────┘                │
│                                                                 │
│  4. L1 距离 (Manhattan / City-block)                           │
│     ┌─────────────────────────────────────────┐                │
│     │  d(A,B) = Σ|Aᵢ - Bᵢ|                   │                │
│     │                                         │                │
│     │  • 值域: [0, +∞]                       │                │
│     │  • 对异常值更鲁棒                       │                │
│     └─────────────────────────────────────────┘                │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

###### 归一化后的最优选择：点积 ≈ 余弦

```python
import numpy as np

def compare_similarity_methods():
    """
    对比四种相似度度量（关键结论：归一化后点积=余弦）
    """

    # 示例向量
    vec_a = np.array([0.5, 0.5, 0.7, 0.2])
    vec_b = np.array([0.4, 0.6, 0.6, 0.3])

    # 1. 余弦相似度
    cosine_sim = np.dot(vec_a, vec_b) / (np.linalg.norm(vec_a) * np.linalg.norm(vec_b))

    # 2. 点积
    dot_product = np.dot(vec_a, vec_b)

    # 3. L2 距离（转换为相似度）
    l2_dist = np.linalg.norm(vec_a - vec_b)
    l2_sim = 1 / (1 + l2_dist)  # 距离转相似度

    print(f"余弦相似度: {cosine_sim:.4f}")
    print(f"点积:       {dot_product:.4f}")
    print(f"L2相似度:   {l2_sim:.4f}")

    # ===== 关键演示：归一化 =====
    print("\n--- 归一化后 ---")

    # L2 归一化
    vec_a_norm = vec_a / np.linalg.norm(vec_a)
    vec_b_norm = vec_b / np.linalg.norm(vec_b)

    cosine_after = np.dot(vec_a_norm, vec_b_norm)  # 手动计算
    dot_after = np.dot(vec_a_norm, vec_b_norm)

    # 使用库函数验证
    from sklearn.metrics.pairwise import cosine_similarity
    cosine_lib = cosine_similarity([vec_a_norm], [vec_b_norm])[0][0]

    print(f"归一化后余弦相似度: {cosine_after:.4f}")
    print(f"归一化后点积:       {dot_after:.4f}")
    print(f"库函数验证:         {cosine_lib:.4f}")

    # 结论：归一化后，点积 == 余弦相似度
    assert np.isclose(cosine_after, dot_after), "归一化后应该相等！"
    print("\n✅ 结论：向量归一化后，点积等价于余弦相似度")
```

###### 何时用哪种度量？

| 场景 | 推荐方法 | 原因 |
|------|---------|------|
| **向量已归一化** | 点积 ⭐ | 最快，无需额外计算 |
| **向量未归一化** | 余弦相似度 | 保证可比性 |
| **需要距离度量** | L2 距离 | 直观理解 |
| **文本嵌入检索** | 点积/余弦 | 行业标准 |
| **推荐系统** | 余弦相似度 | 偏好方向匹配 |
| **人脸识别** | 余弦相似度 | 对光照鲁棒 |

###### 最佳实践：归一化 + 点积

```python
# ===== 推荐配置 =====

class OptimizedRetriever:
    """
    优化的检索器：归一化 + 点积
    """

    def __init__(self, embedding_model):
        self.embedding_model = embedding_model

    def encode(self, texts: List[str], normalize: bool = True) -> np.ndarray:
        """
        编码并归一化

        关键：encode 时就归一化，后续检索直接用点积
        """
        embeddings = self.embedding_model.encode(texts)

        if normalize:
            # L2 归一化：每个向量的模长变为 1
            embeddings = embeddings / np.linalg.norm(embeddings, axis=1, keepdims=True)

        return embeddings

    def retrieve(self, query: str, corpus_embeddings: np.ndarray, top_k: int = 10):
        """
        检索：直接用点积（归一化后最快）
        """
        # 查询编码（已归一化）
        query_embedding = self.encode([query])

        # 点积 = 余弦相似度（因为都归一化了）
        # 比 cosine_similarity() 快 2-3 倍
        scores = np.dot(corpus_embeddings, query_embedding.T).flatten()

        # Top-K
        top_indices = np.argsort(scores)[::-1][:top_k]

        return [
            {"index": int(idx), "score": float(scores[idx])}
            for idx in top_indices
        ]


# ===== 为什么不直接用点积？=====
"""
⚠️ 警告：如果向量未归一化，盲目使用点积会导致问题

问题示例：
  向量 A = [100, 0, 0]
  向量 B = [1, 0.9, 0.9]
  向量 C = [0.9, 0.9, 0.8]

直觉上：A 和 C 应该更相似（都是"1"附近的数）
但点积结果：
  A · B = 100  （最大！）
  A · C = 90   （第二大）

这是因为 A 的 magnitude 太大，掩盖了真正的语义相似度！

解决方案：
  1. 编码时归一化
  2. 使用余弦相似度
"""
```

###### 常见误区

| 误区 | 真相 |
|------|------|
| "点积永远最快" | ❌ 未归一化时，点积会偏向长向量 |
| "余弦一定比点积准" | ❌ 归一化后两者等价 |
| "L2 距离最直观" | ⚠️ 高维空间中，距离 vs 相似度的关系不直观 |
| "归一化会丢失信息" | ❌ 归一化只改变 magnitude，保留方向信息 |

###### FAISS 中的相似度选择

```python
from faiss import index_factory
import numpy as np

# FAISS 中不同索引对应的相似度度量
INDEX_CONFIGS = {
    # Inner Product（点积）- 需要归一化
    "IP": {
        "description": "点积，适合归一化向量",
        "requires_normalization": True,
        "use_case": "文本嵌入检索（最常用）"
    },

    # L2 Distance（欧氏距离）
    "L2": {
        "description": "欧氏距离，适合图像/音频",
        "requires_normalization": False,
        "use_case": "人脸识别、图像检索"
    },

    # Angular（余弦相似度）
    "Angular": {
        "description": "余弦相似度，自动归一化",
        "requires_normalization": False,
        "use_case": "通用场景"
    }
}

# 创建索引
def create_faiss_index(embeddings: np.ndarray, metric: str = "ip"):
    """
    创建 FAISS 索引

    Args:
        embeddings: 嵌入向量，shape (N, D)
        metric: "ip"=点积, "l2"=欧氏距离
    """
    dimension = embeddings.shape[1]

    if metric == "ip":
        # 点积索引（推荐，已归一化向量）
        index = faiss.IndexFlatIP(dimension)
    elif metric == "l2":
        # L2 距离索引
        index = faiss.IndexFlatL2(dimension)
    else:
        raise ValueError(f"Unknown metric: {metric}")

    # 归一化（如果用点积）
    if metric == "ip":
        norms = np.linalg.norm(embeddings, axis=1, keepdims=True)
        embeddings = embeddings / (norms + 1e-8)

    index.add(embeddings)
    return index
```

##### SPLADE 适用场景

| 场景 | 推荐使用 SPLADE？ | 理由 |
|------|------------------|------|
| **法律/医疗文档** | ✅ 强烈推荐 | 精确术语匹配 + 语义理解 |
| **代码搜索** | ✅ 推荐 | 精确函数/变量名匹配 |
| **混合问答系统** | ✅ 推荐 | 兼顾关键词和语义 |
| **通用知识库** | ⚠️ 可选 | 纯语义检索可能更简单 |
| **长文档检索** | ⚠️ 效果可能下降 | SPLADE 对长文本有截断 |

##### SPLADE 最佳实践

```python
# ===== SPLADE + BM25 + Dense 三路融合 =====

class ThreeWayFusionRetriever:
    """
    三路检索融合：BM25 + SPLADE + Dense
    """

    def __init__(self, corpus: List[str]):
        self.corpus = corpus

        # 1. BM25
        from rank_bm25 import BM25Okapi
        self.tokenized_corpus = [doc.split() for doc in corpus]
        self.bm25 = BM25Okapi(self.tokenized_corpus)

        # 2. SPLADE
        self.splade = SPLADERetriever()
        self.sparse_corpus = self.splade.encode_corpus(corpus)

        # 3. Dense
        self.bi_encoder = SentenceTransformer('BAAI/bge-large-zh-v1.5')
        self.dense_corpus = self.bi_encoder.encode(corpus, normalize_embeddings=True)

    def retrieve(
        self,
        query: str,
        bm25_weight: float = 0.2,
        splade_weight: float = 0.3,
        dense_weight: float = 0.5,
        top_k: int = 10
    ) -> List[Dict]:
        """
        三路融合检索
        """
        # 1. BM25 分数
        bm25_scores = self.bm25.get_scores(query.split())

        # 2. SPLADE 分数
        query_sparse = self.splade.encode_text(query)
        splade_scores = [
            self.splade.compute_similarity(query_sparse, doc_sparse)
            for doc_sparse in self.sparse_corpus
        ]

        # 3. Dense 分数
        query_dense = self.bi_encoder.encode(query, normalize_embeddings=True)
        dense_scores = np.dot(self.dense_corpus, query_dense)

        # 归一化
        def normalize(x):
            if np.max(x) - np.min(x) == 0:
                return np.zeros_like(x)
            return (x - np.min(x)) / (np.max(x) - np.min(x))

        bm25_norm = normalize(bm25_scores)
        splade_norm = normalize(np.array(splade_scores))
        dense_norm = normalize(dense_scores)

        # 加权融合
        final_scores = (
            bm25_weight * bm25_norm +
            splade_weight * splade_norm +
            dense_weight * dense_norm
        )

        # RRF 融合（备选）
        # final_scores = self._rrf_fusion([bm25_norm, splade_norm, dense_norm])

        # 排序
        top_indices = np.argsort(final_scores)[::-1][:top_k]

        return [
            {
                "index": idx,
                "score": final_scores[idx],
                "doc": self.corpus[idx],
                "bm25_score": bm25_norm[idx],
                "splade_score": splade_norm[idx],
                "dense_score": dense_norm[idx]
            }
            for idx in top_indices
        ]

    def _rrf_fusion(self, score_lists: List[np.ndarray], k: int = 60) -> np.ndarray:
        """
        RRF 融合
        """
        from collections import defaultdict

        doc_scores = defaultdict(float)

        for scores in score_lists:
            sorted_indices = np.argsort(scores)[::-1]
            for rank, idx in enumerate(sorted_indices):
                doc_scores[idx] += 1.0 / (k + rank + 1)

        result = np.zeros(len(self.corpus))
        for idx, score in doc_scores.items():
            result[idx] = score

        return result
```

---

##### 模型选型决策树

```
RAG 嵌入模型选型
│
├── 是否有预算限制？
│   ├── 是 → 选择开源模型
│   │         ├── 中文为主 → BGE-large-zh
│   │         └── 英文为主 → sentence-transformers/all-MiniLM-L6-v2
│   │
│   └── 否 → 选择商业模型
│             ├── OpenAI text-embedding-3-large
│             └── Cohere embed-english-v3.0
│
├── 是否是垂直领域？
│   ├── 是 → 使用领域专用模型
│   │         ├── 医疗 → PubMedBERT
│   │         ├── 法律 → LegalBERT
│   │         └── 代码 → CodeBERT
│   │
│   └── 否 → 使用通用模型
│
└── 是否需要多语言支持？
    ├── 是 → BGE-MM(多语言版) 或 Cohere
    └── 否 → 选择单语言优化模型
```

##### 嵌入模型性能对比

| 模型 | MTEB 榜单排名 | 维度 | 推理速度 | 开源 | 推荐度 |
|------|--------------|------|---------|------|--------|
| **BGE-large-zh** | 中文 SOTA | 1024 | 中等 | ✅ | ⭐⭐⭐⭐⭐ |
| **text-embedding-3-large** | 通用领先 | 3072 | 快（云） | ❌ | ⭐⭐⭐⭐⭐ |
| **BGE-M3** | 多语言 SOTA | 1024 | 中等 | ✅ | ⭐⭐⭐⭐ |
| **E5-Mistral-7B** | 小模型领先 | 1024 | 较慢 | ✅ | ⭐⭐⭐⭐ |
| **GTE-large** | 中文良好 | 1024 | 快 | ✅ | ⭐⭐⭐⭐ |
| **BAAI/bge-small** | 轻量首选 | 512 | 快 | ✅ | ⭐⭐⭐ |

> **MTEB**: Massive Text Embedding Benchmark，嵌入模型综合评测基准

##### 实际项目中的模型选择建议

```python
# ===== 项目级配置 =====
EMBEDDING_MODELS = {
    # 生产环境推荐
    "production": {
        "openai": {
            "model": "text-embedding-3-large",
            "dimensions": 256,  # 根据实际需求调整
            "batch_size": 100
        },
        "open_source": {
            "model": "BAAI/bge-large-zh-v1.5",
            "dimension": 1024,
            "max_seq_length": 512
        }
    },

    # 开发测试推荐
    "development": {
        "openai": {
            "model": "text-embedding-3-small",
            "dimensions": 1536
        },
        "open_source": {
            "model": "sentence-transformers/all-MiniLM-L6-v2",
            "dimension": 384,
            "max_seq_length": 256
        }
    }
}


# ===== 向量维度选择指南 =====
def choose_embedding_dimension(task_type: str) -> int:
    """
    根据任务类型选择嵌入维度
    """
    dimension_guide = {
        "语义搜索": 768,      # 需要丰富语义表达
        "问答系统": 512,      # 平衡精度和效率
        "文档聚类": 256,      # 效率优先
        "代码检索": 1024,     # 需要精确语义
        "多语言": 768,        # 需要跨语言对齐
    }
    return dimension_guide.get(task_type, 512)
```

---

#### 2.4 GraphRAG：基于知识图谱的增强检索 🎯

GraphRAG 是 Microsoft 提出的一种高级 RAG 架构，通过引入**知识图谱 (Knowledge Graph)** 来解决传统 RAG 在处理**全局性问题**时的局限性。

##### 传统 RAG 的局限性

| 问题 | 说明 | 示例 |
|------|------|------|
| **全局性问题** | 用户问"公司的核心竞争力是什么"，无法从单篇文档回答 | 需要综合多篇文档的理解 |
| **关系推理** | 无法理解实体间的复杂关系 | "哪些供应商同时服务于A公司和B公司" |
| **语义碎片** | 相关信息分散在多处，关键词检索难以召回 | 财报中的供应链信息分散 |

##### GraphRAG 核心思想

```
传统 RAG：用户查询 → 向量检索 → 返回文档片段

GraphRAG：用户查询 → 知识图谱定位 → 社区摘要 → 根因分析 → 完整回答
```

**两层检索架构：**
1. **Local Search（本地搜索）**：从实体节点出发，检索相关邻居节点和文档
2. **Global Search（全局搜索）**：在社区级别进行推理，回答"总体性问题"

##### 知识图谱构建

```python
# ===== 知识图谱构建 =====
import networkx as nx
from typing import List, Dict, Tuple

class KnowledgeGraphBuilder:
    """
    从文档中构建知识图谱
    """

    def __init__(self):
        self.graph = nx.MultiDiGraph()
        self.entity_embeddings = {}

    def extract_entities(self, text: str, llm) -> List[Dict]:
        """
        使用 LLM 提取实体和关系
        """
        prompt = """从以下文本中提取实体和它们之间的关系。

文本：{text}

请以 JSON 格式返回：
{{
    "entities": [
        {{"name": "实体名", "type": "实体类型(PERSON/ORG/LOC等)", "description": "描述"}}
    ],
    "relations": [
        {{"source": "实体A", "target": "实体B", "relation": "关系类型", "description": "关系描述"}}
    ]
}}
"""
        response = llm.invoke(prompt.format(text=text))
        return json.loads(response.content)

    def build_graph(self, documents: List[str], llm):
        """
        从文档集合构建知识图谱
        """
        for doc in tqdm(documents):
            result = self.extract_entities(doc, llm)

            # 添加实体节点
            for entity in result['entities']:
                self.graph.add_node(
                    entity['name'],
                    type=entity['type'],
                    description=entity['description']
                )

            # 添加关系边
            for relation in result['relations']:
                self.graph.add_edge(
                    relation['source'],
                    relation['target'],
                    relation_type=relation['relation'],
                    description=relation['description']
                )

        return self.graph

    def get_community_summary(self, community_id: int) -> str:
        """
        获取社区的摘要信息
        """
        community_nodes = self.communities[community_id]
        subgraph = self.graph.subgraph(community_nodes)
        return self.summarize_subgraph(subgraph)


# ===== 实体识别示例 =====
ENTITIES_EXAMPLE = """
实体：
- 苹果公司 (ORG) - 美国科技公司，主营iPhone、Mac电脑
- 特斯拉 (ORG) - 美国电动汽车制造商
- 马斯克 (PERSON) - 特斯拉CEO，同时是苹果联合创始人（已故）

关系：
- 苹果公司 - 生产 - iPhone
- 特斯拉 - 竞争对手 - 苹果公司
- 马斯克 - 联合创始人 - 苹果公司
"""
```

##### GraphRAG 检索流程

```python
# ===== GraphRAG 检索实现 =====
class GraphRAGRetriever:
    """
    GraphRAG 检索器
    """

    def __init__(self, kg_builder: KnowledgeGraphBuilder, vectorstore):
        self.kg = kg_builder
        self.vectorstore = vectorstore

        # 使用 Louvain 算法进行社区检测
        self.communities = self.detect_communities()
        self.community_summaries = self.generate_community_summaries()

    def detect_communities(self) -> Dict:
        """
        社区检测 - 使用 Louvain 算法
        """
        # 转为无向图用于社区检测
        undirected = self.kg.graph.to_undirected()

        # Louvain 社区检测
        from community import community_louvain
        partition = community_louvain.best_partition(undirected)

        # 按社区ID分组
        communities = {}
        for node, comm_id in partition.items():
            if comm_id not in communities:
                communities[comm_id] = []
            communities[comm_id].append(node)

        return communities

    def local_search(self, query: str, top_k: int = 5) -> List[str]:
        """
        本地搜索：从相关实体出发检索
        """
        # 1. 在向量库中检索相关文档
        doc_results = self.vectorstore.similarity_search(query, k=top_k*2)

        # 2. 从文档中提取提到的实体
        entities_in_docs = self.extract_entities_from_docs(doc_results)

        # 3. 在知识图谱中扩展：获取实体的邻居
        expanded_nodes = set(entities_in_docs)
        for entity in entities_in_docs:
            neighbors = list(self.kg.graph.neighbors(entity))
            expanded_nodes.update(neighbors[:5])  # 每个实体取Top-5邻居

        # 4. 获取扩展后的相关文档
        expanded_docs = self.vectorstore.similarity_search(
            " ".join(expanded_nodes),
            k=top_k
        )

        return expanded_docs

    def global_search(self, query: str) -> str:
        """
        全局搜索：在社区级别进行推理
        """
        # 1. 根据查询意图，识别涉及哪些社区
        query_entities = self.kg_builder.extract_entities(query, self.llm)['entities']
        query_entity_names = [e['name'] for e in query_entities]

        # 2. 找到包含这些实体的社区
        relevant_communities = []
        for comm_id, nodes in self.communities.items():
            if any(entity in nodes for entity in query_entity_names):
                relevant_communities.append(comm_id)

        # 3. 汇总相关社区的摘要
        community_contexts = []
        for comm_id in relevant_communities[:5]:  # 取Top-5社区
            summary = self.community_summaries.get(comm_id, "")
            community_contexts.append(summary)

        # 4. 用 LLM 综合回答
        prompt = f"""基于以下社区摘要信息，回答用户问题。

社区摘要：
{chr(10).join(community_contexts)}

用户问题：{query}

请综合所有信息，给出完整回答。
"""
        return self.llm.invoke(prompt)

    def hybrid_search(self, query: str) -> Dict:
        """
        混合搜索：结合本地和全局搜索
        """
        # 判断问题类型
        is_global = self.is_global_question(query)

        if is_global:
            # 全局性问题：使用社区摘要
            answer = self.global_search(query)
            source = "community_summaries"
        else:
            # 本地性问题：使用实体检索
            docs = self.local_search(query)
            answer = self.augment_with_docs(query, docs)
            source = "local_documents"

        return {
            "answer": answer,
            "source": source,
            "method": "graphrag"
        }
```

##### GraphRAG vs 传统 RAG

| 维度 | 传统 RAG | GraphRAG |
|------|---------|----------|
| **检索粒度** | 文档块 (Chunk) | 实体 + 关系 + 社区 |
| **全局理解** | ❌ 弱 | ✅ 强 |
| **关系推理** | ❌ 不支持 | ✅ 支持复杂推理 |
| **问答类型** | 事实性问题 | 事实性 + 分析性 + 总结性问题 |
| **构建成本** | 低 | 高（需要知识图谱） |
| **适用场景** | 简单问答 | 复杂分析、企业知识库 |

##### GraphRAG 最佳实践

| 建议 | 说明 |
|------|------|
| **实体提取质量** | 使用 GPT-4 等强模型提取实体，减少噪声 |
| **社区划分粒度** | 社区太大 → 摘要冗余；社区太小 → 上下文碎片化 |
| **混合使用** | 简单问题用传统 RAG，复杂问题用 GraphRAG |
| **定期更新** | 知识图谱需要随文档更新而重建 |
| **评估指标** | 使用 RAGAS 的 Comprehensiveness、Faithfulness 评估 |

---

#### 2.5 私有知识 + 公开知识：混合查询架构 🎯

在实际应用中，RAG 系统往往需要同时查询**私有知识库**（内部文档）和**公开知识**（维基百科、网络搜索）。本节介绍如何构建混合查询架构。

##### 为什么需要混合查询？

| 查询类型 | 示例 | 需要的知识源 |
|---------|------|------------|
| 私有问题 | "我们公司的年假政策是什么？" | 内部文档 |
| 公开问题 | "量子计算的基本原理是什么？" | 公开知识 |
| 混合问题 | "竞争对手X的AI战略对比我们的有什么优势？" | 内部财报 + 公开新闻 |

##### 混合查询架构

```
用户查询
    │
    ├── 分析意图 ──→ 是否需要公开知识？
    │                    │
    │                    ├── 是
    │                    │   ├── 网络搜索（SerpAPI/ DuckDuckGo）
    │                    │   ├── Wikipedia 查询
    │                    │   └── 代码库搜索（GitHub）
    │                    │
    │                    └── 否
    │                        └── 仅查询私有知识库
    │
    └── 融合结果
        │
        ├── RRF 融合（如 RRF 章节所述）
        ├── LLM 判断优先级
        └── 去重 + 排重
```

##### 实现代码

```python
# ===== 混合知识查询系统 =====
from typing import List, Dict, Optional, Tuple
import asyncio

class HybridKnowledgeRetriever:
    """
    混合知识检索器：私有知识 + 公开知识
    """

    def __init__(
        self,
        private_vectorstore,
        public_vectorstores: Dict[str, any]
    ):
        self.private_db = private_vectorstore
        self.public_dbs = public_vectorstores  # {"wiki": wiki_db, "web": web_db, ...}

        # 意图分类器
        self.intent_classifier = self.load_intent_classifier()

    def classify_intent(self, query: str) -> Dict[str, float]:
        """
        分类查询意图，返回需要查询的知识源及其置信度
        """
        prompt = """分析以下查询，判断需要查询哪些知识源。

查询：{query}

知识源类型：
- private: 仅需要内部私有知识（公司文档、内部数据）
- public: 需要公开知识（网络、百科、新闻）
- mixed: 同时需要私有和公开知识

请返回 JSON：
{{"private": 0-1分数, "public": 0-1分数, "mixed": 0-1分数, "reasoning": "推理过程"}}
"""
        response = self.llm.invoke(prompt.format(query=query))
        return json.loads(response.content)

    async def query_private_knowledge(self, query: str, top_k: int = 5) -> List[Dict]:
        """
        查询私有知识库
        """
        docs = self.private_db.similarity_search_with_score(query, k=top_k)

        return [
            {
                "content": doc.page_content,
                "source": "private",
                "source_name": doc.metadata.get("source", "unknown"),
                "score": score,
                "metadata": doc.metadata
            }
            for doc, score in docs
        ]

    async def query_public_knowledge(self, query: str, top_k: int = 5) -> List[Dict]:
        """
        查询公开知识源
        """
        results = []

        # 并发查询多个公开知识源
        tasks = [
            self.query_wikipedia(query, top_k),
            self.query_web_search(query, top_k),
            self.query_github(query, top_k)
        ]

        all_results = await asyncio.gather(*tasks, return_exceptions=True)

        for source_results in all_results:
            if isinstance(source_results, list):
                results.extend(source_results)

        # 按相关性排序
        results.sort(key=lambda x: x.get("score", 0), reverse=True)

        return results[:top_k]

    async def query_wikipedia(self, query: str, top_k: int) -> List[Dict]:
        """
        查询 Wikipedia
        """
        try:
            import wikipedia

            # 搜索相关页面
            search_results = wikipedia.search(query, results=top_k)

            results = []
            for title in search_results:
                try:
                    page = wikipedia.page(title)
                    results.append({
                        "content": page.content[:1000],  # 限制长度
                        "source": "wikipedia",
                        "source_name": title,
                        "url": page.url,
                        "score": 1.0  # Wikipedia 不提供相关性分数
                    })
                except:
                    continue

            return results
        except Exception as e:
            return []

    async def query_web_search(self, query: str, top_k: int) -> List[Dict]:
        """
        网络搜索（使用 SerpAPI 或 DuckDuckGo）
        """
        try:
            # 方法1：使用 SerpAPI
            from serpapi import H夏日安

            params = {
                "q": query,
                "api_key": os.getenv("SERPAPI_KEY"),
                "num": top_k
            }
            results = client.search(params)

            return [
                {
                    "content": f"{r.get('title', '')}: {r.get('snippet', '')}",
                    "source": "web",
                    "source_name": r.get('title', ''),
                    "url": r.get('link', ''),
                    "score": r.get('rank', 0)
                }
                for r in results.get('organic_results', [])[:top_k]
            ]

        except Exception as e:
            # 方法2：使用 DuckDuckGo（免费但较慢）
            try:
                from duckduckgo_search import DDGS

                with DDGS() as ddgs:
                    results = list(ddgs.text(query, max_results=top_k))

                return [
                    {
                        "content": f"{r.get('title', '')}: {r.get('body', '')}",
                        "source": "web",
                        "source_name": r.get('title', ''),
                        "url": r.get('href', ''),
                        "score": top_k - i  # 简单排序
                    }
                    for i, r in enumerate(results)
                ]
            except:
                return []

    async def query_github(self, query: str, top_k: int) -> List[Dict]:
        """
        查询 GitHub（代码相关问题）
        """
        if not self.contains_code_intent(query):
            return []

        try:
            from github import Github

            g = Github(os.getenv("GITHUB_TOKEN"))
            results = g.search_code(query, per_page=top_k)

            return [
                {
                    "content": f"File: {r.path}\n{r.text_matches[0]['fragment'] if r.text_matches else 'No preview'}",
                    "source": "github",
                    "source_name": f"{r.repository.full_name}/{r.path}",
                    "url": r.html_url,
                    "score": 1.0
                }
                for r in results[:top_k]
            ]
        except:
            return []

    def fuse_results(
        self,
        private_results: List[Dict],
        public_results: List[Dict],
        weights: Dict[str, float] = None
    ) -> List[Dict]:
        """
        融合私有和公开知识的结果
        """
        if weights is None:
            weights = {"private": 0.6, "public": 0.4}

        # 合并所有结果
        all_results = private_results + public_results

        # 去重（基于内容相似度）
        deduplicated = self.deduplicate(all_results)

        # 调整分数（考虑来源权重）
        for r in deduplicated:
            source_weight = weights.get(r["source"], 0.5)
            r["final_score"] = r.get("score", 1.0) * source_weight

        # 按最终分数排序
        deduplicated.sort(key=lambda x: x["final_score"], reverse=True)

        return deduplicated

    def deduplicate(self, results: List[Dict], threshold: float = 0.85) -> List[Dict]:
        """
        基于相似度去重
        """
        if not results:
            return []

        unique_results = [results[0]]

        for result in results[1:]:
            is_duplicate = False

            for unique in unique_results:
                similarity = self.calculate_similarity(
                    result["content"],
                    unique["content"]
                )

                if similarity > threshold:
                    # 保留分数更高的
                    if result.get("score", 0) > unique.get("score", 0):
                        unique_results.remove(unique)
                        unique_results.append(result)
                    is_duplicate = True
                    break

            if not is_duplicate:
                unique_results.append(result)

        return unique_results

    async def retrieve(self, query: str, top_k: int = 5) -> Dict:
        """
        主检索方法
        """
        # 1. 意图分类
        intent = self.classify_intent(query)

        # 2. 根据意图决定查询范围
        private_score = intent.get("private", 0)
        public_score = intent.get("public", 0)

        tasks = []
        need_private = private_score > 0.3
        need_public = public_score > 0.3

        # 3. 并发查询
        if need_private:
            tasks.append(("private", self.query_private_knowledge(query, top_k)))

        if need_public:
            tasks.append(("public", self.query_public_knowledge(query, top_k)))

        # 执行查询
        results_dict = {}
        if tasks:
            task_names, task_coros = zip(*tasks)
            results_list = await asyncio.gather(*task_coros)

            for name, results in zip(task_names, results_list):
                results_dict[name] = results

        # 4. 融合结果
        private_results = results_dict.get("private", [])
        public_results = results_dict.get("public", [])

        fused = self.fuse_results(private_results, public_results)

        return {
            "query": query,
            "intent": intent,
            "results": fused[:top_k],
            "sources": {
                "private_count": len(private_results),
                "public_count": len(public_results)
            }
        }
```

##### 提示词模板

```python
HYBRID_CONTEXT_PROMPT = """你是一个AI助手，可以同时使用内部私有知识和公开信息来回答问题。

检索到的上下文：

【私有知识】
{private_context}

【公开知识】
{public_context}

用户问题：{question}

回答要求：
1. 优先使用内部私有知识回答
2. 如需补充公开信息，请明确标注来源
3. 如信息冲突，优先信任内部知识，但说明差异
4. 如果无法确定答案，明确说明
"""

def build_hybrid_prompt(
    question: str,
    private_docs: List[Dict],
    public_docs: List[Dict]
) -> str:
    """
    构建混合知识的提示词
    """
    private_context = "\n\n".join([
        f"[{i+1}] {doc['content']} (来源: {doc.get('source_name', '内部')})"
        for i, doc in enumerate(private_docs)
    ]) if private_docs else "无相关内部信息"

    public_context = "\n\n".join([
        f"[{i+1}] {doc['content']}\n来源: {doc.get('source_name', '公开')} - {doc.get('url', '')}"
        for i, doc in enumerate(public_docs)
    ]) if public_docs else "无相关公开信息"

    return HYBRID_CONTEXT_PROMPT.format(
        question=question,
        private_context=private_context,
        public_context=public_context
    )
```

##### 公开知识源集成

| 知识源 | API/工具 | 适用场景 |
|-------|---------|---------|
| Wikipedia | `wikipedia` (Python) | 概念解释、历史事件 |
| 网络搜索 | SerpAPI / DuckDuckGo | 最新新闻、产品评测 |
| GitHub | PyGithub | 代码片段、API示例 |
| ArXiv | arxiv-api | 学术论文、科研成果 |
| PubMed | Biopython | 医学文献 |
| LinkedIn | LinkedIn API | 公司/人物信息 |

---

#### 2.6 HyDE（Hypothetical Document Embeddings）🎯

HyDE 是一种**查询增强**技术，通过让 LLM 先生成"假设性答案文档"，再用这个文档去检索，从而提升检索质量。

##### HyDE 工作原理

```
传统检索：
用户查询 → 直接检索 → 可能因表达差异而失败

HyDE 检索：
用户查询 → LLM生成假设答案 → 用假设答案检索 → 匹配真实文档
```

**核心洞察**：用户的问题和知识库中的答案可能用不同的表达方式。HyDE 通过"生成假设答案"来弥合这种表达差异。

##### 为什么 HyDE 能提升检索质量？

| 问题 | 传统检索 | HyDE |
|------|---------|------|
| **表达差异** | 查询"如何减肥" vs 文档"热量缺口理论" | 假设答案会提到"控制热量摄入"，匹配更准 |
| **专业术语** | 用户不会用专业术语 | LLM 生成时会使用专业表述 |
| **问题类型** | "为什么..."类型问题 | 生成假设解释，自动扩展关键词 |
| **语义覆盖** | 仅依赖原始查询 | 生成内容提供更丰富的语义上下文 |

##### HyDE 实现代码

```python
# ===== HyDE 核心实现 =====
from typing import List, Dict, Optional

class HyDERetriever:
    """
    HyDE 检索器
    """

    def __init__(self, vectorstore, embedding_model, llm):
        self.vectorstore = vectorstore
        self.embedding_model = embedding_model
        self.llm = llm

    def generate_hypothetical_document(self, query: str) -> str:
        """
        使用 LLM 生成假设性答案文档
        """
        prompt = """你是一个知识库中的文档。请根据用户问题，生成一段假设性的回答。

这个回答应该：
1. 使用专业的技术语言
2. 包含可能被索引的关键词
3. 回答问题的核心内容
4. 长度适中（100-300字）

用户问题：{query}

假设性回答（作为文档）：
"""
        response = self.llm.invoke(prompt.format(query=query))
        return response.content

    def retrieve_with_hyde(self, query: str, top_k: int = 5) -> List[Dict]:
        """
        使用 HyDE 进行检索
        """
        # Step 1: 生成假设性文档
        hypothetical_doc = self.generate_hypothetical_document(query)

        # Step 2: 用假设性文档进行检索
        results = self.vectorstore.similarity_search_with_score(
            hypothetical_doc,
            k=top_k
        )

        return [
            {
                "doc": doc.page_content,
                "hyde_doc": hypothetical_doc,  # 保留 HyDE 生成的文档
                "score": score,
                "metadata": doc.metadata
            }
            for doc, score in results
        ]


# ===== 完整的 HyDE 检索流程 =====
class CompleteHyDEPipeline:
    """
    完整的 HyDE 管道
    """

    def __init__(self, vectorstore, embedding_model, llm):
        self.vectorstore = vectorstore
        self.embedding_model = embedding_model
        self.llm = llm
        self.hyde_retriever = HyDERetriever(vectorstore, embedding_model, llm)

    def retrieve(self, query: str, use_hyde: bool = True, top_k: int = 5) -> Dict:
        """
        检索主函数

        Args:
            query: 用户查询
            use_hyde: 是否使用 HyDE
            top_k: 返回结果数量
        """
        if use_hyde:
            # HyDE 检索
            hyde_results = self.hyde_retriever.retrieve_with_hyde(query, top_k)

            # 同时进行普通检索作为对比
            normal_results = self.vectorstore.similarity_search_with_score(
                query, k=top_k
            )

            return {
                "hyde_results": hyde_results,
                "normal_results": normal_results,
                "hyde_doc": hyde_results[0]["hyde_doc"] if hyde_results else None,
                "best_results": self.select_best_results(hyde_results, normal_results)
            }
        else:
            # 普通检索
            results = self.vectorstore.similarity_search_with_score(query, k=top_k)
            return {"hyde_results": [], "normal_results": results, "best_results": results}

    def select_best_results(
        self,
        hyde_results: List[Dict],
        normal_results: List[Dict],
        strategy: str = "hybrid"
    ) -> List[Dict]:
        """
        选择最佳结果

        策略：
        - hyde_only: 只用 HyDE 结果
        - normal_only: 只用普通结果
        - hybrid: 混合（RRF 融合）
        """
        if strategy == "hyde_only":
            return hyde_results

        if strategy == "normal_only":
            return normal_results

        # Hybrid: RRF 融合
        return self.rrf_fusion(hyde_results, normal_results)

    def rrf_fusion(
        self,
        hyde_results: List[Dict],
        normal_results: List[Dict],
        k: int = 60
    ) -> List[Dict]:
        """
        RRF 融合 HyDE 和普通检索结果
        """
        from collections import defaultdict

        doc_scores = defaultdict(float)

        # HyDE 结果
        for rank, result in enumerate(hyde_results):
            doc_id = result["doc"][:100]  # 用文档前100字符作为ID
            doc_scores[doc_id] += 1.0 / (k + rank + 1)

        # 普通结果
        for rank, (doc, score) in enumerate(normal_results):
            doc_id = doc.page_content[:100]
            doc_scores[doc_id] += 1.0 / (k + rank + 1)

        # 排序
        fused = sorted(doc_scores.items(), key=lambda x: x[1], reverse=True)

        # 返回完整结果
        doc_map = {r["doc"][:100]: r for r in hyde_results}
        doc_map.update({doc.page_content[:100]: {"doc": doc.page_content, "score": score}
                       for doc, score in normal_results})

        return [doc_map[doc_id] for doc_id, _ in fused]
```

##### HyDE 提示词模板

```python
# ===== HyDE 生成提示词变体 =====

# 变体1：详细解释型
HYDE_PROMPT_DETAILED = """你是一个权威的知识库文档。请针对用户问题，撰写一段详细的假设性回答。

要求：
- 使用专业、准确的语言
- 包含问题的核心答案
- 可能包含相关的背景知识
- 长度：200-400字

用户问题：{query}

假设性回答："""

# 变体2：简洁问答型
HYDE_PROMPT_CONCISE = """用3-5句话回答以下问题。

要求：
- 直接回答问题
- 使用专业术语
- 包含关键信息点

问题：{query}

回答："""

# 变体3：文档格式型
HYDE_PROMPT_DOCUMENT = """作为一篇知识库文章，请用以下结构回答：

# 问题核心
（一句话概括）

# 详细说明
（2-3段详细解释）

# 关键要点
（3-5个要点列表）

# 相关概念
（1-2个相关但不同的概念）

问题：{query}

文章内容："""
```

##### HyDE 适用场景与局限

| 适合 HyDE | 不适合 HyDE |
|----------|-------------|
| ✅ 概念解释类问题 | ❌ 需要精确数值的问题 |
| ✅ "为什么"类型问题 | ❌ 实体识别问题（人名、地点） |
| ✅ 开放性分析问题 | ❌ 需要最新数据的问题 |
| ✅ 跨领域综合问题 | ❌ 高度专业化问题（可能产生幻觉） |

##### HyDE 最佳实践

| 建议 | 说明 |
|------|------|
| **结合普通检索** | HyDE + 普通检索 RRF 融合效果更好 |
| **控制幻觉风险** | 生成内容仅用于检索，不直接输出给用户 |
| **多次采样** | 对同一问题生成多个假设，取最优 |
| **领域适配** | 根据领域调整 HyDE 提示词风格 |
| **评估对比** | 在你的数据集上对比 HyDE vs 普通检索效果 |

---

#### 2.7 RAGAS 评估框架详解 🎯

RAGAS (RAG Assessment) 是目前最流行、最全面的 RAG 评估框架，由 RUCAM-Box 团队提出，被广泛应用于 RAG 系统的评估与优化。

##### RAGAS 核心设计理念

```
┌─────────────────────────────────────────────────────────────────┐
│                    RAGAS 评估框架                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│   用户问题 ──→ 检索系统 ──→ 上下文                             │
│                    ↓                                            │
│               生成系统 ──→ 生成答案                              │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│  评估维度：                                                      │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐         │
│  │  检索评估    │  │  生成评估    │  │  整体评估    │         │
│  │              │  │              │  │              │         │
│  │ • Context   │  │ • Faithful- │  │ • Answer    │         │
│  │   Precision │  │   ness      │  │   Relevancy │         │
│  │ • Context   │  │ • Context   │  │ • Response  │         │
│  │   Recall    │  │   Util.     │  │   Quality   │         │
│  └──────────────┘  └──────────────┘  └──────────────┘         │
└─────────────────────────────────────────────────────────────────┘
```

##### 官方 RAGAS 库使用

```python
# ===== RAGAS 官方库使用 =====
# 安装: pip install ragas

from ragas import evaluate
from ragas.metrics import (
    faithfulness,
    answer_relevancy,
    context_precision,
    context_recall,
    answer_similarity,
    answer_correctness
)
from ragas.run_config import RunConfig
from datasets import Dataset
import os

# 设置 API Key
os.environ["OPENAI_API_KEY"] = "your-api-key"

# 准备测试数据
eval_samples = [
    {
        "user_input": "苹果公司目前的CEO是谁？",
        "retrieved_contexts": [
            "蒂姆·库克（Tim Cook）自2011年起担任苹果公司CEO。",
            "苹果公司是一家美国科技公司，主要产品包括iPhone、Mac和iPad。"
        ],
        "response": "苹果公司目前的CEO是蒂姆·库克（Tim Cook），他自2011年起担任此职位。",
        "reference": "蒂姆·库克从2011年开始担任苹果公司CEO。"
    },
    {
        "user_input": "如何申请年假？",
        "retrieved_contexts": [
            "员工年假申请流程：1) 在OA系统提交申请；2) 部门经理审批；3) HR备案。",
            "年假天数根据工龄计算：1-5年5天，5-10年10天，10年以上15天。"
        ],
        "response": "申请年假的流程是：首先在OA系统提交申请，经部门经理审批后由HR备案。",
        "reference": "年假申请需通过OA系统，经部门经理和HR审批。"
    }
]

# 创建 Dataset
dataset = Dataset.from_list(eval_samples)

# 运行评估
result = evaluate(
    dataset,
    metrics=[
        faithfulness,           # 忠实度
        answer_relevancy,      # 答案相关性
        context_precision,     # 上下文精确度
        context_recall,        # 上下文召回率
    ],
    run_config=RunConfig(timeout=300)
)

# 查看结果
print(result)
```

##### 核心指标详解

###### 1. Context Precision（上下文精确度）

**定义**：检索到的上下文中，与问题相关的文档占比。

**计算方法**：
```
Context Precision = Σ(precision@k) / min(K, num_relevant_docs)

其中 precision@k = 相关文档出现在前k位的比例
```

```python
def calculate_context_precision(
    retrieved_contexts: List[str],
    relevant_docs: List[str],
    k: int = None
) -> float:
    """
    计算 Context Precision

    Args:
        retrieved_contexts: 检索到的文档列表
        relevant_docs: 实际相关的文档列表
        k: 考虑前k个结果
    """
    if k is None:
        k = len(retrieved_contexts)

    retrieved_at_k = retrieved_contexts[:k]
    relevant_set = set(relevant_docs)

    precision_sum = 0
    relevant_count = 0

    for i, doc in enumerate(retrieved_at_k, 1):
        if doc in relevant_set:
            relevant_count += 1
            precision_sum += relevant_count / i

    if relevant_count == 0:
        return 0.0

    return precision_sum / min(k, relevant_count)
```

**解读**：
| 分数 | 含义 | 建议 |
|------|------|------|
| 0.9-1.0 | 几乎所有相关文档都在顶部 | 优秀 |
| 0.7-0.9 | 大部分相关文档被正确排序 | 良好 |
| 0.5-0.7 | 部分相关文档被正确检索 | 需优化 |
| <0.5 | 大量噪声或相关文档被遗漏 | 严重问题 |

###### 2. Context Recall（上下文召回率）

**定义**：所有相关文档中，被成功检索到的比例。

**计算方法**：
```
Context Recall = 检索到的相关文档数 / 实际相关文档总数
```

**注意**：Context Recall 需要 Ground Truth（标准答案文档）。

```python
def calculate_context_recall(
    retrieved_contexts: List[str],
    ground_truth_contexts: List[str]
) -> float:
    """
    计算 Context Recall

    Args:
        retrieved_contexts: 检索到的文档
        ground_truth_contexts: 标准答案文档（包含所有相关信息）
    """
    # 使用 LLM 判断 ground truth 中有多少信息被检索到
    prompt = """给定标准答案和检索结果，判断检索结果覆盖了标准答案中的多少信息。

标准答案：
{ground_truth}

检索结果：
{retrieved}

请给出 0-1 的覆盖分数，并说明哪些信息未被覆盖。

覆盖分数："""

    # ... 调用 LLM 评估
    return coverage_score
```

**解读**：
| 分数 | 含义 | 说明 |
|------|------|------|
| 0.9-1.0 | 几乎所有关键信息都被检索到 | 理想状态 |
| 0.7-0.9 | 大部分关键信息被检索到 | 可接受 |
| <0.7 | 关键信息缺失 | 需要扩大检索范围 |

###### 3. Faithfulness（忠实度）

**定义**：生成答案是否忠实于检索到的上下文，是否存在幻觉。

**计算方法**：
```
Faithfulness = 能从上下文推导的陈述数 / 答案总陈述数
```

```python
def calculate_faithfulness(answer: str, contexts: List[str]) -> float:
    """
    计算 Faithfulness 分数
    """
    # Step 1: 将答案拆分为独立陈述
    prompt = """将以下答案拆分为独立的陈述/命题。每个陈述应该是一个可以独立判断真假的句子。

答案：{answer}

陈述列表（每行一个）：
"""

    # ... 调用 LLM 获取陈述列表
    statements = [
        "蒂姆·库克是苹果公司CEO",
        "他自2011年起担任此职位",
        "苹果公司成立于1976年"  # 假设这是原文中没有的
    ]

    # Step 2: 检查每个陈述是否可以从上下文中推导
    context_text = "\n\n".join(contexts)

    faithful_count = 0
    for stmt in statements:
        prompt = f"""判断以下陈述是否可以从给定上下文中直接推导出来。

上下文：
{context_text}

陈述：{stmt}

回答"是"（可以从上下文推导）或"否"（无法从上下文推导）："""

        # ... 调用 LLM 判断
        is_faithful = llm.invoke(prompt).content.strip()
        if "是" in is_faithful:
            faithful_count += 1

    return faithful_count / len(statements) if statements else 1.0
```

**解读**：
| 分数 | 含义 | 风险等级 |
|------|------|---------|
| 0.9-1.0 | 答案完全忠实于上下文 | ✅ 低风险 |
| 0.7-0.9 | 大部分内容忠实，轻微偏差 | ⚠️ 中风险 |
| <0.7 | 存在较多幻觉 | 🔴 高风险 |

###### 4. Answer Relevancy（答案相关性）

**定义**：答案与问题的相关程度，包括完整性和非冗余性。

**计算方法**：
```
Answer Relevancy = LLM 评估的相关度分数
```

```python
def calculate_answer_relevancy(query: str, answer: str) -> float:
    """
    计算 Answer Relevancy

    方法：让 LLM 生成基于答案的反向问题，比较与原始问题的相似度
    """
    # Step 1: 基于答案生成可能的用户问题
    prompt = """基于以下答案，生成3个用户可能会问的问题。

答案：{answer}

生成的问题：
"""

    generated_questions = llm.invoke(prompt).content.split("\n")

    # Step 2: 计算生成问题与原始问题的相似度
    from sklearn.metrics.pairwise import cosine_similarity
    import numpy as np

    original_emb = embedding_model.encode([query])
    generated_embs = embedding_model.encode(generated_questions)

    similarities = cosine_similarity(original_emb, generated_embs)[0]

    # Answer Relevancy = 平均相似度
    return float(np.mean(similarities))
```

**解读**：
| 分数 | 含义 | 问题类型 |
|------|------|---------|
| >0.8 | 答案精准击中问题核心 | 优秀 |
| 0.6-0.8 | 答案基本相关，但可能不完整 | 需补充 |
| <0.6 | 答案偏离问题 | 检索或生成问题 |

##### RAGAS 完整指标体系

| 指标类别 | 指标名称 | 需要 Ground Truth | 说明 |
|---------|---------|------------------|------|
| **检索指标** | Context Precision | ❌ | 检索结果精确度 |
| | Context Recall | ✅ | 检索结果召回率 |
| | Context Entities Recall | ✅ | 实体召回率 |
| **生成指标** | Faithfulness | ❌ | 答案忠实度 |
| | Answer Relevancy | ❌ | 答案相关性 |
| | Context Entity Utilization | ❌ | 上下文利用率 |
| **整体指标** | Response Relevancy | ❌ | 回答质量 |
| | Response Correctness | ✅ | 回答正确性 |
| | Response similarity | ✅ | 与标准答案相似度 |

##### 高级评估指标

```python
# ===== Answer Correctness（回答正确性）=====
"""
综合评估答案的正确性，需要与 Ground Truth 对比
"""

def calculate_answer_correctness(
    answer: str,
    reference: str,
    query: str
) -> Dict:
    """
    计算答案正确性

    返回：
    - correctness_score: 总体正确性分数 (0-1)
    - precision: 精确度（与标准答案的重叠）
    - recall: 召回率（覆盖的标准答案内容）
    """
    # 提取答案和标准答案中的关键信息
    prompt = """提取以下文本中的关键事实信息，用列表形式返回。

文本：{text}

关键信息："""

    answer_facts = llm.invoke(prompt.format(text=answer))
    reference_facts = llm.invoke(prompt.format(text=reference))

    # 计算重叠
    overlap = calculate_overlap(answer_facts, reference_facts)

    precision = overlap / len(answer_facts) if answer_facts else 0
    recall = overlap / len(reference_facts) if reference_facts else 0

    # F1 作为 correctness score
    if precision + recall > 0:
        f1 = 2 * precision * recall / (precision + recall)
    else:
        f1 = 0

    return {
        "correctness_score": f1,
        "precision": precision,
        "recall": recall
    }


# ===== Response Quality（回答质量）=====
"""
不依赖 Ground Truth 的综合质量评估
"""

def evaluate_response_quality(
    query: str,
    answer: str,
    contexts: List[str]
) -> Dict:
    """
    多维度评估回答质量
    """
    dimensions = {}

    # 1. 完整性：答案是否完整回答了问题？
    dimensions["completeness"] = evaluate_dimension(
        query, answer,
        "答案是否完整回答了问题的所有方面？"
    )

    # 2. 连贯性：答案是否逻辑连贯？
    dimensions["coherence"] = evaluate_dimension(
        query, answer,
        "答案是否逻辑连贯、表达流畅？"
    )

    # 3. 简洁性：答案是否简洁不冗余？
    dimensions["conciseness"] = evaluate_dimension(
        query, answer,
        "答案是否简洁不冗余？"
    )

    # 4. 可操作性：答案是否提供了可操作的建议？
    dimensions["actionability"] = evaluate_dimension(
        query, answer,
        "如果问题需要行动建议，答案是否提供了可操作的步骤？"
    )

    return dimensions
```

##### RAGAS 评估 Pipeline 完整实现

```python
# ===== 企业级 RAGAS 评估 Pipeline =====

class RAGASEvaluator:
    """
    完整的 RAGAS 评估系统
    """

    def __init__(
        self,
        llm_name: str = "gpt-4",
        embedding_model: str = "text-embedding-3-small"
    ):
        self.llm = ChatOpenAI(model=llm_name, temperature=0)
        self.embedding_model = embedding_model

        # 评估指标配置
        self.metrics_config = {
            "retrieval": ["context_precision", "context_recall", "context_relevance"],
            "generation": ["faithfulness", "answer_relevancy", "context_utilization"],
            "overall": ["answer_correctness", "response_quality"]
        }

    def prepare_eval_dataset(
        self,
        queries: List[str],
        ground_truths: List[str] = None,
        rag_system = None
    ) -> Dataset:
        """
        准备评估数据集

        Args:
            queries: 测试问题列表
            ground_truths: 标准答案（可选）
            rag_system: RAG 系统实例（用于自动生成答案）
        """
        samples = []

        for query in tqdm(queries):
            # 获取 RAG 回答
            if rag_system:
                response = rag_system.query(query)
                answer = response["answer"]
                contexts = [doc["content"] for doc in response["contexts"]]
            else:
                answer = None
                contexts = []

            # 获取标准答案
            gt = ground_truths[queries.index(query)] if ground_truths else None

            samples.append({
                "user_input": query,
                "response": answer or "",
                "retrieved_contexts": contexts,
                "reference": gt or ""
            })

        return Dataset.from_list(samples)

    def run_full_evaluation(self, dataset: Dataset) -> Dict:
        """
        运行完整评估
        """
        results = {}

        # 1. 检索指标
        print("📊 评估检索质量...")
        results["retrieval"] = {
            "context_precision": self.evaluate_context_precision(dataset),
            "context_relevance": self.evaluate_context_relevance(dataset),
        }

        # 如果有 ground truth，计算 recall
        if any(dataset["reference"]):
            results["retrieval"]["context_recall"] = self.evaluate_context_recall(dataset)

        # 2. 生成指标
        print("📝 评估生成质量...")
        results["generation"] = {
            "faithfulness": self.evaluate_faithfulness(dataset),
            "answer_relevancy": self.evaluate_answer_relevancy(dataset),
            "context_utilization": self.evaluate_context_utilization(dataset)
        }

        # 3. 整体指标
        print("🎯 评估整体效果...")
        if any(dataset["reference"]):
            results["overall"] = {
                "answer_correctness": self.evaluate_answer_correctness(dataset)
            }

        results["overall"]["response_quality"] = self.evaluate_response_quality(dataset)

        return results

    def generate_report(self, results: Dict) -> str:
        """
        生成评估报告
        """
        report = []
        report.append("\n" + "="*70)
        report.append("                    RAG 系统评估报告")
        report.append("="*70)

        # 检索指标
        report.append("\n【检索质量】")
        for metric, score in results.get("retrieval", {}).items():
            status = self.get_status_emoji(score)
            report.append(f"  {status} {metric}: {score:.3f}")

        # 生成指标
        report.append("\n【生成质量】")
        for metric, score in results.get("generation", {}).items():
            status = self.get_status_emoji(score)
            report.append(f"  {status} {metric}: {score:.3f}")

        # 整体指标
        if "overall" in results:
            report.append("\n【整体效果】")
            for metric, score in results["overall"].items():
                if isinstance(score, dict):
                    report.append(f"  📊 {metric}:")
                    for k, v in score.items():
                        report.append(f"      - {k}: {v:.3f}")
                else:
                    status = self.get_status_emoji(score)
                    report.append(f"  {status} {metric}: {score:.3f}")

        # 汇总
        avg_score = self.calculate_overall_score(results)
        report.append("\n" + "="*70)
        report.append(f"  综合评分: {avg_score:.3f} {self.get_overall_status(avg_score)}")
        report.append("="*70)

        return "\n".join(report)

    def get_status_emoji(self, score: float) -> str:
        """根据分数返回状态emoji"""
        if score >= 0.9:
            return "🟢"
        elif score >= 0.7:
            return "🟡"
        elif score >= 0.5:
            return "🟠"
        else:
            return "🔴"

    def get_overall_status(self, score: float) -> str:
        """总体状态"""
        if score >= 0.9:
            return "✅ 优秀 - 可以投入生产"
        elif score >= 0.7:
            return "⚠️ 良好 - 有优化空间"
        elif score >= 0.5:
            return "🔧 一般 - 需要重点优化"
        else:
            return "❌ 较差 - 需要重大改进"


# ===== 使用示例 =====
def run_rag_evaluation():
    """
    运行完整的 RAG 评估
    """
    # 1. 准备测试数据
    test_queries = [
        "苹果公司的CEO是谁？",
        "如何申请年假？",
        "公司有哪些福利政策？",
        # ... 更多测试问题
    ]

    # 2. 初始化评估器
    evaluator = RAGASEvaluator(llm_name="gpt-4")

    # 3. 准备数据集（需要 RAG 系统）
    # dataset = evaluator.prepare_eval_dataset(test_queries, rag_system=rag_system)

    # 4. 手动准备数据集（如果已有结果）
    manual_dataset = Dataset.from_list([
        {
            "user_input": "苹果公司的CEO是谁？",
            "response": "苹果公司的CEO是蒂姆·库克（Tim Cook），他自2011年起担任这一职位。",
            "retrieved_contexts": [
                "蒂姆·库克自2011年起担任苹果公司CEO。",
                "苹果公司是一家美国科技公司。"
            ],
            "reference": "蒂姆·库克是苹果公司现任CEO。"
        }
    ])

    # 5. 运行评估
    # results = evaluator.run_full_evaluation(dataset)

    # 6. 生成报告
    # report = evaluator.generate_report(results)
    # print(report)

    print("评估系统准备完成！")


# ===== 集成到 CI/CD =====
def ragas_ci_integration():
    """
    将 RAGAS 评估集成到 CI/CD 流程
    """
    import json
    from datetime import datetime

    # 加载最新测试数据
    dataset = load_test_dataset("data/eval_samples.jsonl")

    # 运行评估
    evaluator = RAGASEvaluator()
    results = evaluator.run_full_evaluation(dataset)

    # 检查是否满足发布标准
    thresholds = {
        "faithfulness": 0.8,
        "answer_relevancy": 0.7,
        "context_precision": 0.75
    }

    passed = True
    failed_metrics = []

    for metric, threshold in thresholds.items():
        if metric in results["generation"]:
            if results["generation"][metric] < threshold:
                passed = False
                failed_metrics.append(metric)

    # 输出结果
    output = {
        "timestamp": datetime.now().isoformat(),
        "passed": passed,
        "results": results,
        "thresholds": thresholds,
        "failed_metrics": failed_metrics
    }

    # 保存 JSON 报告
    with open("ragas_report.json", "w") as f:
        json.dump(output, f, indent=2)

    # 如果未达标，阻止发布
    if not passed:
        print(f"❌ RAG 评估未通过，以下指标低于阈值：{failed_metrics}")
        exit(1)
    else:
        print("✅ RAG 评估通过，可以发布！")
```

##### RAGAS vs 其他评估方法

| 维度 | RAGAS | LLM-as-Judge | 人工评估 |
|------|-------|-------------|---------|
| **成本** | 低（API 调用） | 中 | 高 |
| **速度** | 快 | 中 | 慢 |
| **一致性** | 高 | 中 | 低 |
| **准确性** | 较高 | 依赖 LLM | 最高 |
| **需要 Ground Truth** | 部分指标需要 | 否 | 否 |
| **适用场景** | 迭代评估 | 快速评估 | 最终验证 |
| **自动化程度** | 全自动 | 全自动 | 手动 |

##### RAGAS 最佳实践

| 建议 | 说明 |
|------|------|
| **测试集覆盖** | 覆盖主要问题类型：事实性、分析性、总结性 |
| **多样化问题** | 包含简单问题和复杂问题 |
| **定期评估** | 每次代码变更后运行评估 |
| **阈值设定** | 根据业务需求设定合理阈值 |
| **结合人工** | RAGAS + 人工抽检 = 更可靠的评估 |
| **版本追踪** | 记录每次评估结果，追踪改进趋势 |

```python
# ===== RAGAS 轻量评估实现 =====

class RAGASEvaluator:
    """
    RAGAS 核心指标评估（简化版，适合开发早期）
    """

    def __init__(self, llm):
        self.llm = llm

    def evaluate(self, query: str, answer: str, contexts: List[str]) -> Dict:
        """
        评估 RAG 系统效果
        """
        return {
            "faithfulness": self.evaluate_faithfulness(answer, contexts),
            "answer_relevance": self.evaluate_answer_relevance(query, answer),
            "context_precision": self.evaluate_context_precision(query, contexts),
            "context_recall": self.evaluate_context_recall(query, contexts)
        }

    def evaluate_faithfulness(self, answer: str, contexts: List[str]) -> float:
        """
        Faithfulness：答案是否可以从上下文推导

        评估方法：让 LLM 验证答案中的每个陈述是否能在上下文中找到依据
        """
        context_text = "\n\n".join(contexts)

        prompt = """你是一个评估专家。请判断以下答案是否忠实于给定的上下文。

上下文：
{context}

答案：
{answer}

判断标准：
- 答案中的每个事实都应该能在上下文中找到依据
- 如果答案有上下文未提及的信息，则不忠实

请返回：
- 是否忠实：True/False
- 理由：简短说明

你的回答："""

        response = self.llm.invoke(prompt.format(
            context=context_text,
            answer=answer
        ))

        # 简单评分
        is_faithful = "True" in response.content or "是" in response.content
        return 1.0 if is_faithful else 0.0

    def evaluate_answer_relevance(self, query: str, answer: str) -> float:
        """
        Answer Relevance：答案与问题的相关程度

        评估方法：让 LLM 评估答案是否直接回答了问题
        """
        prompt = """评估答案是否直接回答了用户问题。

用户问题：{query}

答案：{answer}

评估标准：
1. 答案是否针对问题的主要方面？
2. 答案是否包含不必要的冗余信息？
3. 答案的核心内容是否与问题相关？

请给出 0-1 的分数，其中：
- 1.0 = 完全相关，直接回答问题
- 0.5 = 部分相关，有相关内容但不够精准
- 0.0 = 不相关，没有回答问题

分数："""

        response = self.llm.invoke(prompt.format(
            query=query,
            answer=answer
        ))

        # 提取分数
        import re
        match = re.search(r'[01](?:\.\d+)?', response.content)
        if match:
            return float(match.group())
        return 0.5  # 默认中等分数

    def evaluate_context_precision(self, query: str, contexts: List[str]) -> float:
        """
        Context Precision：上下文中的文档是否都与查询相关
        """
        prompt = """对于以下查询，评估每个上下文片段的相关性。

查询：{query}

上下文列表：
{contexts}

评估要求：
- 逐一判断每个上下文是否与查询相关
- 相关 = 包含有助于回答问题的信息
- 不相关 = 不包含有用信息

请按格式返回：
[相关/不相关] [相关/不相关] ...

例如：[相关] [不相关] [相关]
"""

        context_list = "\n".join([
            f"[{i+1}] {ctx[:200]}..." for i, ctx in enumerate(contexts)
        ])

        response = self.llm.invoke(prompt.format(
            query=query,
            contexts=context_list
        ))

        # 统计相关比例
        relevant_count = response.content.count("相关") - response.content.count("不相关")
        return max(0, relevant_count / len(contexts)) if contexts else 0

    def evaluate_context_recall(self, query: str, contexts: List[str]) -> float:
        """
        Context Recall：相关文档是否都被召回（需要 Ground Truth）

        注：这个指标需要知道"正确答案包含哪些信息"
        """
        # 如果没有 Ground Truth，跳过或返回 None
        return None  # 需要额外提供 ground_truth_context


# ===== 快速评估脚本 =====
def quick_rag_evaluation(rag_system, test_queries: List[Dict]) -> pd.DataFrame:
    """
    快速评估 RAG 系统

    test_queries 格式：
    [
        {"query": "问题", "expected_answer": "期望答案（可选）"},
        ...
    ]
    """
    evaluator = RAGASEvaluator(llm)
    results = []

    for test in tqdm(test_queries):
        query = test["query"]

        # 获取 RAG 回答
        response = rag_system.query(query)
        answer = response["answer"]
        contexts = [doc["content"] for doc in response["contexts"]]

        # 评估
        metrics = evaluator.evaluate(query, answer, contexts)
        metrics["query"] = query
        metrics["answer"] = answer[:100] + "..."  # 截断显示

        results.append(metrics)

    # 汇总
    df = pd.DataFrame(results)

    print("\n" + "="*60)
    print("RAG 系统评估报告")
    print("="*60)
    print(f"测试样本数: {len(df)}")
    print(f"Faithfulness 平均分: {df['faithfulness'].mean():.3f}")
    print(f"Answer Relevance 平均分: {df['answer_relevance'].mean():.3f}")
    print(f"Context Precision 平均分: {df['context_precision'].mean():.3f}")
    print("="*60)

    return df
```

##### 开发早期 vs 生产阶段评估对比

| 阶段 | 推荐方法 | 特点 |
|------|---------|------|
| **开发早期** | RAGAS 轻量版、人工抽检 | 快速迭代，不需要标注数据 |
| **开发中期** | RAGAS 完整版、LLM-as-Judge | 全面评估，量化指标 |
| **生产阶段** | 自动化 Pipeline + 人工审核 | 持续监控，A/B 测试 |

##### 快速人工评估技巧

当自动化评估不完善时，快速人工评估同样有效：

| 检查点 | 操作 | 判断标准 |
|-------|------|---------|
| **检索相关性** | 打开检索到的文档，标记是否相关 | 相关/部分相关/不相关 |
| **答案完整性** | 检查答案是否覆盖问题要点 | 是否遗漏关键信息 |
| **幻觉检测** | 对比答案和原文 | 是否有原文未提及的内容 |
| **流畅性** | 人工阅读感受 | 是否通顺、有无明显错误 |

```python
# ===== 人工评估快速标注工具 =====
class HumanEvaluationUI:
    """
    命令行快速人工评估
    """

    def run_evaluation(self, rag_system, test_queries: List[str]):
        results = []

        for i, query in enumerate(test_queries):
            print(f"\n{'='*60}")
            print(f"[{i+1}/{len(test_queries)}] 查询: {query}")
            print("="*60)

            response = rag_system.query(query)
            print(f"\n📄 检索到的文档:")
            for j, ctx in enumerate(response["contexts"]):
                print(f"  [{j+1}] {ctx[:150]}...")

            print(f"\n🤖 回答:")
            print(response["answer"])

            # 快速评分
            print("\n📊 请评分 (1-5):")
            retrieval_score = int(input("  检索质量: "))
            answer_score = int(input("  回答质量: "))

            results.append({
                "query": query,
                "retrieval_score": retrieval_score,
                "answer_score": answer_score,
                "notes": input("备注 (可选): ")
            })

        return pd.DataFrame(results)
```

---

#### 2.8 Answer Relevance（答案相关性）低的典型原因 🎯

理解 Answer Relevance 低的根因，才能有针对性地优化。

##### 核心定义

**Answer Relevance** 衡量答案是否直接回应了用户问题，核心是：
- 答案是否覆盖了问题的所有方面？
- 答案是否有冗余信息？
- 答案是否"答非所问"？

##### 典型原因分析

###### 1. 检索质量问题（最常见）

| 问题 | 表现 | 解决方案 |
|------|------|---------|
| **检索不到相关文档** | 答案"无话可说"，只能泛泛而谈 | 优化嵌入模型、增加知识库 |
| **检索到错误文档** | 答案方向偏离，答非所问 | 检查检索逻辑、调整 Top-K |
| **检索文档太宽泛** | 答案缺乏针对性 | 改进分块策略 |

```python
# 问题诊断
def diagnose_retrieval_issue(query: str, rag_system) -> Dict:
    """
    诊断检索问题
    """
    response = rag_system.query(query)

    return {
        "query": query,
        "retrieved_docs_count": len(response["contexts"]),
        "doc_sources": [doc.get("source", "unknown") for doc in response["contexts"]],
        "avg_doc_relevance": np.mean([doc.get("score", 0.5) for doc in response["contexts"]]),
        "has_relevant_doc": any(doc.get("score", 0) > 0.7 for doc in response["contexts"]),
        "recommendation": "优化检索" if len(response["contexts"]) == 0 else "OK"
    }
```

###### 2. 提示词问题

| 问题 | 示例 | 解决方案 |
|------|------|---------|
| **指令不清晰** | "回答这个问题" → 没有明确要求 | 明确指出需要回答什么 |
| **缺少约束** | 答案太长/太短 | 指定答案长度和格式 |
| **角色设定缺失** | 回答风格不一致 | 添加角色和风格指导 |

```python
# 问题提示词
BAD_PROMPT = """问题: {question}

上下文: {context}

回答:"""

# 改进提示词
GOOD_PROMPT = """你是一个专业的技术支持工程师。请根据以下上下文，准确回答用户问题。

用户问题：{question}

检索到的上下文：
{context}

回答要求：
1. 直接回答问题，不要铺垫
2. 如果上下文不包含答案，明确说明"根据现有资料，无法回答"
3. 回答控制在3-5句话
4. 如需列举，用编号列表

回答："""
```

###### 3. 上下文组织问题

| 问题 | 表现 | 解决方案 |
|------|------|---------|
| **上下文太长** | LLM 忽略关键信息 | 限制上下文长度，优先高质量文档 |
| **上下文顺序混乱** | 答案逻辑不连贯 | 按相关性排序或时间顺序组织 |
| **上下文重复** | 答案有冗余 | 去重处理 |

```python
# 上下文优化
def optimize_contexts(contexts: List[Dict], max_length: int = 4000) -> str:
    """
    优化上下文组织
    """
    # 1. 按相关性排序
    sorted_contexts = sorted(contexts, key=lambda x: x.get("score", 0), reverse=True)

    # 2. 限制总长度
    combined = ""
    for ctx in sorted_contexts:
        if len(combined) + len(ctx["content"]) > max_length:
            break
        combined += f"\n\n---\n{ctx['content']}"

    return combined
```

###### 4. LLM 生成问题

| 问题 | 表现 | 解决方案 |
|------|------|---------|
| **过度推理** | 答案超出上下文范围 | 限制 LLM 只能基于上下文 |
| **风格偏差** | 回答风格与问题不匹配 | 调整提示词风格 |
| **理解偏差** | 误解问题意图 | 改进问题理解 |

###### 5. 分块策略问题

| 问题 | 表现 | 解决方案 |
|------|------|---------|
| **块太大** | 引入无关噪声 | 减小 chunk_size |
| **块太小** | 丢失上下文关系 | 增加 overlap 或用递归分块 |
| **分块位置差** | 关键信息被切断 | 使用语义分块 |

##### 诊断清单

```python
ANSWER_RELEVANCE_CHECKLIST = """
Answer Relevance 低？按顺序检查：

□ 1. 检索阶段
   □ 检索到多少文档？(应为 Top-K)
   □ 文档相关性分数？(应 > 0.6)
   □ 是否检索到错误领域的内容？

□ 2. 上下文阶段
   □ 上下文总长度？(是否超过 LLM 处理能力)
   □ 文档顺序是否合理？
   □ 是否有重复内容？

□ 3. 生成阶段
   □ 提示词是否明确要求回答问题？
   □ 是否有长度/格式限制？
   □ 是否要求了特定风格？

□ 4. 数据阶段
   □ 知识库是否覆盖该问题领域？
   □ 文档质量是否足够？
   □ 分块是否合理？

□ 5. 模型阶段
   □ 使用的 LLM 是否适合该任务？
   □ LLM 温度是否合适？
"""

def diagnose_answer_relevance(query: str, answer: str, contexts: List) -> Dict:
    """
    完整诊断 Answer Relevance 问题
    """
    evaluator = RAGASEvaluator(llm)
    metrics = evaluator.evaluate(query, answer, contexts)

    diagnosis = {
        "metrics": metrics,
        "issues": [],
        "recommendations": []
    }

    # 检查检索
    if len(contexts) == 0:
        diagnosis["issues"].append("没有检索到任何文档")
        diagnosis["recommendations"].append("检查知识库和检索配置")

    # 检查上下文相关性
    avg_relevance = np.mean([ctx.get("score", 0.5) for ctx in contexts])
    if avg_relevance < 0.5:
        diagnosis["issues"].append(f"检索文档相关性低 (平均{avg_relevance:.2f})")
        diagnosis["recommendations"].append("优化嵌入模型或检索策略")

    # 检查答案相关性
    if metrics["answer_relevance"] < 0.5:
        diagnosis["issues"].append("答案与问题相关性低")
        diagnosis["recommendations"].append("检查提示词设计")

    return diagnosis
```

##### 快速修复指南

| 症状 | 首选修复 |
|------|---------|
| 答案太泛 | 增加 top_k 或优化嵌入 |
| 答案偏题 | 检查检索结果来源 |
| 答案太长 | 添加长度限制 |
| 答案太短 | 增加上下文或调整提示 |
| 答案有幻觉 | 添加 Faithfulness 要求 |
| 答案格式乱 | 添加格式模板 |

---

#### 2.9 冷启动优化：首次用户场景 🎯

冷启动是 RAG 系统面临的独特挑战：新用户第一次使用时，系统缺乏历史数据、用户画像和使用习惯，导致初始体验可能不佳。本节聚焦如何优化"首次使用用户"（Cold Start）的体验。

##### 冷启动场景的核心问题

| 问题 | 表现 | 影响 |
|------|------|------|
| **缺乏查询理解** | 不知道用户想搜什么，表达模糊 | 检索不到相关内容 |
| **缺乏上下文** | 系统不了解用户背景、偏好 | 生成答案过于通用 |
| **缺乏反馈** | 无法利用用户行为优化 | 系统无法自我改进 |
| **信任建立** | 用户不确定系统能否帮助 | 使用意愿降低 |

##### 冷启动优化的优先级矩阵

```
                    对首次体验的影响
                         │
    高影响 ┌─────────────┼─────────────┐
           │             │             │
           │   ★★★ 核心  │  ★★ 重要   │
           │   优化区域   │             │
           │             │             │
  ─────────┼─────────────┼─────────────┼─────────► 实施难度
           │             │             │
           │   ★  次要   │   ☆ 基础    │
           │             │             │
    低影响 │   高级特性  │   必要配置  │
           │             │             │
           └─────────────┴─────────────┘
                      低影响        高影响
```

##### 第一优先级：查询理解优化（核心）

首次用户往往不知道如何准确描述问题，优化查询理解是提升冷启动体验的关键。

```python
# ===== 智能查询扩展 =====
class QueryUnderstandingForColdStart:
    """
    冷启动场景的查询理解增强
    """

    def __init__(self, llm, vectorstore):
        self.llm = llm
        self.vectorstore = vectorstore
        self.common_intents = self.load_common_intents()

    def understand_query(self, raw_query: str) -> Dict:
        """
        多维度理解用户查询
        """
        # Step 1: 意图识别
        intent = self.classify_intent(raw_query)

        # Step 2: 查询扩展
        expanded = self.expand_query(raw_query, intent)

        # Step 3: 同义词补充
        synonyms = self.add_synonyms(raw_query)

        return {
            "original": raw_query,
            "intent": intent,
            "expanded_query": expanded,
            "synonyms": synonyms,
            "final_queries": [raw_query, expanded] + synonyms
        }

    def expand_query(self, query: str, intent: Dict) -> str:
        """
        自动扩展查询 - 补全用户可能遗漏的信息
        """
        prompt = """你是查询扩展专家。用户可能会用模糊或不完整的描述，请将其扩展为更精确的查询。

原始查询：{query}
识别到的意图类型：{intent_type}

扩展原则：
1. 如果用户描述模糊，添加可能的限定词
2. 如果用户用口语，转换为更正式的表达
3. 如果用户遗漏背景信息，适当补充
4. 保持查询简洁，不超过 20 个字

扩展后的查询："""

        response = self.llm.invoke(prompt.format(
            query=query,
            intent_type=intent.get("primary_intent", "unknown")
        ))

        return response.content.strip()

    def add_synonyms(self, query: str) -> List[str]:
        """
        生成查询的同义词变体
        """
        prompt = """为以下查询生成 2-3 个同义词或表达变体。

查询：{query}

要求：
- 生成意思相近但措辞不同的版本
- 可以包含常见同义词、行业术语
- 列表格式返回

变体："""

        response = self.llm.invoke(prompt.format(query=query))

        variants = [line.strip() for line in response.content.split('\n') if line.strip()]
        return [v for v in variants if v and len(v) > 2][:3]


# ===== 对话式引导（Onboarding）=====
class GuidedOnboarding:
    """
    首次使用的引导系统
    """

    WELCOME_MESSAGE = """
欢迎使用智能问答系统！🎉

我可以帮你：
📚 回答关于公司产品、政策、流程的问题
🔍 查找技术文档和最佳实践
💡 提供决策支持和分析建议

为了给你更准确的答案，请告诉我：

1️⃣ 你想了解什么？
   • 可以直接描述你的问题
   • 也可以从以下热门话题开始：
     - 产品功能介绍
     - 报销流程说明
     - 技术架构文档

2️⃣ 你更关注哪个方面？（可选）
   • 快速了解概览
   • 深入了解细节
   • 解决具体问题
"""

    TOPIC_SUGGESTIONS = [
        {"topic": "产品使用指南", "examples": ["如何开通服务", "功能在哪里找"]},
        {"topic": "公司政策", "examples": ["年假政策", "报销流程"]},
        {"topic": "技术支持", "examples": ["故障排查", "API文档"]},
    ]

    def get_onboarding_prompt(self, has_query: bool = False) -> str:
        """
        根据用户状态返回合适的引导信息
        """
        if has_query:
            return ""  # 有查询直接开始处理

        return self.WELCOME_MESSAGE
```

##### 第二优先级：结果展示优化（重要）

首次用户需要更好的结果展示来建立信任和理解系统能力。

```python
# ===== 增强型结果展示 =====
class EnhancedResultDisplay:
    """
    冷启动场景的增强结果展示
    """

    def format_results(self, results: List[Dict], query: str) -> str:
        """
        为首次用户优化结果展示
        """
        output = []

        # 添加结果来源说明
        output.append("📋 以下是我找到的相关信息：\n")

        # 逐条展示
        for i, result in enumerate(results, 1):
            # 相关性标注
            relevance = self.get_relevance_badge(result.get("score", 0))
            output.append(f"{relevance} **来源 {i}**")

            # 来源元信息
            source = result.get("source", "unknown")
            if result.get("source_name"):
                output.append(f"   📄 {result['source_name']}")

            # 内容预览
            content = result.get("content", "")[:300]
            output.append(f"   {content}...")
            output.append("")

        # 添加置信度说明
        top_score = results[0].get("score", 0) if results else 0
        confidence = self.estimate_confidence(top_score)
        output.append(f"💡 系统置信度：{confidence}")

        # 如果置信度低，提示用户换种问法
        if top_score < 0.6:
            output.append("\n💬 提示：如果结果不太符合预期，可以尝试：")
            output.append("   • 用更具体的关键词")
            output.append("   • 换一种表述方式")

        return "\n".join(output)

    def get_relevance_badge(self, score: float) -> str:
        """
        根据相关性分数显示徽章
        """
        if score >= 0.85:
            return "🟢"  # 高度相关
        elif score >= 0.7:
            return "🟡"  # 中度相关
        elif score >= 0.5:
            return "🟠"  # 可能相关
        else:
            return "⚪"  # 不确定

    def estimate_confidence(self, score: float) -> str:
        """
        评估系统置信度
        """
        if score >= 0.85:
            return "高 - 对答案很有把握"
        elif score >= 0.7:
            return "中 - 答案应该可靠"
        elif score >= 0.5:
            return "一般 - 建议参考多个来源"
        else:
            return "较低 - 建议换个问法试试"


# ===== 示例对话（帮助用户理解系统）=====
EXAMPLE_DIALOGS = """
💬 **示例对话 - 帮助你了解系统能力**

---

**你：** 我们公司有哪些带薪假期？

**系统：** 🟢 **来源 1** 📄 员工手册-2024版
   根据公司制度，员工享有以下带薪假期：
   • 年假：工作满1年5天，满5年10天，满10年15天
   • 病假：每年10天，需提供医院证明
   • 婚假：10天
   • 产假/陪产假：按国家规定执行

💡 系统置信度：高 - 对答案很有把握

💬 提示：如果结果不太符合预期，可以尝试用更具体的关键词或换一种表述方式

---

**你：** 如何申请设备采购？

**系统：** 🟡 **来源 1** 📄 采购流程文档
   设备采购申请流程：
   1. 在 OA 系统填写《设备采购申请表》
   2. 部门经理审批
   3. 5000元以下由部门经理批准，5000元以上需总监审批
   ...

💡 系统置信度：中 - 答案应该可靠
"""
```

##### 第三优先级：反馈收集机制（次要但有价值）

冷启动时要收集用户反馈，为后续优化做准备。

```python
# ===== 冷启动反馈收集 =====
class ColdStartFeedback:
    """
    收集首次用户的反馈
    """

    def __init__(self):
        self.feedback_store = []  # 实际应存储到数据库

    def request_feedback(self, query: str, answer: str, contexts: List) -> str:
        """
        生成反馈请求
        """
        prompt = f"""请评估以下回答是否解决了你的问题。

你的问题：{query}

系统回答：
{answer}

请选择：
1️⃣ 解决了我的问题
2️⃣ 部分解决了（有一些帮助但不完整）
3️⃣ 没有解决（回答不对或不够）

你的选择："""

        return prompt

    def record_feedback(self, query: str, answer: str,
                       rating: int, user_comment: str = None) -> Dict:
        """
        记录用户反馈
        """
        feedback = {
            "timestamp": datetime.now().isoformat(),
            "query": query,
            "answer_hash": hashlib.md5(answer.encode()).hexdigest(),
            "rating": rating,  # 1=解决, 2=部分, 3=未解决
            "comment": user_comment,
            "is_cold_start": True  # 标记为冷启动用户
        }

        self.feedback_store.append(feedback)

        # 分析低分反馈
        if rating == 3:
            self.log_issue(query, answer, "unresolved")

        return feedback

    def log_issue(self, query: str, answer: str, issue_type: str):
        """
        记录问题供后续分析
        """
        # 可以用于：
        # 1. 分析冷启动失败案例
        # 2. 识别知识库缺失
        # 3. 改进提示词设计
        pass


# ===== 主动学习机制 =====
class ActiveLearningForColdStart:
    """
    冷启动期间的主动学习
    """

    def identify_knowledge_gaps(self, queries: List[str],
                               successful_rate: float = 0.6) -> List[Dict]:
        """
        识别知识库中的空白
        """
        unresolved = [q for q in queries if q.get("resolved", True) is False]

        # 分析未解决问题的高频模式
        topic_clusters = self.cluster_queries(unresolved)

        return [
            {
                "topic": cluster["topic"],
                "frequency": cluster["count"],
                "sample_queries": cluster["examples"][:3],
                "priority": "high" if cluster["count"] > 5 else "medium"
            }
            for cluster in topic_clusters
        ]

    def suggest_knowledge_enhancement(self, gaps: List[Dict]) -> List[str]:
        """
        建议需要补充的知识
        """
        suggestions = []

        for gap in gaps:
            if gap["priority"] == "high":
                suggestions.append(
                    f"⚠️ 高优先级：建议添加关于「{gap['topic']}」的文档"
                    f"（近期有 {gap['frequency']} 次未解决的查询）"
                )

        return suggestions
```

##### 冷启动优化清单

| 优先级 | 优化项 | 实施难度 | 效果 |
|-------|-------|---------|------|
| ⭐⭐⭐ | 查询理解增强 | 中 | 立即提升检索质量 |
| ⭐⭐⭐ | 引导式 Onboarding | 低 | 减少用户困惑 |
| ⭐⭐ | 增强结果展示 | 低 | 建立用户信任 |
| ⭐⭐ | 结果置信度提示 | 低 | 管理用户期望 |
| ⭐ | 反馈收集机制 | 中 | 持续改进基础 |
| ⭐ | 主动学习 | 高 | 长期优化 |

##### 快速实现：最小可行冷启动方案

```python
# ===== 一行代码启用冷启动优化 =====
def enable_cold_start_optimizations(rag_system):
    """
    为 RAG 系统添加冷启动优化（最小可行方案）
    """

    # 1. 启用查询扩展
    rag_system.query_understanding = QueryUnderstandingForColdStart(
        llm=rag_system.llm,
        vectorstore=rag_system.vectorstore
    )

    # 2. 启用引导界面（首次使用）
    rag_system.onboarding = GuidedOnboarding()

    # 3. 启用增强展示
    rag_system.result_display = EnhancedResultDisplay()

    # 4. 启用反馈收集
    rag_system.feedback = ColdStartFeedback()

    # 5. 修改主流程
    original_retrieve = rag_system.retrieve

    def cold_start_retrieve(query: str, is_first_use: bool = False):
        # 首次使用：添加引导
        if is_first_use and len(query) < 10:
            onboarding = rag_system.onboarding.get_onboarding_prompt()
            if onboarding:
                return {"type": "onboarding", "content": onboarding}

        # 查询理解增强
        if hasattr(rag_system, 'query_understanding'):
            query_info = rag_system.query_understanding.understand_query(query)
            queries_to_search = query_info["final_queries"]
        else:
            queries_to_search = [query]

        # 多查询检索（取最优结果）
        all_results = []
        for q in queries_to_search:
            results = original_retrieve(q)
            all_results.extend(results)

        # 去重和排序
        results = deduplicate_and_rerank(all_results)

        # 增强展示
        if hasattr(rag_system, 'result_display'):
            display = rag_system.result_display.format_results(results, query)
            return {"type": "answer", "content": display, "raw_results": results}

        return {"type": "answer", "content": results[0], "raw_results": results}

    rag_system.retrieve = cold_start_retrieve

    return rag_system
```

##### 不同场景的冷启动策略

| 场景 | 特点 | 推荐策略 |
|------|------|---------|
| **企业内部知识库** | 用户熟悉业务术语 | 重点：查询扩展 + 示例引导 |
| **公众问答系统** | 用户背景多样，表达随意 | 重点：意图识别 + 同义词扩展 |
| **垂直领域（医疗/法律）** | 专业性强，精度要求高 | 重点：置信度展示 + 免责声明 |
| **多语言场景** | 用户使用不同语言 | 重点：多语言意图识别 + 翻译 |

---

### 3. 模块化 RAG (Modular RAG) 🧩

这是 2025-2026 年的主流，它不再是死板的线性流程，而是像乐高一样可以自由组合。

- **搜索模块：** 不止搜向量库，还可以搜搜索引擎、数据库 SQL。
- **内存模块：** 记住你之前的提问，让对话有连贯性。
- **对齐模块：** 自动检查 AI 生成的内容是否真的能在原文中找到依据（防幻觉）。

### 4. 代理型 RAG (Agentic RAG) 🤖

这是目前最“聪明”的形态。AI 不再是被动接收资料，而是变成了一个**调查员（Agent）**。

- **多轮判断：** AI 发现检索到的资料不够，会自己决定：“不对，我得换个关键词再搜一遍。”
- **多路搜索：** 它会同时去查维基百科、公司内网和技术文档，最后自己汇总。





## LangChain RAG

LangChain 是目前构建 RAG 应用最流行的框架，它把 RAG 流程中的各个组件进行了抽象和封装，让我们可以用声明式的方式快速搭建 RAG 系统。

### LangChain RAG 架构概览

```mermaid
flowchart TB
    subgraph 数据准备阶段
        A1[文档加载器<br/>Document Loaders] --> A2[文档转换器<br/>Document Transformers]
        A2 --> A3[嵌入模型<br/>Embedding Model]
        A3 --> A4[向量存储<br/>Vector Store]
    end

    subgraph 查询阶段
        B1[用户问题] --> B2[嵌入模型]
        B2 --> B3[向量检索<br/>Retriever]
        B4[向量存储] --> B3
    end

    subgraph 生成阶段
        B3 --> C1[提示词模板<br/>Prompt Template]
        C1 --> C2[大语言模型<br/>LLM]
        C2 --> C3[输出解析器<br/>Output Parser]
        C3 --> C4[最终答案]
    end

    style A1 fill:#e1f5fe
    style A4 fill:#c8e6c9
    style B3 fill:#fff3e0
    style C2 fill:#fce4ec
```

### 核心组件详解

#### 1. 文档加载器 (Document Loaders)

LangChain 支持从各种来源加载文档：

```python
from langchain_community.document_loaders import (
    PyPDFLoader,          # PDF 文件
    TextLoader,           # 纯文本
    UnstructuredHTMLLoader,  # HTML 文件
    CSVLoader,            # CSV 文件
    Docx2txtLoader,       # Word 文档
)

# PDF 加载示例
loader = PyPDFLoader("document.pdf")
documents = loader.load()

# 文本文件加载
loader = TextLoader("article.txt", encoding="utf-8")
documents = loader.load()

# 批量加载整个目录
from langchain_community.document_loaders import DirectoryLoader
loader = DirectoryLoader(
    "./docs/",
    glob="**/*.pdf",
    loader_cls=PyPDFLoader
)
documents = loader.load()
```

#### 2. 文档转换器 (Document Transformers)

文档加载后需要切分、清理和转换：

```python
from langchain.text_splitter import (
    RecursiveCharacterTextSplitter,  # 递归字符切分（推荐）
    CharacterTextSplitter,           # 固定字符切分
    TokenTextSplitter,               # 按Token切分
)

# 递归字符切分器（最常用）
text_splitter = RecursiveCharacterTextSplitter(
    chunk_size=500,      # 每个块的最大字符数
    chunk_overlap=50,    # 块之间的重叠（保持上下文连续性）
    length_function=len, # 计算长度的函数
    #separators=["\n\n", "\n", "。", "！", "？", " ", ""]  # 切分优先级 可以指定参数来做分割
)

# 执行切分
chunks = text_splitter.split_documents(documents)

# 切分结果示例
print(f"原始文档数: {len(documents)}")
print(f"切分后的块数: {len(chunks)}")
print(f"每个块的内容: {chunks[0].page_content[:100]}...")
print(f"元数据: {chunks[0].metadata}")
```

#### 3. 嵌入模型 (Embedding Models)

将文本转换为向量：

```python
from langchain_openai import OpenAIEmbeddings

# OpenAI 嵌入
embeddings = OpenAIEmbeddings(
    model="text-embedding-3-small",  # 最新、最便宜的模型
    dimensions=1536                  # 向量维度
)

# 本地嵌入模型（可选，不依赖OpenAI）
# from langchain_community.embeddings import HuggingFaceEmbeddings
# embeddings = HuggingFaceEmbeddings(model_name="sentence-transformers/all-MiniLM-L6-v2")

# 测试嵌入
query_embedding = embeddings.embed_query("用户的问题是什么？")
print(f"嵌入向量维度: {len(query_embedding)}")
```

#### 4. 向量存储 (Vector Stores)

存储和检索向量：

```python
from langchain_community.vectorstores import Chroma, FAISS

# ===== Chroma（轻量级，适合本地开发）=====
vectorstore = Chroma.from_documents(
    documents=chunks,
    embedding=embeddings,
    persist_directory="./chroma_db"  # 持久化存储路径
)

# ===== FAISS（Facebook开源，适合大规模数据）=====
vectorstore = FAISS.from_documents(
    documents=chunks,
    embedding=embeddings
)

# 保存和加载
vectorstore.save_local("faiss_index")
new_vectorstore = FAISS.load_local("faiss_index", embeddings)

# ===== 其他向量数据库 =====
# Milvus: langchain_community.vectorstores import Milvus
# Pinecone: langchain_pinecone import PineconeVectorStore
# Weaviate: langchain_community.vectorstores import Weaviate
```

#### 5. 检索器 (Retrievers)

LangChain 提供了多种检索策略：

```python
# ===== 基础检索 =====
retriever = vectorstore.as_retriever(
    search_type="similarity",      # similarity | similarity_score_threshold | mmr
    search_kwargs={
        "k": 5,                   # 返回前5个最相似的块  默认的top-k=4可以指定
        "score_threshold": 0.5    # 相似度阈值（可选）越低匹配度就越低召回的文档数就越多
    }
)

# ===== MMR (最大边际相关性) - 减少检索结果的冗余 =====  为了一个问题多元化，当文档匹配到多个top-k时，会不断的打分，比如第一个与第二个进行打分，查两者的相关性，如果相关，则进行打分惩罚。保证多元化
retriever = vectorstore.as_retriever(
    search_type="mmr",
    search_kwargs={
        "k": 5,
        "fetch_k": 20,            # 先从20个候选中选取
        "lambda_mult": 0.5         # 0=只看相关性，1=只看多样性
    }
)

# ===== 自定义检索器 =====
from langchain.retrievers import ContextualCompressionRetriever
from langchain.retrievers.document_compressors import LLMChainExtractor

# 使用LLM提取更相关的上下文
compressor = LLMChainExtractor.from_llm(llm)
retriever = ContextualCompressionRetriever(
    base_retriever=base_retriever,
    compressors=[compressor]
)
```

#### 6. 提示词模板 (Prompt Templates)

构建结构化的提示词：

```python
from langchain.prompts import PromptTemplate

# ===== RAG 标准提示词模板 =====
template = """你是一个专业的AI助手。请根据以下上下文信息回答用户的问题。

**上下文信息：**
{context}

**用户问题：**
{question}

**回答要求：**
1. 只使用上下文中的信息回答，不要使用先验知识
2. 如果上下文中没有相关信息，请明确告知用户
3. 回答要清晰、有条理
"""

prompt = PromptTemplate(
    template=template,
    input_variables=["context", "question"]
)

# ===== 带历史记录的对话模板 =====
from langchain.prompts import ChatPromptTemplate, MessagesPlaceholder

chat_prompt = ChatPromptTemplate.from_messages([
    ("system", "你是一个专业的AI助手。请根据上下文回答问题。"),
    MessagesPlaceholder(variable_name="chat_history", optional=True),
    ("human", "上下文：{context}"),
    ("human", "问题：{question}")
])
```

#### 7. 大语言模型 (LLMs)

```python
from langchain_openai import ChatOpenAI

# ===== ChatGPT =====
llm = ChatOpenAI(
    model="gpt-4o",              # 最新最强模型
    temperature=0,                # RAG场景设为0，保证准确性
    max_tokens=1000              # 限制输出长度
)

# ===== 本地模型（使用Ollama）=====
# from langchain_community.chat_models import ChatOllama
# llm = ChatOllama(model="llama3", temperature=0)
```

#### 8. LCEL 链 (LangChain Expression Language)

LangChain 3.0 引入了 LCEL，用 `|` 操作符串联各个组件：

```python
from langchain_core.output_parsers import StrOutputParser
from langchain import RunnablePassthrough

# ===== 完整 RAG 链 =====
rag_chain = (
    {"context": retriever | format_docs, "question": RunnablePassthrough()}
    | prompt
    | llm
    | StrOutputParser()
)

# 辅助函数：格式化检索结果
def format_docs(docs):
    return "\n\n".join(f"文档{i+1}:\n{doc.page_content}" for i, doc in enumerate(docs))

# 使用链
response = rag_chain.invoke("你的问题是什么？")
print(response)

# ===== 带源文档返回的链 =====
from langchain_core.runnables import RunnablePassthrough

rag_chain_with_sources = (
    {
        "context": retriever | format_docs,
        "question": RunnablePassthrough()
    }
    | prompt
    | llm
    | StrOutputParser()
)

# ===== 流式输出 =====
for chunk in rag_chain.stream("你的问题是什么？"):
    print(chunk, end="", flush=True)
```

### 完整示例：从零构建一个 RAG 应用

```python
"""
LangChain RAG 完整示例
"""

# ==================== 1. 导入依赖 ====================
from langchain_community.document_loaders import PyPDFLoader
from langchain.text_splitter import RecursiveCharacterTextSplitter
from langchain_openai import OpenAIEmbeddings, ChatOpenAI
from langchain_community.vectorstores import Chroma
from langchain.prompts import PromptTemplate
from langchain_core.output_parsers import StrOutputParser

# ==================== 2. 加载文档 ====================
loader = PyPDFLoader("knowledge_base.pdf")
documents = loader.load()
print(f"加载了 {len(documents)} 页文档")

# ==================== 3. 切分文档 ====================
splitter = RecursiveCharacterTextSplitter(
    chunk_size=500,
    chunk_overlap=50
)
chunks = splitter.split_documents(documents)
print(f"切分后得到 {len(chunks)} 个文本块")

# ==================== 4. 创建向量数据库 ====================
embeddings = OpenAIEmbeddings(model="text-embedding-3-small")
vectorstore = Chroma.from_documents(
    documents=chunks,
    embedding=embeddings,
    persist_directory="./chroma_db"
)
print("向量数据库创建完成")

# ==================== 5. 构建检索器 ====================
retriever = vectorstore.as_retriever(
    search_type="similarity",
    search_kwargs={"k": 5}
)

# ==================== 6. 定义提示词 ====================
template = """基于以下上下文回答问题。如果上下文中没有答案，请如实说明。

上下文：
{context}

问题：{question}

答案："""

prompt = PromptTemplate(
    template=template,
    input_variables=["context", "question"]
)

# ==================== 7. 初始化 LLM ====================
llm = ChatOpenAI(
    model="gpt-4o",
    temperature=0
)

# ==================== 8. 组装 RAG 链 ====================
def format_docs(docs):
    return "\n\n".join(
        f"[文档{i+1}] {doc.page_content}" 
        for i, doc in enumerate(docs)
    )

rag_chain = (
    {
        "context": (lambda x: x) | retriever | format_docs,
        "question": RunnablePassthrough()
    }
    | prompt
    | llm
    | StrOutputParser()
)

# ==================== 9. 查询 ====================
question = "请介绍一下公司的主要产品"
response = rag_chain.invoke(question)
print(f"\n问题：{question}")
print(f"回答：{response}")
```

### 高级特性

#### 对话式 RAG (Conversational RAG)

```python
from langchain_core.messages import HumanMessage, AIMessage
from langchain_core.runnables import RunnableLambda

# 对话历史存储
chat_history = []

def get_history_aware_retriever(retriever, llm):
    """创建能感知对话历史的检索器"""
    
    def combine_history_fn(q, chat_history):
        # 将对话历史和当前问题组合
        history_text = "\n".join(
            f"用户: {h.content}" if isinstance(h, HumanMessage) else f"AI: {h.content}"
            for h in chat_history[-5:]  # 只取最近5轮
        )
        return f"对话历史：\n{history_text}\n\n当前问题：{q}"
    
    return retriever | RunnableLambda(
        lambda q: combine_history_fn(q, chat_history)
    ) | embeddings.embed_query

# 在对话中使用
def chat(question):
    global chat_history
    
    # 检索相关上下文
    docs = retriever.get_relevant_documents(question)
    context = format_docs(docs)
    
    # 生成回答
    response = llm.invoke(prompt.format(context=context, question=question))
    
    # 更新历史
    chat_history.append(HumanMessage(content=question))
    chat_history.append(AIMessage(content=response.content))
    
    return response.content
```

#### 带源文档返回

```python
from langchain_core.runnables import RunnableBranch

# 返回答案和来源
def rag_with_sources(question):
    # 检索
    docs = retriever.get_relevant_documents(question)
    context = format_docs(docs)
    
    # 生成
    response = llm.invoke(prompt.format(context=context, question=question))
    
    return {
        "answer": response.content,
        "sources": [
            {
                "content": doc.page_content[:200] + "...",
                "source": doc.metadata.get("source", "unknown"),
                "page": doc.metadata.get("page", "unknown")
            }
            for doc in docs
        ]
    }

# 使用
result = rag_with_sources("公司成立于哪一年？")
print(f"答案: {result['answer']}")
print(f"来源: {result['sources']}")
```

### 最佳实践

| 方面 | 建议 |
|------|------|
| **切分策略** | 使用 `RecursiveCharacterTextSplitter`，chunk_size=500-1000，overlap=50-100 |
| **检索数量** | k=5~10，过多会引入噪音，过少可能遗漏重要信息 |
| **Temperature** | RAG场景必须设为0，保证答案准确性 |
| **上下文利用** | 在提示词中明确要求模型引用具体的文档编号 |
| **错误处理** | 当检索结果置信度低时，提示模型"信息不足"而非编造 |
| **评估** | 使用 RAGAS 等框架持续评估检索和生成质量 |

### 常见问题排查

```python
# 问题1：检索不到相关内容
# 解决：检查embedding模型是否与文档语言匹配

# 问题2：生成答案不准确
# 解决：
# 1. 调低temperature到0
# 2. 优化chunk_size，找到语义完整的最优大小
# 3. 尝试MMR检索策略

# 问题3：上下文窗口溢出
# 解决：
# 1. 减小chunk_size
# 2. 限制检索返回的文档数量
# 3. 使用上下文压缩器
```

---

### 相关资源

- [LangChain 官方文档](https://python.langchain.com)
- [LangChain GitHub](https://github.com/langchain-ai/langchain)
- [RAGAS 评估框架](https://github.com/explodinggradients/ragas)

### Function Call

Function Call（函数调用）是 LLM 的核心能力之一，它让模型能够**主动调用外部工具和函数**，从而突破 LLM 知识截止日期和计算能力的限制。在 RAG 系统中，Function Call 可以让模型根据问题动态选择检索策略、调用 API、或执行特定操作。

#### 1. 什么是 Function Call？

```mermaid
sequenceDiagram
    participant User as 用户
    participant LLM as 大语言模型
    participant Tool as 外部工具/API

    User->>LLM: 用户问题
    LLM->>LLM: 分析问题，决定调用工具
    LLM-->>User: 函数调用请求
    User->>Tool: 执行工具函数
    Tool-->>User: 返回执行结果
    User->>LLM: 传入工具结果
    LLM->>LLM: 综合上下文生成回答
    LLM-->>User: 最终答案
```

**核心流程：**
1. 模型分析用户问题，判断是否需要调用工具
2. 模型生成结构化的函数调用请求（JSON 格式）
3. 程序执行函数，返回结果
4. 模型结合结果生成最终回答

#### 2. 为什么 RAG 需要 Function Call？

| 场景 | 传统 RAG 的局限 | Function Call 能解决的问题 |
|------|-----------------|--------------------------|
| **多知识库查询** | 只能查一个向量库 | 动态选择查询哪个知识库 |
| **实时数据** | 受限于训练数据 | 调用天气 API、股票 API 等实时数据 |
| **复杂推理** | 一次性生成答案 | 分步推理，每步可调用工具验证 |
| **精确操作** | 只生成文本 | 执行数据库查询、文件操作等 |

#### 3. 在 LangChain 中定义工具

##### 3.1 使用 `@tool` 装饰器（推荐方式）

```python
from langchain_core.tools import tool
from langchain_openai import ChatOpenAI

# ===== 基础工具定义 =====
@tool
def search_knowledge_base(query: str) -> str:
    """
    在知识库中搜索相关信息。

    Args:
        query: 搜索查询词

    Returns:
        搜索结果列表
    """
    # 这里是实际的搜索逻辑
    # 可以连接向量数据库、搜索引擎等
    results = vectorstore.similarity_search(query, k=5)
    return "\n".join([f"- {doc.page_content}" for doc in results])

@tool
def get_weather(city: str) -> str:
    """
    获取指定城市的天气信息。

    Args:
        city: 城市名称（中文）

    Returns:
        天气情况描述
    """
    # 调用天气 API
    weather_data = {
        "北京": "晴，25°C",
        "上海": "多云，28°C",
        "广州": "雷阵雨，30°C"
    }
    return weather_data.get(city, f"未找到 {city} 的天气信息")

@tool
def calculate(expression: str) -> str:
    """
    执行数学计算。

    Args:
        expression: 数学表达式，如 "2 + 3 * 5"

    Returns:
        计算结果
    """
    try:
        result = eval(expression)
        return str(result)
    except Exception as e:
        return f"计算错误: {e}"
```

##### 3.2 使用 `StructuredTool`（复杂参数场景）

```python
from langchain_core.tools import StructuredTool
from pydantic import BaseModel, Field

# 定义工具的输入schema
class SearchInput(BaseModel):
    query: str = Field(description="搜索查询词")
    top_k: int = Field(default=5, description="返回结果数量")
    category: str = Field(default="general", description="知识库类别")

class DateInfoInput(BaseModel):
    year: int = Field(description="年份，如 2024")
    month: int = Field(description="月份，1-12")
    day: int = Field(description="日期，1-31")

def search_with_filter(query: str, top_k: int, category: str) -> str:
    """带过滤条件的知识库搜索"""
    return f"在 {category} 类知识库中搜索 '{query}'，返回 {top_k} 条结果"

search_tool = StructuredTool(
    name="search_with_filter",
    description="在特定类别的知识库中进行带过滤条件的搜索",
    args_schema=SearchInput,
    func=search_with_filter
)

def get_date_info(year: int, month: int, day: int) -> str:
    """获取指定日期的信息"""
    from datetime import datetime
    try:
        date = datetime(year, month, day)
        return f"{year}年{month}月{day}日是 {date.strftime('%A')}"
    except ValueError:
        return "日期无效"

date_tool = StructuredTool(
    name="get_date_info",
    description="查询某个日期是星期几",
    args_schema=DateInfoInput,
    func=get_date_info
)
```

#### 4. 绑定工具到 LLM

```python
from langchain_openai import ChatOpenAI
from langchain_core.messages import HumanMessage
from langchain_core.utils.function_calling import convert_to_openai_function

# ===== 初始化 LLM =====
llm = ChatOpenAI(
    model="gpt-4o",           # Function Call 需要支持该特性的模型
    temperature=0,
    base_url="https://dashscope.aliyuncs.com/compatible-mode/v1",
    api_key="your-api-key"
)

# ===== 方式一：bind_functions（推荐）=====
# 直接绑定工具列表
tools = [search_knowledge_base, get_weather, calculate]
llm_with_tools = llm.bind_functions(functions=tools)

# ===== 方式二：bind_tools（LangChain 推荐方式）=====
# 自动将工具转换为模型支持的格式
llm_with_tools = llm.bind_tools(tools=tools)

# ===== 查看绑定后的工具定义 =====
print("可用的工具:")
for t in tools:
    print(f"  - {t.name}: {t.description}")
```

#### 5. 完整调用流程

```python
from langchain_openai import ChatOpenAI
from langchain_core.messages import HumanMessage, ToolMessage
from langchain_core.tools import tool

# ==================== 定义工具 ====================
@tool
def search_products(query: str) -> str:
    """搜索产品数据库"""
    products = {
        "手机": "iPhone 15 Pro, 华为Mate 60, 小米14",
        "电脑": "MacBook Pro, ThinkPad X1, Dell XPS",
        "平板": "iPad Pro, 华为MatePad, 小米平板"
    }
    for key, value in products.items():
        if key in query:
            return f"相关产品: {value}"
    return "未找到相关产品"

@tool
def get_product_price(product_name: str) -> str:
    """查询产品价格"""
    prices = {
        "iPhone 15 Pro": "8999元",
        "MacBook Pro": "14999元",
        "iPad Pro": "7999元"
    }
    return f"{product_name} 价格: {prices.get(product_name, '价格待查询')}"

# 绑定工具
tools = [search_products, get_product_price]
llm = ChatOpenAI(model="gpt-4o").bind_tools(tools)

# ==================== 执行对话 ====================
def chat_with_tools(user_message: str):
    """带工具调用的对话函数"""

    messages = [
        HumanMessage(content=user_message)
    ]

    # 第一次调用：模型决定是否调用工具
    response = llm.invoke(messages)

    # 如果有工具调用
    while response.tool_calls:
        print(f"🔧 模型调用工具: {response.tool_calls}")

        # 记录助手的消息
        messages.append(response)

        # 执行每个工具调用
        for tool_call in response.tool_calls:
            tool_name = tool_call["name"]
            tool_args = tool_call["args"]

            # 找到对应的工具并执行
            for t in tools:
                if t.name == tool_name:
                    result = t.invoke(tool_args)
                    print(f"📤 工具 '{tool_name}' 返回: {result}")

                    # 将工具结果添加为 ToolMessage
                    messages.append(
                        ToolMessage(
                            content=str(result),
                            tool_call_id=tool_call["id"]
                        )
                    )
                    break

        # 再次调用模型，传入工具结果
        response = llm.invoke(messages)

    # 最终回复
    messages.append(response)
    print(f"\n💬 最终回答: {response.content}")
    return response.content

# ==================== 测试 ====================
print("=" * 50)
chat_with_tools("手机有哪些推荐？")
print("=" * 50)
chat_with_tools("iPhone 15 Pro 多少钱？")
```

#### 6. 在 RAG 中使用 Function Call

##### 6.1 Router（路由）功能

根据用户问题自动选择合适的知识库或工具：

```python
from enum import Enum
from langchain_core.output_parsers import JsonOutputParser
from pydantic import BaseModel

# ===== 定义路由 schema =====
class RouteQuery(BaseModel):
    """路由决策输出"""
    destination: str = Field(
        description="目标知识库: product_kb(产品知识库), tech_kb(技术文档), faq_kb(常见问题)"
    )
    reason: str = Field(description="选择该知识库的原因")

# ===== 路由工具 =====
@tool
def route_to_knowledge_base(query: str) -> str:
    """根据用户问题路由到合适的知识库"""
    pass  # 由 LLM 使用 JSON 输出

@tool
def search_product_kb(query: str) -> str:
    """搜索产品知识库"""
    docs = product_vectorstore.similarity_search(query, k=3)
    return "\n\n".join([doc.page_content for doc in docs])

@tool
def search_tech_kb(query: str) -> str:
    """搜索技术文档知识库"""
    docs = tech_vectorstore.similarity_search(query, k=3)
    return "\n\n".join([doc.page_content for doc in docs])

@tool
def search_faq_kb(query: str) -> str:
    """搜索常见问题知识库"""
    docs = faq_vectorstore.similarity_search(query, k=3)
    return "\n\n".join([doc.page_content for doc in docs])

# ===== 带路由的 RAG 链 =====
from langchain_openai import ChatOpenAI
from langchain_core.prompts import ChatPromptTemplate
from langchain_core.output_parsers import StrOutputParser

llm = ChatOpenAI(model="gpt-4o", temperature=0)

# 系统提示词，让模型作为路由
router_system = """你是一个智能路由助手。根据用户问题，决定应该使用哪个知识库：
- product_kb: 产品相关问题（价格、功能、规格等）
- tech_kb: 技术问题（安装、配置、开发等）
- faq_kb: 常见问题解答

只输出一个词：product_kb、tech_kb 或 faq_kb"""

router_prompt = ChatPromptTemplate.from_messages([
    ("system", router_system),
    ("human", "{question}")
])

# 带路由的完整 RAG 链
def router_chain(question: str):
    # 1. 路由决策
    route = llm.invoke(router_prompt.format(question=question))
    destination = route.content.strip()

    print(f"🎯 路由到: {destination}")

    # 2. 根据路由选择对应的搜索工具
    kb_tools = {
        "product_kb": search_product_kb,
        "tech_kb": search_tech_kb,
        "faq_kb": search_faq_kb
    }

    search_tool = kb_tools.get(destination, search_product_kb)

    # 3. 执行搜索
    context = search_tool.invoke(question)

    # 4. 生成回答
    answer_prompt = ChatPromptTemplate.from_messages([
        ("system", "基于以下上下文回答用户问题，只使用提供的信息："),
        ("human", "上下文：{context}\n\n问题：{question}")
    ])

    answer = llm.invoke(answer_prompt.format(context=context, question=question))
    return answer.content

# 测试
print(router_chain("这款手机支持5G吗？"))  # -> product_kb
print(router_chain("如何安装Python？"))     # -> tech_kb
```

##### 6.2 带验证的 RAG

使用 Function Call 验证检索结果：

```python
from langchain_core.tools import tool
from pydantic import BaseModel, Field

# ===== 验证工具 =====
class CitationClaim(BaseModel):
    """需要验证的引用声明"""
    claim: str = Field(description="模型生成的声明内容")
    doc_index: int = Field(description="声称来源的文档索引")

@tool
def verify_claim(claim: str, doc_index: int) -> str:
    """
    验证模型生成的声明是否能在原文中找到依据。

    Args:
        claim: 需要验证的声明
        doc_index: 声称的文档索引

    Returns:
        验证结果：verified(已验证) / not_found(未找到) / partial(部分匹配)
    """
    # 获取对应文档
    if doc_index >= len(current_docs):
        return "文档索引无效"

    doc = current_docs[doc_index]

    # 简单验证：检查声明中的关键词是否在文档中
    keywords = claim.split()[:5]  # 取前5个词
    matches = sum(1 for kw in keywords if kw in doc.page_content)

    if matches >= len(keywords) * 0.6:
        return "verified"
    elif matches > 0:
        return "partial"
    else:
        return "not_found"

# ===== 带自我验证的 RAG 链 =====
def rag_with_verification(question: str) -> dict:
    """
    带验证的 RAG 流程：
    1. 检索相关文档
    2. 生成初步答案
    3. 验证答案中的声明
    4. 返回经过验证的答案和来源
    """
    global current_docs

    # Step 1: 检索
    current_docs = retriever.get_relevant_documents(question)

    # Step 2: 生成答案（让模型输出结构化的引用）
    verification_prompt = """
    基于以下上下文回答问题。

    上下文：
    {context}

    问题：{question}

    请按以下格式回答：
    1. 答案内容
    2. 引用来源：在答案后用 [来源X] 标注，X 是上下文中的文档编号

    示例：「该公司成立于2020年 [来源1]」
    """

    response = llm.invoke(verification_prompt.format(
        context="\n".join([f"[来源{i}]: {d.page_content}" for i, d in enumerate(current_docs)]),
        question=question
    ))

    # Step 3: 返回结果（实际应用中可进一步验证每个引用）
    return {
        "answer": response.content,
        "sources": [
            {"index": i, "content": doc.page_content[:200]}
            for i, doc in enumerate(current_docs)
        ]
    }
```

#### 7. Tool Use 与 Agent 的关系

```mermaid
flowchart TB
    subgraph 层次关系
        A[Function Call<br/>基础能力] --> B[Tool Use<br/>工具使用]
        B --> C[Agent<br/>智能代理]
    end

    subgraph 功能对比
        A1[定义工具] --> A2[绑定到LLM]
        A2 --> A3[单次调用]

        B1[定义工具] --> B2[编排流程]
        B2 --> B3[循环调用]

        C1[定义工具] --> C2[自主决策]
        C2 --> C3[多步推理]
        C3 --> C4[自我纠错]
    end

    style A fill:#e3f2fd
    style B fill:#fff3e0
    style C fill:#e8f5e9
```

| 层次 | 说明 | 适用场景 |
|------|------|----------|
| **Function Call** | 最基础，LLM 输出函数调用，程序执行 | 简单的一次性工具调用 |
| **Tool Use** | 工具编排，支持循环调用 | 需要多次工具交互的场景 |
| **Agent** | 自主决策 + 规划 + 记忆 | 复杂任务自动化 |

#### 8. 最佳实践

```python
# ===== 工具定义的最佳实践 =====

# ✅ 好的工具定义
@tool
def get_customer_order(customer_id: str, order_id: str) -> str:
    """
    获取客户订单详情。

    Args:
        customer_id: 客户ID，从用户消息中提取
        order_id: 订单ID，从用户消息中提取

    Returns:
        订单详情JSON字符串
    """
    pass

# ❌ 避免这样的定义
@tool
def get_order(info: str):
    """获取订单信息"""
    pass

# ===== 工具描述的最佳实践 =====

# ✅ 具体、明确
@tool
def search_weather(city: str, date: str = "今天") -> str:
    """
    查询指定城市在指定日期的天气。

    Args:
        city: 城市名称，必须是有效的中文城市名
        date: 日期，格式为 YYYY-MM-DD，默认为今天

    Returns:
        包含温度、天气状况、湿度等的描述字符串
    """
    pass

# ❌ 模糊、笼统
@tool
def weather(query: str):
    """查询天气"""
    pass

# ===== 处理工具执行错误 =====

def safe_tool_call(tool, args):
    """安全的工具调用包装"""
    try:
        return tool.invoke(args)
    except Exception as e:
        return f"工具执行失败: {str(e)}"
```

#### 9. 常见问题排查

```python
# 问题1：模型不调用工具
# 解决：检查工具描述是否清晰，temperature 是否过高

# 问题2：工具参数格式错误
# 解决：使用 Pydantic schema 定义参数

# 问题3：循环调用不停止
# 解决：设置最大调用次数限制

# 示例：带限制的循环调用
def limited_tool_call(messages, max_calls=5):
    call_count = 0

    while call_count < max_calls:
        response = llm.invoke(messages)

        if not response.tool_calls:
            break

        messages.append(response)

        for tool_call in response.tool_calls:
            tool_result = execute_tool(tool_call)
            messages.append(ToolMessage(
                content=str(tool_result),
                tool_call_id=tool_call["id"]
            ))

        call_count += 1

    return messages[-1].content
```

---

### 相关资源

- [LangChain Tools 文档](https://python.langchain.com/docs/concepts/tools)
- [Function Calling 指南](https://python.langchain.com/docs/how_to/tool_calling/)
- [OpenAI Function Calling](https://platform.openai.com/docs/guides/function-calling)

