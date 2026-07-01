# Agent

AI Agent 称为智能体，本质是自动执行任务的程序，核心在于让模型不只回答问题，而是按步骤完成动作。

**AI Agent（人工智能代理）** 是一个能够感知环境、进行决策并执行行动，以达成特定目标的智能软件实体，它不仅仅是回答问题的聊天机器人，更是能够动手做事的智能执行者。

## agent是什么

**Agent = LLM (大脑) + Planning (规划) + Tool use (执行) + Memory (记忆)。**

传统的软件程序遵循固定的指令流程：**输入 → 处理 → 输出**，而 AI Agent 则更像一个有自主性的**员工**，它能够：

- **理解任务目标**：明白你想要什么结果
- **制定计划**：思考如何达成目标
- **使用工具**：调用各种资源和 API
- **自我调整**：根据反馈优化策略
- **持续执行**：直到完成任务或遇到无法解决的问题

**agent结构由三块组成:**

- **目标：**明确任务意图
- **逻辑：**按规则拆成可执行步骤
- **工具：**通过代码或 API 让步骤落地

**运行方式:**

- 接收输入
- 判断当前任务
- 调用对应工具执行
- 返回结果
- 保留必要上下文
- 支持多轮连续操作
- 遇阻时调整执行步骤

简单与案例展示：

```python
import requests  

class WeatherAgent():
    def __init__(self):
        self.memory = []
        # 修复：工具键名与函数名保持一致，避免调用时报 KeyError
        self.tools = {
            'get_weather': self.get_weather_api,
            'generate_advice': self.generate_advice
        }

    # 工具1：调用天气API
    def get_weather_api(self, city):
        """调用外部天气API获取数据"""
        print(f"[Agent 行动] 正在查询{city}的天气......")
        # 模拟API返回数据
        mock_data = {'city': city, 'temp': 22, 'condition': '晴朗', 'wind': '3级'}
        return mock_data

    # 工具2：根据天气给出穿衣建议
    def generate_advice(self, weather_data):
        """根据天气给出相应的穿衣意见"""
        temp = weather_data['temp']
        condition = weather_data['condition']
        wind = weather_data['wind']
        advice = f"当前{weather_data['city']}气温{temp}℃，天气{condition}，风力{wind}。"

        if temp > 25:
            advice += "建议穿短袖、薄外套，注意防晒。"
        elif temp > 15:
            advice += "建议穿长袖T恤，搭配薄外套。"
        else:
            advice += "建议穿毛衣，加厚外套。"

        return advice

    # 主执行逻辑
    def run(self, user_input):
        """解析用户目标并执行任务"""
        print(f"[用户的命令] {user_input}")

        # 步骤1：规划 - 从指令中提取关键信息
        if "天气" in user_input and "北京" in user_input:
            city = "北京"
        else:
            return "请告诉我您想查询哪一个城市的天气？"

        # 步骤2：行动 - 调用工具获取天气
        # 修复：统一变量名，原代码误用未定义的 weather_info
        weather_data = self.tools['get_weather'](city)
        self.memory.append({'step': 'fetched_weather', 'data': weather_data})  # 存入记忆

        # 步骤3：行动 - 调用工具生成建议
        final_advice = self.tools['generate_advice'](weather_data)
        self.memory.append({'step': 'generate_advice', 'data': final_advice})

        # 步骤4：输出结果
        return final_advice


if __name__ == "__main__":
    agent = WeatherAgent()
    result = agent.run("我想知道北京的天气，该怎么穿衣服")
    print("\n最终结果：", result)
    # 打印Agent记忆，查看执行过程
```

### Agent 与传统 AI 模型的区别

| 维度         | 传统 AI 模型         | AI Agent                   |
| :----------- | :------------------- | :------------------------- |
| **交互方式** | 单次输入输出         | 多轮对话、持续交互         |
| **决策能力** | 基于输入直接推理     | 规划、反思、迭代优化       |
| **工具使用** | 无法主动调用外部工具 | 可调用搜索、计算器、API 等 |
| **记忆机制** | 仅限当前上下文       | 短期+长期记忆              |
| **目标导向** | 完成单一预测任务     | 完成复杂目标               |
| **错误处理** | 输出即结束           | 可自我纠错、重试           |



### 核心模式：从 Prompt 到 Reasoning Loop

