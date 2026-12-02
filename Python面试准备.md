# Python 开发面试准备（基于知识库）

## 一、Python 基础语法

### 1. Python 的数据类型

Python 内置的基本数据类型分为：

**数值类型**
- `int`：整数，如 `1`、`100`、`-50`
- `float`：浮点数，如 `3.14`、`2.0`
- `complex`：复数，如 `1+2j`
- `bool`：布尔值，`True` / `False`（本质是 int 的子类）

**序列类型**
- `str`：字符串，不可变序列
- `list`：列表，可变序列
- `tuple`：元组，不可变序列

**集合类型**
- `set`：可变集合，无序不重复
- `frozenset`：不可变集合

**映射类型**
- `dict`：字典，键值对映射

**其他**
- `None`：空值类型
- `bytes`、`bytearray`：二进制类型

```python
# 示例
age = 25                  # int
price = 19.99             # float
name = "Alice"            # str
fruits = ["apple", "banana"]  # list
point = (10, 20)          # tuple
unique = {1, 2, 3}        # set
user = {"name": "Bob"}    # dict
is_ok = True              # bool
```

---

### 2. Python 数据类型转换

通过内置函数实现类型转换，函数返回新对象（不修改原对象）：

| 函数 | 描述 |
| --- | --- |
| `int(x [,base])` | 将 x 转换为整数，可指定进制 |
| `float(x)` | 将 x 转换为浮点数 |
| `complex(real [,imag])` | 创建复数 |
| `str(x)` | 将对象 x 转换为字符串 |
| `repr(x)` | 将对象 x 转换为表达式字符串 |
| `eval(str)` | 计算字符串中的有效 Python 表达式并返回对象 |
| `tuple(s)` | 将序列 s 转换为元组 |
| `list(s)` | 将序列 s 转换为列表 |
| `set(s)` | 转换为可变集合 |
| `dict(d)` | 由 (key, value) 元组序列创建字典 |
| `frozenset(s)` | 转换为不可变集合 |
| `chr(x)` | 整数 → 字符 |
| `ord(x)` | 字符 → 整数值 |
| `hex(x)` | 整数 → 十六进制字符串 |
| `oct(x)` | 整数 → 八进制字符串 |

```python
# 常见转换示例
int("100")        # 100，字符串 → 整数
int("1010", 2)     # 10，二进制字符串 → 整数
float("3.14")      # 3.14
str(123)           # "123"
list("abc")        # ['a', 'b', 'c']
tuple([1, 2, 3])   # (1, 2, 3)
set([1, 2, 2, 3])  # {1, 2, 3}，自动去重
dict([("a", 1), ("b", 2)])  # {'a': 1, 'b': 2}
chr(65)            # 'A'
ord('A')           # 65
hex(255)           # '0xff'
eval("1 + 2 * 3")  # 7
```

---

### 3. print 函数详解

#### 3.1 字符串格式化三种方式

```python
# 方式1：% 操作符（旧式）
name = "Alice"
age = 21
print("My name is %s and I'm %d years old." % (name, age))

# 方式2：str.format() 方法
name = "Bob"
age = 30
print("My name is {} and I'm {} years old.".format(name, age))

# 方式3：f-string（Python 3.6+，推荐）
name = "Charlie"
age = 35
print(f"My name is {name} and I'm {age} years old.")
```

#### 3.2 控制分隔符和结束符

```python
# sep：分隔多个值
print(1, 2, 3, sep=", ")   # 1, 2, 3
print("a", "b", "c", sep="")  # abc

# end：控制结束字符（默认换行 \n）
print("Hello", end=" ")
print("World!")  # Hello World!
```

#### 3.3 输出重定向到文件

```python
with open("output.txt", "w") as f:
    print("Hello, World!", file=f)
```

#### 3.4 转义字符

```python
print("Hello\nWorld!")   # \n 换行
print("Hello\tWorld!")   # \t 制表符
print("Hello\"World!\"") # \" 双引号
print("Hello\\World!")   # \\ 反斜杠
```

---

## 二、Python 进阶核心知识

### 4. 可变与不可变对象

**不可变对象**（值不能修改，修改会创建新对象）：
- `int`、`float`、`str`、`tuple`、`frozenset`、`bool`

**可变对象**（原地修改，引用不变）：
- `list`、`dict`、`set`、`bytearray`

