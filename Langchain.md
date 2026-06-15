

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



Chat提示词模板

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

少样本提示词模板

```python
```