普通的 LLM 只是 **One-shot（一次性）** 的响应，而 Agent 的核心在于 **Iterative（迭代）**。

**ReAct 模式 (Reason + Act)** 是目前最主流的 Agent 推理逻辑：

1. **Thought (思考)：** 模型描述当前要做什么，为什么要这么做。
2. **Action (行动)：** 模型选择一个工具（如：`Google Search`）。
3. **Observation (观察)：** 模型读取工具返回的结果。
4. **Repeat (循环)：** 重复上述步骤，直到得出最终答案。



### AI Agent 核心组件

如果把一个 AI Agent 比作一家**智能餐厅**，它是怎么把你的需求变成菜品端上来的呢？这离不开它的四大核心组件：**大脑、工具、记忆、规划**。

#### **大脑：（LLM）**

负责听懂点单、判定目标、决定顺序，是餐厅的指挥中心。

这是 Agent 最核心的部分（比如 GPT-4、Claude、DeepSeek、通义千问）。

它负责**听懂**你想吃什么（理解意图）。

它负责**指挥**其他人干活（决策）。

如果没有它，整个餐厅就瘫痪了。

**大脑做的三件核心事**

| 能力         | 说明                                                 | 对应餐厅类比               |
| :----------- | :--------------------------------------------------- | :------------------------- |
| 意图理解     | 解析用户输入，明确目标是什么                         | 听懂顾客点了什么           |
| 推理决策     | 综合上下文和记忆，判断下一步该做什么                 | 主厨决定先处理哪道菜       |
| 工具调用判断 | 判断是否需要调用外部工具，选择哪个工具、传入什么参数 | 决定用哪口锅、让谁去买食材 |

> 大脑的"智力天花板"决定了整个 Agent 的上限。同一套工具和规划框架，接入能力更强的基础模型，任务完成质量往往有质的飞跃。

#### **工具：（Function）**

- 负责实际动手，包括切配、烹饪、采购等动作，把决策转成可执行操作。

这一块需要大量的代码实现，总体来说也可以分成四类：

| 类别         | 常见工具                                 | 作用                                    |
| :----------- | :--------------------------------------- | :-------------------------------------- |
| **信息获取** | 联网搜索、网页抓取、文档读取、数据库查询 | 获取 Agent 自身知识之外的实时或专业信息 |
| **计算执行** | 代码解释器、数学计算引擎、沙箱环境       | 处理需要精确计算或程序逻辑的任务        |
| **内容生成** | 图像生成、语音合成、文档导出             | 产出非文本形式的内容                    |
| **系统交互** | API 接口、邮件、日历、文件操作、消息发送 | 与外部系统、服务和真实世界进行交互      |

可以类比我们最常见到的工具来看：

**联网搜索**：信息获取

**代码解释器**：计算执行

**画图工具**：内容生成

**API 接口**：系统交互

实际上这一层主要是函数的调用：

**函数调用（Function Calling）：**开发者预先定义工具的名称与参数说明，模型在推理时会以结构化 JSON 的形式输出"我要调用哪个工具、传什么参数"，由外部程序负责真正执行并把结果返回给模型。



#### **记忆：（Embedding）**

负责记录顾客偏好、当前步骤、已处理内容，保证流程不混乱、不重复。

Agent 的记忆分为以下几种类型：

- **短期记忆（In-Context Memory）**：即当前对话的上下文窗口。记住刚才你说了啥（比如你刚点了鱼，下一句说"要微辣"，它知道是指鱼）。受限于模型的上下文长度，通常在 8K 到 200K token 之间。
- **长期记忆（External Memory）**：记住你的长期偏好（比如你是素食主义者，或者你的家庭住址）。通常通过**向量数据库**（如 Pinecone、Milvus、Chroma）实现持久化存储。
- **情节记忆（Episodic Memory）**：对历史任务执行过程的记录，包括"上次遇到这种情况我是怎么处理的"，帮助 Agent 从过去的经验中学习。
- **语义记忆（Semantic Memory）**：抽象的知识和事实，通常来自预训练阶段已经内化的内容，也可通过 RAG（检索增强生成）动态补充。

RAG：让 Agent 拥有"外挂知识库"

**检索增强生成（Retrieval-Augmented Generation，RAG）** 是目前最主流的长期记忆实现方案。

参考RAG文档



#### 规划：(Planning)

负责把整道菜拆成步骤，确定先后关系，确保任务按流程推进到完成。