```python
# 不可变对象示例
a = "hello"
print(id(a))     # 内存地址 1
a = a + " world"
print(id(a))     # 内存地址 2（创建了新对象）

# 可变对象示例
lst = [1, 2, 3]
print(id(lst))
lst.append(4)
print(id(lst))    # 内存地址不变
```

---

### 5. 列表 / 字典 / 集合推导式

```python
# 列表推导式
squares = [x**2 for x in range(10)]
evens = [x for x in range(20) if x % 2 == 0]

# 字典推导式
square_dict = {x: x**2 for x in range(5)}

# 集合推导式
unique_lengths = {len(word) for word in ["apple", "banana", "pear"]}

# 带条件的列表推导式
matrix = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]
flatten = [num for row in matrix for num in row]
```

---

### 6. 函数相关

#### 6.1 参数类型

```python
# 位置参数
def greet(name, age):
    print(f"Hello {name}, age {age}")

# 默认参数（必须放在非默认参数后）
def greet(name, age=18):
    print(f"Hello {name}, age {age}")

# 可变位置参数 *args
def add(*args):
    return sum(args)

# 可变关键字参数 **kwargs
def user_info(**kwargs):
    for k, v in kwargs.items():
        print(f"{k}: {v}")

# 关键字参数 / 仅关键字参数（Python 3）
def func(a, b, *, key):
    print(a, b, key)
```

#### 6.2 匿名函数 lambda

```python
# 单行函数
square = lambda x: x ** 2
print(square(5))  # 25

# 与 sorted、map、filter 配合
nums = [3, 1, 4, 1, 5, 9, 2, 6]
nums_sorted = sorted(nums, key=lambda x: -x)  # 降序排序
squares = list(map(lambda x: x**2, nums))
evens = list(filter(lambda x: x % 2 == 0, nums))
```

#### 6.3 装饰器

```python
import functools
import time

# 函数执行计时装饰器
def timer(func):
    @functools.wraps(func)
    def wrapper(*args, **kwargs):
        start = time.time()
        result = func(*args, **kwargs)
        print(f"{func.__name__} took {time.time() - start:.2f}s")
        return result
    return wrapper

@timer
def heavy_work(n):
    time.sleep(1)
    return n * 2

# 带参数的装饰器
def retry(times=3):
    def decorator(func):
        @functools.wraps(func)
        def wrapper(*args, **kwargs):
            for i in range(times):
                try:
                    return func(*args, **kwargs)
                except Exception as e:
                    if i == times - 1:
                        raise
        return wrapper
    return decorator
```

#### 6.4 生成器与 yield

```python
# 普通函数：一次性返回所有结果，占内存
def gen_list(n):
    return [i ** 2 for i in range(n)]

# 生成器：惰性求值，节省内存
def gen_squares(n):
    for i in range(n):
        yield i ** 2

# 使用
for x in gen_squares(5):
    print(x)  # 0, 1, 4, 9, 16

# 生成器表达式
g = (x ** 2 for x in range(10))
print(next(g))  # 0
```

---

### 7. 面向对象

```python
class Animal:
    # 类属性
    species = "Unknown"

    # 构造方法（initializer）
    def __init__(self, name, age):
        # 实例属性
        self.name = name
        self.age = age

    # 实例方法
    def speak(self):
        print(f"{self.name} makes a sound.")

    # 类方法（操作类属性）
    @classmethod
    def set_species(cls, species):
        cls.species = species

    # 静态方法（与类无强关联）
    @staticmethod
    def is_adult(age):
        return age >= 18

    # 魔术方法
    def __str__(self):
        return f"Animal({self.name}, {self.age})"

    def __repr__(self):
        return f"Animal(name={self.name!r}, age={self.age})"

# 继承
class Dog(Animal):
    def speak(self):  # 方法重写
        print(f"{self.name} says Woof!")

    def __init__(self, name, age, breed):
        super().__init__(name, age)
        self.breed = breed
```

#### 常用魔术方法

| 方法 | 触发场景 |
| --- | --- |
| `__init__` | 构造对象 |
| `__str__` | `print(obj)`、`str(obj)` |
| `__repr__` | `repr(obj)`、交互式回显 |
| `__len__` | `len(obj)` |
| `__getitem__` | `obj[key]` |
| `__setitem__` | `obj[key] = value` |
| `__iter__` | `for x in obj` |
| `__next__` | `next(obj)` |
| `__eq__` | `==` |
| `__hash__` | `hash(obj)`、放入 set/dict |
| `__enter__` / `__exit__` | `with` 语句 |
| `__call__` | `obj()` |

