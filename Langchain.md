

# Langchain

## 什么是LangChain?

**LangChain 是一个"胶水框架"，帮你把大语言模型（LLM）和其他工具粘在一起，构建完整的应用程序。**

```mermaid
graph LR
    subgraph 乐高积木
        A[基础积木块] --> B[拼接方式]
        B --> C[成品模型]
    end
    
    subgraph LangChain
        D[组件] --> E[Chain 链]
        E --> F[应用程序]
    end
    
    A -.对应.-> D
    B -.对应.-> E
    C -.对应.-> F
```

**LangChain 能做什么？**

```mermaid
mindmap
  root((LangChain<br/>应用))
    智能聊天机器人
    文档问答系统 RAG
    搜索引擎增强
    数据分析助手
    自主 Agent
    内容生成流水线
```



## LangChain的核心组件

```mermaid
flowchart TB
    subgraph 输入
        A[用户输入]
        B[Prompt 模板]
    end
    
    subgraph 核心
        C[LLM 模型]
        D[Chain 链]
        E[Memory 记忆]
    end
    
    subgraph 扩展
        F[Agent 代理]
        G[Tools 工具]
        H[Vector Store 向量库]
    end
    
    subgraph 输出
        I[最终结果]
    end
    
    A --> D
    B --> D
    D --> C
    E -.-> D
    C --> D
    D --> F
    F --> G
    H -.-> D
    D --> I
```



### **核心概念：模型包装器**

| 序号 | 模型类型     | 英文名称        | 主要用途                                                     |
| ---- | ------------ | --------------- | ------------------------------------------------------------ |
| 1    | 非对话模型   | LLM             | 主要用于文本补全（Text Completion），输入一段文本，模型预测后续内容。 |
| 2    | 对话聊天模型 | Chat Model      | 专为对话设计，输入是消息列表（系统消息、用户消息等），输出是回复消息。（我们之前课程用的 Qwen 就属于这一类） |
| 3    | 文本嵌入模型 | Embedding Model | （图片重点标记） 将文本转换为向量（数字列表），用于计算文本之间的相似度。 |

### 学习前置

最好在最开始前就安装好对应的框架和依赖

```shell
pip install langchain langchain-openai python-dotenv
```

>*python-dotenv 用于从 .env 文件加载 API Key，这是管理敏感信息的最佳实践*

#### 配置API Key

以千问为例子







### **2.1 大语言模型**

```python
from langchain_community.chat_models import QwenChat

# 初始化 Qwen 模型
llm = QwenChat(
    model_name="qwen-plus",
    temperature=0.7,      # 0-2，越高越有创造性
    max_tokens=1000       # 最大输出 token 数
)
```

```python
import os

from dotenv import load_dotenv
from langchain.chat_models import init_chat_model
from langchain_community.chat_models import ChatTongyi
from langchain_openai import ChatOpenAI

load_dotenv()

#1. 创建模型的客户端，访问基于 openai 规范的模型
# api_key 大模型的 api key, model 模型名称，base_url 模型服务地址
model = ChatOpenAI(
    model="qwen-turbo",
    base_url="https://dashscope.aliyuncs.com/compatible-mode/v1",
)
#1.2 其他方式,不是基于 openai 规范的模型
#model = init_chat_model(api_key=os.getenv("DASHSCOPE_API_KEY"), model_provider="qwen-turbo")
#1.3 基于某个平台的模型访问
#model = ChatTongyi()

#2. 构建提示词，访问模型
prompt = """
你是谁
"""
response = model.invoke(prompt)
#3. 获取结果
print("LLM 输出:", response.content)

```





## LangChain应用程序开发,提示词模板,输出解析器



prompt提示词模板

```python
from dotenv import load_dotenv
from langchain_community.chat_models import ChatTongyi
from langchain_core.prompts import PromptTemplate


load_dotenv()
model = ChatTongyi()
# 构建提示词，访问模型
prompt = PromptTemplate(template="你是一个翻译助手,请将以下内容翻译成{language}:{text}")

formatted_prompt = prompt.format(language="英文", text="你好，请用英文介绍你自己")


response = model.invoke(formatted_prompt)
print("LLM 输出:", response.content)
```



### Chat提示词模板

```python
from dotenv import load_dotenv
from langchain_community.chat_models import ChatTongyi
from langchain_core.prompts import ChatPromptTemplate

load_dotenv()
model = ChatTongyi()
prompt = ChatPromptTemplate.from_messages([
    ("system", "你是一个翻译助手,请将以下内容翻译成{language}:{text}"),
    ("human", "{text}")
])

formatted_prompt = prompt.format(language="英文", text="你好，请用英文介绍你自己")

response = model.invoke(formatted_prompt)
print(response.content)
```

### 少样本提示词模板