主流规划策略

规划策略决定了 Agent 如何"思考"再"行动"，不同策略的推理深度与适用场景不同：

| 策略           | 全称               | 核心思路                                         | 适用场景               |
| :------------- | :----------------- | :----------------------------------------------- | :--------------------- |
| **CoT**        | Chain-of-Thought   | 在给出答案前，先一步步写出推理过程               | 数学推理、逻辑分析     |
| **ReAct**      | Reasoning + Acting | 交替进行"推理"与"行动"，每次行动后根据结果再推理 | 需要工具调用的动态任务 |
| **ToT**        | Tree-of-Thoughts   | 同时探索多条推理分支，从中选择最优路径           | 复杂决策、创意任务     |
| **Reflection** | 自我反思           | 任务完成后，Agent 对自身输出进行批判性审查并修正 | 代码生成、长文写作     |

#### Agent 运行循环 ：(Agent Loop)

以上各组件并非孤立存在，它们组成一个持续迭代的**感知—思考—行动—观察**闭环，这就是"Agent Loop"。Agent 不断重复这个循环，直到任务完成或达到终止条件。

#### 五大组件一览

| 组件       | 餐厅类比   | 核心职责                     | 关键技术                     |
| :--------- | :--------- | :--------------------------- | :--------------------------- |
| **感知层** | 前台接待   | 接收多模态输入，构建上下文   | 多模态模型、OCR、ASR         |
| **大脑**   | 主厨兼经理 | 理解意图、推理决策、调用指令 | LLM、Function Calling        |
| **规划**   | 出餐 SOP   | 任务分解、步骤排序、自我反思 | ReAct、CoT、ToT、Reflection  |
| **工具**   | 厨具与帮手 | 执行具体操作，连接外部世界   | 搜索 / 代码 / API / 文件系统 |
| **记忆**   | 顾客记录本 | 管理上下文、存储长期知识     | 向量数据库、RAG、上下文窗口  |



## AI Agent 工作原理

### AI Agent 的类型

根据不同的设计目标和复杂度，AI Agent 可以分为多种类型：

| Agent 类型                             | 特点                                         | 典型应用               |
| :------------------------------------- | :------------------------------------------- | :--------------------- |
| **反应式 Agent (Reactive Agent)**      | 基于当前感知做出即时响应，不维护内部状态     | 简单问答、游戏 AI      |
| **目标导向 Agent (Goal-based Agent)**  | 围绕特定目标规划行动，能评估目标达成度       | 任务助手、自动化工作流 |
| **实用型 Agent (Utility-based Agent)** | 通过效用函数评估多种可能的行动，选择最优方案 | 资源优化、路径规划     |
| **学习型 Agent (Learning Agent)**      | 能从经验中学习，不断优化决策策略             | 推荐系统、个性化助手   |
| **多智能体系统 (Multi-Agent)**         | 多个 Agent 协作分工，各司其职                | 复杂任务分解、团队协作 |

### 工作流程：ReAct 循环

AI Agent 通常遵循一个名为 **ReAct = Reasoning（推理）+ Acting（行动）** 的经典思维范式，这是一个持续的 **思考-行动** 循环，直到任务完成为止。

ReAct 是一种让 LLM 交替进行推理和行动的框架，通过让模型显式地展示思考过程来提高复杂任务的解决能力。

**1、思考 (Think/Reason)**：

**2、行动 (Act)**：

**3、观察 (Observe)**：

**4、再思考 (Think Again)**：

**5、再行动 (Act Again)** -> **再观察 (Observe Again)**：

**6、最终响应 (Final Answer)**：

```plaintext
用户提出目标
    ↓
Thought（思考）：分析当前信息，判断下一步该做什么
    ↓
Action（行动）：调用对应工具，传入参数
    ↓
Observation（观察）：拿到工具返回的结果
    ↓
判断：信息是否足够回答问题？
    ├─ 否 → 回到 Thought，进入下一轮循环
    └─ 是 → 输出 Final Answer（最终答案）
```

### 示例代码：