---

### 8. 异常处理

```python
# 基本语法
try:
    result = 10 / 0
except ZeroDivisionError as e:
    print(f"除零错误: {e}")
except (TypeError, ValueError) as e:
    print(f"类型或值错误: {e}")
else:
    print("无异常时执行")
finally:
    print("无论是否异常都执行")

# 自定义异常
class MyError(Exception):
    def __init__(self, code, message):
        self.code = code
        super().__init__(message)

raise MyError(500, "服务异常")

# 异常的抛出与重抛
try:
    try:
        risky_op()
    except Exception as e:
        log_error(e)
        raise    # 原样抛出
except Exception as e:
    print(f"外层捕获: {e}")
```

---

### 9. 文件与 IO

```python
# 读文件（推荐 with 自动关闭）
with open("data.txt", "r", encoding="utf-8") as f:
    content = f.read()        # 全部内容
    # f.readline()            # 一行
    # f.readlines()           # 所有行列表

# 写文件
with open("out.txt", "w", encoding="utf-8") as f:
    f.write("Hello\n")
    f.writelines(["line1\n", "line2\n"])

# 追加
with open("log.txt", "a") as f:
    f.write("append\n")

# 路径处理（推荐 pathlib）
from pathlib import Path
p = Path("/var/log/app.log")
print(p.name, p.suffix, p.parent, p.exists())
with p.open("r") as f:
    ...

# 遍历目录
for f in Path("/var/log").glob("*.log"):
    print(f)
```

---

### 10. 模块与包

```python
# 导入方式
import os
from sys import argv, exit
from pathlib import Path as P
import numpy as np

# 常用标准库
import os           # 操作系统接口
import sys          # 解释器交互
import json         # JSON 编解码
import re           # 正则表达式
import datetime     # 日期时间
import collections  # 特殊容器（Counter、deque、OrderedDict、defaultdict）
import itertools    # 迭代器工具
import functools    # 函数工具（lru_cache、reduce、partial）
import logging      # 日志
import subprocess   # 启动子进程
import threading    # 多线程
import multiprocessing  # 多进程
import asyncio      # 异步 IO
import shutil       # 高级文件操作
import argparse     # 命令行参数
```

#### 项目结构示例

```
myproject/
├── setup.py
├── requirements.txt
├── README.md
├── mypkg/
│   ├── __init__.py
│   ├── module_a.py
│   └── module_b.py
└── tests/
    └── test_module_a.py
```

---

### 11. 并发编程

#### 多线程（GIL 限制，IO 密集型适用）

```python
import threading

def worker(name, n):
    for i in range(n):
        print(f"{name}: {i}")

threads = [threading.Thread(target=worker, args=(f"t{i}", 3)) for i in range(3)]
for t in threads: t.start()
for t in threads: t.join()
```

#### 多进程（CPU 密集型适用）

```python
from multiprocessing import Pool

def square(x):
    return x * x

with Pool(4) as p:
    results = p.map(square, range(10))
```

#### 异步 asyncio（高并发 IO）

```python
import asyncio
import aiohttp

async def fetch(session, url):
    async with session.get(url) as resp:
        return await resp.text()

async def main():
    async with aiohttp.ClientSession() as session:
        tasks = [fetch(session, f"https://api.example.com/{i}") for i in range(10)]
        return await asyncio.gather(*tasks)

asyncio.run(main())
```

---

### 12. 常用标准库实战

#### 12.1 logging（生产级日志）

```python
import logging

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    handlers=[
        logging.FileHandler("app.log"),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)
logger.info("服务启动")
logger.error("请求失败", exc_info=True)
```

#### 12.2 argparse（命令行参数）

```python
import argparse

parser = argparse.ArgumentParser(description="备份工具")
parser.add_argument("-s", "--src", required=True, help="源目录")
parser.add_argument("-d", "--dst", required=True, help="目标目录")
parser.add_argument("--dry-run", action="store_true")
args = parser.parse_args()
```

#### 12.3 subprocess（执行 shell 命令）

```python
import subprocess

# 执行命令并捕获输出
result = subprocess.run(
    ["ls", "-l", "/tmp"],
    capture_output=True, text=True, check=True
)
print(result.stdout)

# 推荐用于脚本中的运维操作（结合你的 K8s/Shell 经验）
output = subprocess.check_output(["kubectl", "get", "pods", "-A"], text=True)
```