在 LangChain 中，少样本（Few-Shot）提示词模板的核心作用是给大模型提供少量参考示例，引导模型按照指定格式、逻辑完成任务（如翻译、分类、格式转换、推理等）。官方提供了两类主流实现，分别适配不同的模型类型。

#### 核心参数

| 参数                | 说明                                                         |
| :------------------ | :----------------------------------------------------------- |
| `examples`          | 少样本示例列表，每个元素为字典，键与示例模板的变量一一对应   |
| `example_prompt`    | 单个示例的格式化模板（`PromptTemplate` 对象），定义单条示例的渲染格式 |
| `prefix`            | 所有示例前的前缀文本，通常放置任务总指令                     |
| `suffix`            | 所有示例后的后缀文本，包含最终用户输入的占位变量             |
| `input_variables`   | 最终调用模板时需要传入的动态变量名列表                       |
| `example_separator` | 示例之间的分隔符，默认为 `\n\n`                              |

 “英文反义词生成”

```python
from langchain_core.prompts import FewShotPromptTemplate, PromptTemplate

# 1. 准备少样本示例
examples = [
    {"word": "tall", "antonym": "short"},
    {"word": "fast", "antonym": "slow"},
    {"word": "happy", "antonym": "sad"},
]

# 2. 定义单个示例的渲染模板
example_prompt = PromptTemplate(
    input_variables=["word", "antonym"],
    template="单词：{word}\n反义词：{antonym}"
)

# 3. 构建少样本提示模板
few_shot_prompt = FewShotPromptTemplate(
    examples=examples,
    example_prompt=example_prompt,
    prefix="请给出以下英文单词的反义词：",
    suffix="单词：{input_word}\n反义词：",
    input_variables=["input_word"],
    example_separator="\n\n"
)

# 4. 调用生成最终提示
prompt = few_shot_prompt.invoke({"input_word": "big"})
print(prompt.to_string())
```

```python
from dotenv import load_dotenv
from langchain_core.prompts import ChatPromptTemplate, FewShotChatMessagePromptTemplate
from langchain_openai import ChatOpenAI

load_dotenv()
LLM = ChatOpenAI(
    model = "qwen-turbo",
    base_url = "https://dashscope.aliyuncs.com/compatible-mode/v1",
)

# 1. 准备少样本示例
examples = [
    {"input": "北京天气怎么样", "output": "北京市"},
    {"input": "南京下雨吗", "output": "南京市"},
    {"input": "武汉热吗", "output": "武汉市"},
]

# 2. 定义单条示例的消息模板
example_prompt = ChatPromptTemplate.from_messages([
    ("human", "{input}"),
    ("ai", "{output}"),
])

# 3. 构建少样本聊天提示模板
few_shot_chat_prompt = FewShotChatMessagePromptTemplate(
    examples=examples,
    example_prompt=example_prompt,
)

# 4. 组装最终聊天提示（系统指令 + 少样本 + 最终提问）
final_prompt = ChatPromptTemplate.from_messages([
    ("system", "你是地名提取助手，从用户问题中提取出对应的城市名，只输出城市名。"),
    few_shot_chat_prompt,
    ("human", "{user_input}"),
])

# 5. 调用生成结构化消息
messages = final_prompt.invoke({"user_input": "天津会下雨吗?"})
response = LLM.invoke(messages)
print(response)
```

### 半格式化提示词模板

**半格式化提示词模板（Partial Prompt Template）** 也叫部分填充模板，通过 `.partial()` 方法实现，核心是**提前固化一部分变量，剩余变量留到运行时动态传入**，最终返回一个新的模板对象。它非常适合复用固定参数、拆分配置层与业务逻辑，减少重复传参。

所有 LangChain 提示词模板（字符串模板、聊天模板）都支持 `.partial()` 方法：

1. 传入需要提前填充的变量（固定值或无参函数）
2. 返回一个新的模板，已填充变量被固化，仅保留剩余未填充变量
3. 最终调用时，只需传入剩余的动态变量即可



实际上就是变量

固定值传输

**提前把角色、任务类型等固定参数填好，业务调用只传核心输入。**

```python
from langchain_core.prompts import PromptTemplate

# 原始完整模板：包含2个变量
base_prompt = PromptTemplate(
    input_variables=["task", "input_text"],
    template="你是一个{task}助手，请处理以下内容：\n{input_text}\n请严格按要求输出，不要多余解释。"
)

# 半格式化：提前填充 task 变量，仅保留 input_text 作为动态输入
city_extract_prompt = base_prompt.partial(task="地名提取")

# 调用时只需传入剩余变量
result = city_extract_prompt.invoke({"input_text": "天津明天会下雨吗"})
print(result.to_string())
```

动态函数预填充

**每次渲染模板时自动执行获取最新值，适合注入当前时间、请求 ID 等动态公共字段。**

```python
```