```python
import os
import re
from dotenv import load_dotenv
from langchain_openai import ChatOpenAI

load_dotenv()


# ========== 1. 大模型封装 ==========
class LLM:
    def __init__(self):
        self.client = ChatOpenAI(
            model="qwen-turbo",
            temperature=0,
        )

    def think(self, messages):
        resp = self.client.invoke(messages)
        return resp.content


# ========== 2. 工具集 ==========
# 模拟搜索工具
def web_search(query: str) -> str:
    """模拟网络搜索：关键词模糊匹配"""
    print(f"   🛠️ 【真实执行工具】web_search，参数：{query}")

    # 北京意大利餐厅搜索（支持任意评分要求）
    if "北京" in query and "意大利餐厅" in query:
        result = "搜索结果：1. Bottega 意库（评分4.7） 2. 安妮意大利餐厅（评分4.6） 3. 萨莉亚（评分4.2）"
    elif "Bottega" in query and ("地址" in query or "招牌菜" in query):
        result = "Bottega 意库：地址在朝阳区三里屯路19号，招牌菜是黑松露披萨、手工提拉米苏"
    elif "安妮" in query and ("地址" in query or "招牌菜" in query):
        result = "安妮意大利餐厅：地址在朝阳区三里屯路11号，招牌菜是意式肉酱面、经典玛格丽特披萨"
    else:
        result = f"搜索到关于「{query}」的相关信息：未找到精准结果"

    print(f"   📋 【工具真实返回】{result}")
    return result


def calculator(expression: str) -> str:
    """数学计算器"""
    print(f"   🛠️ 【真实执行工具】calculator，参数：{expression}")
    try:
        result = eval(expression, {"__builtins__": {}}, {})
        res = f"计算结果：{result}"
    except Exception as e:
        res = f"计算失败：{e}"
    print(f"   📋 【工具真实返回】{res}")
    return res


TOOLS = {
    "web_search": web_search,
    "calculator": calculator
}

TOOLS_DESC = """
可用工具：
1. web_search - 搜索网络信息，查询事实、地址、资讯等，参数：搜索关键词
2. calculator - 执行数学计算，参数：算术表达式
"""


# ========== 3. 优化版 ReAct Agent ==========
class ReActAgent:
    def __init__(self, llm, tools, tools_desc, max_steps=5):
        self.llm = llm                     #大脑（初始化大模型）
        self.tools = tools                 #工具字典
        self.tools_desc = tools_desc       #工具说明书
        self.max_steps = max_steps         #最大循环步数，防止死循环
        self.scratchpad = []               #工作记忆：记录完整执行过程，供调试试用
        self.fail_streak = 0               # 连续失败计数器

    def _build_system_prompt(self):
        return f"""
你是一个ReAct智能体，通过「思考-行动-观察」循环解决问题。

{self.tools_desc}

【严格输出格式】
Thought: 你当前的思考，分析下一步该做什么
Action: 工具名称
Action Input: 工具参数

信息足够时输出：
Final Answer: 你的最终答案

【核心规则，必须遵守】
1. 绝对不要自己编造 Observation，观察结果由我提供
2. 每轮只输出一个 Thought 和一个 Action，不要继续往下写
3. 用户要「找一家」，找到至少1家完整信息就可以回答，不用找全所有
4. 同一个内容搜索失败一次就放弃，不要反复搜索同一件事
5. 数学计算必须用 calculator 工具，不确定的信息必须搜索
"""

    def run(self, user_query):
        print(f"👤 用户提问：{user_query}\n")
        messages = [
            {"role": "system", "content": self._build_system_prompt()},
            {"role": "user", "content": f"Question: {user_query}\nThought:"}
        ]

        for step in range(1, self.max_steps + 1):
            print(f"===== 第 {step} 轮循环 =====")

            thought = self.llm.think(messages)
            if not thought.strip().startswith("Thought:"):
                thought = "Thought: " + thought.strip()

            print(f"🧠 {thought.strip()}")
            self.scratchpad.append({"type": "thought", "content": thought})

            # 判断是否结束
            if "Final Answer:" in thought:
                final_answer = thought.split("Final Answer:")[-1].strip()
                print(f"\n✅ 任务完成！最终答案：{final_answer}")
                return final_answer

            # 解析工具调用
            action_match = re.search(r"Action:\s*(\w+)", thought)
            input_match = re.search(r"Action Input:\s*(.+)", thought)

            if not action_match:
                err_msg = "格式错误，请严格按照格式输出：Thought: ...\nAction: ...\nAction Input: ..."
                print(f"⚠️  {err_msg}")
                messages.append({"role": "assistant", "content": thought})
                messages.append({"role": "user", "content": err_msg})
                continue

            tool_name = action_match.group(1).strip()
            tool_param = input_match.group(1).strip() if input_match else ""

            # 执行工具
            if tool_name not in self.tools:
                obs = f"错误：不存在工具 {tool_name}，可用工具：{', '.join(self.tools.keys())}"
            else:
                obs = self.tools[tool_name](tool_param)

            # 连续无结果保险机制
            if "未找到精准结果" in obs or "搜索到关于" in obs:
                self.fail_streak += 1
                if self.fail_streak >= 2:
                    print("\n⚠️  连续搜索无结果，强制用已有信息作答")
                    messages.append({"role": "assistant", "content": thought})
                    messages.append({"role": "user",
                                     "content": f"Observation: {obs}\n已多次搜索无结果，请用已有信息回答用户问题\nFinal Answer:"})
                    # 强制让模型输出答案
                    final_thought = self.llm.think(messages)
                    final_answer = final_thought.strip()
                    print(f"\n✅ 任务完成！最终答案：{final_answer}")
                    return final_answer
            else:
                self.fail_streak = 0  # 有有效结果就重置计数

            self.scratchpad.append({"type": "action", "tool": tool_name, "param": tool_param})
            self.scratchpad.append({"type": "observation", "content": obs})

            messages.append({"role": "assistant", "content": thought})
            messages.append({"role": "user", "content": f"Observation: {obs}\nThought:"})
            print()

        print("\n❌ 达到最大循环次数，任务未完成")
        return None


# ========== 4. 运行测试 ==========
if __name__ == "__main__":
    llm = LLM()
    agent = ReActAgent(llm, TOOLS, TOOLS_DESC)

    query1 = "帮我在北京找一家评分高于4.0的意大利餐厅，给出地址和招牌菜"
    agent.run(query1)
```