#### 12.4 re（正则表达式）

```python
import re
m = re.search(r"(\d+)-(\d+)", "订单 100-200")
if m:
    print(m.group(1), m.group(2))  # 100 200

# 预编译提高效率
pattern = re.compile(r"^\d{4}-\d{2}-\d{2}$")
pattern.match("2026-08-07")
```

---

## 三、Pythonic 风格 & 进阶

### 13. 上下文管理器

```python
# 方式1：基于类
class Timer:
    def __enter__(self):
        import time
        self.start = time.time()
    def __exit__(self, *args):
        import time
        print(f"耗时: {time.time() - self.start:.2f}s")

with Timer():
    do_something()

# 方式2：基于 contextlib（更轻量）
from contextlib import contextmanager

@contextmanager
def timer():
    import time
    start = time.time()
    try:
        yield
    finally:
        print(f"耗时: {time.time() - start:.2f}s")

with timer():
    do_something()
```

---

### 14. 深拷贝与浅拷贝

```python
import copy

# 赋值：同一引用
a = [1, 2, [3, 4]]
b = a
b[0] = 99
print(a)  # [99, 2, [3, 4]]

# 浅拷贝：只复制一层
b = a.copy()
b[2][0] = 333
print(a)  # [99, 2, [333, 4]]，内层列表共享

# 深拷贝：完全独立
b = copy.deepcopy(a)
b[2][0] = 999
print(a)  # [99, 2, [333, 4]]，互不影响
```

---

### 15. 闭包

```python
def outer(msg):
    def inner():
        print(msg)   # 捕获外部变量
    return inner

f = outer("hello")
f()  # hello

# 应用：工厂函数
def make_multiplier(n):
    def mul(x):
        return x * n
    return mul

double = make_multiplier(2)
print(double(5))  # 10
```

---

### 16. GIL（全局解释器锁）

**核心点**
- CPython 解释器中的互斥锁，保证同一时刻只有一个线程执行 Python 字节码。
- **影响**：CPU 密集型任务无法通过多线程真正并行加速。
- **应对**：
  - 多进程（`multiprocessing`）→ CPU 密集型
  - 多线程 → IO 密集型
  - 异步（`asyncio`）→ 高并发 IO
  - 用 C 扩展（NumPy / Cython）绕过 GIL

```python
# 验证 GIL 存在（CPU 密集型下多线程反而更慢）
import threading, time

def cpu_heavy():
    s = 0
    for i in range(10_000_000):
        s += i

t0 = time.time()
ts = [threading.Thread(target=cpu_heavy) for _ in range(4)]
for t in ts: t.start()
for t in ts: t.join()
print(f"多线程耗时: {time.time() - t0:.2f}s")  # 反而更慢
```

---

## 四、运维/DevOps 场景 Python 应用

结合你 K8s/Shell 经验，常见场景：

### 17. 自动化运维脚本

```python
# 示例：批量 SSH 执行命令（基于 paramiko）
import paramiko

def ssh_exec(host, user, password, cmd):
    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(host, username=user, password=password)
    stdin, stdout, stderr = client.exec_command(cmd)
    print(stdout.read().decode())
    client.close()

# 示例：解析 K8s 状态
import subprocess, json

pods = json.loads(subprocess.check_output(
    ["kubectl", "get", "pods", "-A", "-o", "json"], text=True
))
for item in pods["items"]:
    name = item["metadata"]["name"]
    phase = item["status"]["phase"]
    print(f"{name}: {phase}")
```

### 18. 日志分析

```python
# 实时日志分析（类似 tail -f）
import time

def follow(file):
    file.seek(0, 2)  # 移到末尾
    while True:
        line = file.readline()
        if not line:
            time.sleep(0.1)
            continue
        yield line

with open("/var/log/app.log") as f:
    for line in follow(f):
        if "ERROR" in line:
            print(line.strip())
```

### 19. REST API 客户端（Flask/Django 接口调用）

```python
import requests

# GET
r = requests.get("https://api.example.com/users", timeout=5)
r.raise_for_status()
data = r.json()

# POST + Token
token = "xxx"
headers = {"Authorization": f"Bearer {token}"}
r = requests.post(
    "https://api.example.com/orders",
    json={"item": "book", "qty": 2},
    headers=headers,
)
```

---

## 五、高频面试题与参考答案

### Q1：Python 的主要数据类型有哪些？可变与不可变的区别？

