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
- **检索后 (Post-Retrieval)：** 核心是 **重排序 (Reranking)**。先粗选出 100 条，再\
- 用更精密的模型选出最相关的 3 条喂给 AI。

### 3. 模块化 RAG (Modular RAG) 🧩

这是 2025-2026 年的主流，它不再是死板的线性流程，而是像乐高一样可以自由组合。

- **搜索模块：** 不止搜向量库，还可以搜搜索引擎、数据库 SQL。
- **内存模块：** 记住你之前的提问，让对话有连贯性。
- **对齐模块：** 自动检查 AI 生成的内容是否真的能在原文中找到依据（防幻觉）。

### 4. 代理型 RAG (Agentic RAG) 🤖

这是目前最“聪明”的形态。AI 不再是被动接收资料，而是变成了一个**调查员（Agent）**。

- **多轮判断：** AI 发现检索到的资料不够，会自己决定：“不对，我得换个关键词再搜一遍。”
- **多路搜索：** 它会同时去查维基百科、公司内网和技术文档，最后自己汇总。