整份代码一共 4 个部分，完美对应 Agent 的五层架构：

| 代码模块                           | 对应 Agent 原理                              | 作用                       |
| :--------------------------------- | :------------------------------------------- | :------------------------- |
| `LLM` 类                           | 规划层（大脑）                               | 负责思考、决策、输出指令   |
| 工具函数（web_search /calculator） | 行动层（手脚）                               | 执行具体操作，返回结果     |
| `ReActAgent` 类                    | 完整闭环（感知 + 记忆 + 规划 + 行动 + 反思） | 调度所有模块，控制循环流程 |
| 主函数 `__main__`                  | 入口                                         | 初始化组件，启动任务       |

------

逐段详细讲解

#### 一、导入与环境准备

```python
import os
import re
from dotenv import load_dotenv
from langchain_openai import ChatOpenAI

load_dotenv()
```

- `os`：读取系统环境变量
- `re`：**正则解析**—— 把模型输出的自然语言，提取出「工具名」和「参数」，是连接「大脑」和「手脚」的桥梁
- `dotenv`：从 `.env` 文件读取 API Key，避免硬编码密钥
- `ChatOpenAI`：LangChain 封装的大模型客户端，兼容所有 OpenAI 格式的接口（阿里云、DeepSeek 都能用）
- `load_dotenv()`：执行加载，把 `.env` 里的配置读入环境变量

------

#### 二、LLM 类：Agent 的「大脑」

```python
class LLM:
    def __init__(self):
        self.client = ChatOpenAI(
            model="qwen-turbo",
            temperature=0,
            base_url="https://dashscope.aliyuncs.com/compatible-mode/v1",
            api_key=os.getenv("DASHSCOPE_API_KEY")
        )

    def think(self, messages):
        resp = self.client.invoke(messages)
        return resp.content
```

核心知识点

1. **`temperature=0`**

   Agent 场景必须设为 0。温度越低，模型输出越稳定、越守规矩；如果设高了，模型会乱发挥，不按格式输出，甚至自己编造工具结果。

2. **`invoke(messages)`**

   这是 LangChain 封装的标准调用方式，传入对话列表，返回一个 `AIMessage` 对象，`.content` 才是纯文本内容。

3. **`think` 方法的本质**

   输入「历史上下文」，输出「思考结果」—— 这就是 Agent 的规划能力，所有决策都来自这里。

------

#### 三、工具集：Agent 的「手脚」