**答：**
- 数值：`int`、`float`、`complex`、`bool`
- 序列：`str`、`list`、`tuple`
- 集合：`set`、`frozenset`
- 映射：`dict`
- 特殊：`None`、`bytes`、`bytearray`

**可变 vs 不可变**：
- 不可变：`int`、`float`、`str`、`tuple`、`frozenset`、`bool`，修改会创建新对象
- 可变：`list`、`dict`、`set`、`bytearray`，原地修改
- 影响：作为 dict 键时只能用不可变对象；函数默认参数要用不可变对象或 `None`

---

### Q2：`*args` 和 `**kwargs` 的区别？

**答：**
- `*args`：接收可变数量的**位置参数**，存为元组
- `**kwargs`：接收可变数量的**关键字参数**，存为字典

```python
def func(*args, **kwargs):
    print(args)    # (1, 2, 3)
    print(kwargs)  # {'name': 'Alice'}

func(1, 2, 3, name="Alice")

# 解包
a = [1, 2, 3]
b = {"x": 4, "y": 5}
func(*a, **b)
```

---

### Q3：装饰器是什么？写一个带参数的装饰器？

**答：** 装饰器是一个函数，接收函数作为参数，返回一个新函数，用于在不修改原函数代码的前提下扩展功能。

```python
import functools

def retry(max_attempts=3):
    def decorator(func):
        @functools.wraps(func)
        def wrapper(*args, **kwargs):
            for i in range(max_attempts):
                try:
                    return func(*args, **kwargs)
                except Exception as e:
                    if i == max_attempts - 1:
                        raise
        return wrapper
    return decorator

@retry(max_attempts=5)
def unstable_call():
    ...
```

---

### Q4：列表和元组的区别？

**答：**

| 特性 | list | tuple |
| --- | --- | --- |
| 可变性 | 可变 | 不可变 |
| 语法 | `[1, 2]` | `(1, 2)` |
| 性能 | 稍慢 | 稍快 |
| 用途 | 集合操作 | 固定数据、dict key、函数返回多值 |

---

### Q5：深拷贝和浅拷贝的区别？

**答：**
- 浅拷贝（`copy()`、切片）：只复制最外层，嵌套对象仍是引用
- 深拷贝（`copy.deepcopy()`）：递归复制所有层级，完全独立

```python
import copy
a = [1, 2, [3, 4]]
b = copy.copy(a)        # 浅拷贝
c = copy.deepcopy(a)    # 深拷贝
```

---

### Q6：Python 的 GIL 是什么？多线程真的能加速吗？

**答：**
- GIL（Global Interpreter Lock）是 CPython 的互斥锁，保证同一时刻只有一个线程执行字节码。
- **CPU 密集型**：多线程**不能**真正并行，反而因切换开销更慢，应使用多进程。
- **IO 密集型**：多线程可以加速（IO 时释放 GIL），或使用 `asyncio`。

---

### Q7：Python 中的生成器和迭代器？

**答：**
- 迭代器：实现了 `__iter__` 和 `__next__` 的对象
- 生成器：使用 `yield` 的函数，是迭代器的语法糖

```python
def fib(n):
    a, b = 0, 1
    for _ in range(n):
        yield a
        a, b = b, a + b

print(list(fib(10)))
```

生成器优势：惰性求值、节省内存。

---

### Q8：lambda 函数的用途和限制？

**答：**
- 单行匿名函数：`lambda x: x * 2`
- 常与 `sorted`、`map`、`filter`、`reduce` 配合使用
- 限制：只能写单行表达式，不能包含语句；不利于复杂逻辑，应使用 `def`

---

### Q9：Python 中如何处理异常？

```python
try:
    risky()
except SpecificError as e:
    handle(e)
except (TypeError, ValueError) as e:
    handle(e)
else:
    # 无异常时执行
    pass
finally:
    # 无论如何都执行
    cleanup()
```

**实践原则**：捕获具体异常，不滥用 `except Exception`；使用 `finally` 释放资源；自定义异常继承自 `Exception`。

---

### Q10：with 语句的原理？

**答：** 基于上下文管理器协议（`__enter__` / `__exit__`），保证资源（文件、锁、连接）一定被释放。

```python
with open("f.txt") as f:
    data = f.read()   # 退出 with 时自动 f.close()
```

---

### Q11：Python 中 `is` 和 `==` 的区别？