```python
def web_search(query: str) -> str:
    """模拟网络搜索：关键词模糊匹配"""
    print(f"   🛠️ 【真实执行工具】web_search，参数：{query}")
    
    if "北京" in query and "意大利餐厅" in query:
        result = "搜索结果：1. Bottega 意库（评分4.7） 2. 安妮意大利餐厅（评分4.6）"
    elif "Bottega" in query and ("地址" in query or "招牌菜" in query):
        result = "Bottega 意库：地址在朝阳区三里屯路19号，招牌菜是黑松露披萨、手工提拉米苏"
    else:
        result = f"搜索到关于「{query}」的相关信息：未找到精准结果"
    
    print(f"   📋 【工具真实返回】{result}") 
    return result
```

核心知识点

1. **工具的本质**：任何 Python 函数都可以做成工具。输入是字符串参数，输出是字符串结果。
2. **为什么加打印**：加「真实执行工具」这行日志，是为了区分「模型自己编的结果」和「程序真实执行的结果」—— 这是调试 Agent 最核心的手段。
3. **关键词模糊匹配**：模拟真实搜索 API，实际项目里替换成百度 / 谷歌搜索 API 即可，其他代码不用改。

```python
TOOLS = {
    "web_search": web_search,
    "calculator": calculator
}

TOOLS_DESC = """
可用工具：
1. web_search - 搜索网络信息，查询事实、地址、资讯等，参数：搜索关键词
2. calculator - 执行数学计算，参数：算术表达式
"""
```

- `TOOLS`：工具注册表，程序靠它把「工具名字符串」映射成真实可执行的函数
- `TOOLS_DESC`：工具说明书，**写给大模型看的**，告诉它有哪些工具、分别干嘛用、参数怎么填

------

#### 四、ReAct Agent 类：完整闭环核心

这是整份代码最重要的部分，对应「感知 - 记忆 - 规划 - 行动 - 反思」的完整循环。

##### 1. 初始化：属性说明

```python
def __init__(self, llm, tools, tools_desc, max_steps=5):
    self.llm = llm                # 大脑
    self.tools = tools            # 工具字典
    self.tools_desc = tools_desc  # 工具说明书
    self.max_steps = max_steps    # 最大循环步数，防止死循环
    self.scratchpad = []          # 工作记忆：记录完整执行过程，供调试用
    self.fail_streak = 0          # 连续失败计数器：兜底机制
```

- `max_steps`：反思层的硬约束，防止模型无限循环
- `scratchpad`：工作记忆，相当于 Agent 的「草稿本」，所有思考、行动、观察都记在这里
- `fail_streak`：我们加的兜底保险，纯靠模型自觉不可靠，代码层面要有强制收敛机制

##### 2. 系统提示词：给大脑定规矩

```python
def _build_system_prompt(self):
    return f"""
你是一个ReAct智能体，通过「思考-行动-观察」循环解决问题。

{self.tools_desc}

【严格输出格式】
Thought: 你当前的思考，分析下一步该做什么
Action: 工具名称
Action Input: 工具参数

信息足够时输出：
Final Answer: 你的最终答案

【核心规则，必须遵守】
1. 绝对不要自己编造 Observation，观察结果由我提供
2. 每轮只输出一个 Thought 和一个 Action，不要继续往下写
3. 用户要「找一家」，找到至少1家完整信息就可以回答，不用找全所有
4. 同一个内容搜索失败一次就放弃，不要反复搜索同一件事
5. 数学计算必须用 calculator 工具，不确定的信息必须搜索
"""
```

这是整个 Agent 能不能跑对的**灵魂**，属于「提示词工程」。

- 前面的格式定义：告诉模型输出规范，方便我们用正则解析
- 「核心规则」是踩坑踩出来的：
  - 规则 1：解决「模型自己编造 Observation，不调用真实工具」的问题
  - 规则 2：解决「模型一次性把整个流程写完，不进入下一轮循环」的问题
  - 规则 3、4：解决「模型死磕不存在的信息，无限循环」的问题

##### 3. run 方法：循环主逻辑

```python
def run(self, user_query):
    print(f"👤 用户提问：{user_query}\n")
    messages = [
        {"role": "system", "content": self._build_system_prompt()},
        {"role": "user", "content": f"Question: {user_query}\nThought:"}
    ]
```