**答：**
- `==`：比较**值**是否相等（调用 `__eq__`）
- `is`：比较是否是**同一个对象**（比较 `id()`）

```python
a = [1, 2, 3]
b = [1, 2, 3]
a == b  # True（值相等）
a is b  # False（不同对象）

# 常见用途：判断 None
if x is None:
    ...
```

---

### Q12：Python 内存管理机制？

**答：**
- 引用计数（主机制）：对象引用为 0 时立即回收
- 循环检测（辅助）：处理引用环
- 手动触发：`gc.collect()`
- 调优手段：使用生成器、及时关闭文件、合理使用 `__slots__`、避免循环引用

```python
class Point:
    __slots__ = ("x", "y")  # 不创建 __dict__，节省内存
    def __init__(self, x, y):
        self.x = x
        self.y = y
```

---

### Q13：Python 中单例模式的几种实现？

```python
# 方式1：模块级单例（最简单）
# 单例本身就是模块对象

# 方式2：装饰器
def singleton(cls):
    instances = {}
    @functools.wraps(cls)
    def get_instance(*args, **kwargs):
        if cls not in instances:
            instances[cls] = cls(*args, **kwargs)
        return instances[cls]
    return get_instance

@singleton
class Config:
    pass

# 方式3：__new__
class Singleton:
    _instance = None
    def __new__(cls, *args, **kwargs):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
        return cls._instance
```

---

### Q14：进程、线程、协程的区别与选型？

| 维度 | 进程 (multiprocessing) | 线程 (threading) | 协程 (asyncio) |
| --- | --- | --- | --- |
| 调度 | OS | OS（受 GIL 限制） | 用户态 |
| 并行 | 是 | 否（CPU 密集） | 否 |
| 内存 | 独立 | 共享 | 共享 |
| 适用 | CPU 密集 | IO 密集 | 高并发 IO |
| 切换开销 | 大 | 中 | 极小 |

---

### Q15：如何在 Python 中调用 shell 命令？与 subprocess.run 的区别？

```python
import subprocess

# os.system：只返回状态码，无法获取输出
import os
os.system("ls")

# subprocess.run（推荐）
result = subprocess.run(
    ["ls", "-l"],
    capture_output=True,    # 捕获 stdout/stderr
    text=True,              # 返回字符串而非 bytes
    check=True,             # 非零退出码抛异常
    timeout=10              # 超时
)
print(result.stdout, result.returncode)
```

---

## 六、面试答题模板

### 自我介绍模板（结合你的经历）

> 您好面试官，我叫蒋富凯，来自广西科技大学软件工程专业。在上一家公司主要从事云迁移工作，使用 kubeadm 搭建 Kubernetes 集群，编写 Deployment、Service 等资源清单，结合 ConfigMap/Secret 分离配置与敏感信息，通过 NodePort+Ingress 暴露服务，完成微服务架构的容器化迁移。同时熟练使用 Python 编写运维自动化脚本（例如批量节点巡检、日志解析、K8s 资源监控），结合 Prometheus + ELK + Kafka 构建可观测体系。在数据库方面熟悉 MySQL 高可用架构。

---

### "项目中遇到什么问题？"的 STAR 模板

> **Situation**：当时项目通过 Nacos 管理微服务，我在编写 Nacos 资源清单时设置了内存 limit=2G。
> **Task**：需要让 Pod 正常启动并稳定运行。
> **Action**：用 `kubectl get pod -w` 观察到 Nacos 不断重启，`describe` 未见报错，`logs` 也没有错误信息。最后查阅资料定位到 JVM 堆内存配置过高，触发了 limit 限制。
> **Result**：将 `limit` 调整为 8G 后，Pod 启动正常并稳定运行。

---

## 七、面试建议

1. **基础要扎实**：数据类型、控制流、函数、OOP、异常、模块、装饰器、生成器、上下文管理器是高频考点。
2. **结合你的优势**：在 Python 题目中穿插你熟悉的 K8s、Shell、Linux、监控场景，能让回答更有说服力。
3. **强调实战**：面试官更看重你用 Python 解决过什么问题（如自动化脚本、巡检工具、日志解析），多举例子。
4. **代码能力**：白板写代码时注意边界条件、命名规范、异常处理，不要一上来就写，先说思路。
5. **加分项**：熟悉 `asyncio`、能写装饰器、了解 `GIL` 和进程模型、掌握 `requests` / `subprocess` / `logging` / `argparse` 实战。

---

**祝你面试顺利！**