- 初始化对话上下文 `messages`，这是**短期记忆的载体**
- 大模型本身是「无状态」的，每一次调用都不记得上一次说了什么，所以我们要把所有历史拼在 `messages` 里传给它
- 结尾加 `Thought:` 是引导技巧，引导模型直接接着写思考内容，减少废话

```python
    for step in range(1, self.max_steps + 1):
        print(f"===== 第 {step} 轮循环 =====")

        # ① 思考：规划层
        thought = self.llm.think(messages)
        if not thought.strip().startswith("Thought:"):
            thought = "Thought: " + thought.strip()
        
        print(f"🧠 {thought.strip()}")
        self.scratchpad.append({"type": "thought", "content": thought})
```

- 第①步：调用大模型思考，对应**规划层**
- 补全 `Thought:` 前缀：兼容模型偶尔偷懒不写前缀的情况，避免后面正则解析失败

```python
        # ② 判断结束：反思层
        if "Final Answer:" in thought:
            final_answer = thought.split("Final Answer:")[-1].strip()
            print(f"\n✅ 任务完成！最终答案：{final_answer}")
            return final_answer
```

- 第②步：判断任务是否完成，对应**反思层**
- 只要模型输出了 `Final Answer:`，就认为任务结束，返回结果

```python
        # ③ 解析行动指令
        action_match = re.search(r"Action:\s*(\w+)", thought)
        input_match = re.search(r"Action Input:\s*(.+)", thought)
        
        if not action_match:
            err_msg = "格式错误，请严格按照格式输出：Thought: ...\nAction: ...\nAction Input: ..."
            print(f"⚠️  {err_msg}")
            messages.append({"role": "assistant", "content": thought})
            messages.append({"role": "user", "content": err_msg})
            continue
```

- 第③步：用正则从模型输出里提取「工具名」和「参数」
- 解析失败就把错误信息回传给模型，让它自己修正 —— 这也是一种**反思纠错**

```python
        tool_name = action_match.group(1).strip()
        tool_param = input_match.group(1).strip() if input_match else ""

        # ④ 执行工具：行动层
        if tool_name not in self.tools:
            obs = f"错误：不存在工具 {tool_name}，可用工具：{', '.join(self.tools.keys())}"
        else:
            obs = self.tools[tool_name](tool_param)
```

- 第④步：真实执行工具函数，对应**行动层**
- 工具不存在也返回错误信息，让模型修正

```python
        # 兜底机制：连续失败强制收敛
        if "未找到精准结果" in obs or "搜索到关于" in obs:
            self.fail_streak += 1
            if self.fail_streak >= 2:
                print("\n⚠️  连续搜索无结果，强制用已有信息作答")
                messages.append({"role": "assistant", "content": thought})
                messages.append({"role": "user", "content": f"Observation: {obs}\n已多次搜索无结果，请用已有信息回答用户问题\nFinal Answer:"})
                final_thought = self.llm.think(messages)
                final_answer = final_thought.strip()
                print(f"\n✅ 任务完成！最终答案：{final_answer}")
                return final_answer
        else:
            self.fail_streak = 0
```

- 这是我们加的**硬兜底**，属于工程化优化
- 逻辑：连续 2 次搜索不到有效信息，就不再让模型瞎搜了，直接强制它用已有信息回答
- 这就是「生产级 Agent」和「玩具 Demo」的区别：不能完全依赖模型的自觉性，代码层面要有风控

```python
        self.scratchpad.append({"type": "action", "tool": tool_name, "param": tool_param})
        self.scratchpad.append({"type": "observation", "content": obs})

        # ⑤ 存入上下文：记忆层 + 感知层
        messages.append({"role": "assistant", "content": thought})
        messages.append({"role": "user", "content": f"Observation: {obs}\nThought:"})
        print()
```

- 第⑤步：把本轮的「思考」和「工具结果」追加到上下文里
- 下一轮循环时，模型就能看到之前做了什么、得到了什么结果，实现**记忆能力**
- 工具结果回传给模型，也对应**感知层**：把外部执行的结果，输入回大脑

------

#### 五、主函数：启动入口

```python
if __name__ == "__main__":
    llm = LLM()
    agent = ReActAgent(llm, TOOLS, TOOLS_DESC)

    query1 = "帮我在北京找一家评分高于4.5的意大利餐厅，给出地址和招牌菜"
    agent.run(query1)
```

- 组装所有组件：先造大脑，再造 Agent
- 传入用户问题，启动循环

## agent底层架构

