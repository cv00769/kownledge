# Python

## python的数据类型

## Python数据类型转换

有时候，我们需要对数据内置的类型进行转换，数据类型的转换，你只需要将数据类型作为函数名即可。

以下几个内置的函数可以执行数据类型之间的转换。这些函数返回一个新的对象，表示转换的值。

|                             函数                             |                        描述                         |
| :----------------------------------------------------------: | :-------------------------------------------------: |
| [int(x [,base\])](https://www.nowcoder.com/tutorial/10005/7c0eaa3ad3ca467abb7337e6d607cb32) |                  将x转换为一个整数                  |
| [float(x)](https://www.nowcoder.com/tutorial/10005/38f6ac0e87514a3b96c3f3e3882d6e24) |                 将x转换到一个浮点数                 |
| [complex(real [,imag\])](https://www.nowcoder.com/tutorial/10005/325b06e25453400d89e247e705baba3f) |                    创建一个复数                     |
| [str(x)](https://www.nowcoder.com/tutorial/10005/9a7f908c5a5843c2bcf08e9f91074e33) |                将对象 x 转换为字符串                |
| [repr(x)](https://www.nowcoder.com/tutorial/10005/299833d8b6f9497c8d9bfdd3c5642af3) |             将对象 x 转换为表达式字符串             |
| [eval(str)](https://www.nowcoder.com/tutorial/10005/ca056e2ac8e34c35840de211aab2cb97) | 用来计算在字符串中的有效Python表达式,并返回一个对象 |
| [tuple(s)](https://www.nowcoder.com/tutorial/10005/4b66bd26d6cb4e6093b74d514b955a29) |               将序列 s 转换为一个元组               |
| [list(s)](https://www.nowcoder.com/tutorial/10005/9e3e89756b3644fe8563014646201591) |               将序列 s 转换为一个列表               |
| [set(s)](https://www.nowcoder.com/tutorial/10005/16ac1f3f37994c7387470798fff1d59e) |                   转换为可变集合                    |
| [dict(d)](https://www.nowcoder.com/tutorial/10005/e0a9defe4ee64a56a8616cafc25a05f9) |  创建一个字典。d 必须是一个 (key, value)元组序列。  |
| [frozenset(s)](https://www.nowcoder.com/tutorial/10005/01347c857f6c49d7bfecac31b615537f) |                  转换为不可变集合                   |
| [chr(x)](https://www.nowcoder.com/tutorial/10005/76d0471591ef4b17bdaeb0ab02941fa4) |              将一个整数转换为一个字符               |
| [ord(x)](https://www.nowcoder.com/tutorial/10005/2c5bf21273ad4684af96e47dba7f6859) |             将一个字符转换为它的整数值              |
| [hex(x)](https://www.nowcoder.com/tutorial/10005/106a56f37c954a56a62ba3a2d58d11c9) |         将一个整数转换为一个十六进制字符串          |
| [oct(x)](https://www.nowcoder.com/tutorial/10005/b694286e45f6469c80f7b18ff2f6904b) |          将一个整数转换为一个八进制字符串           |

## print

#### 1. 旧式字符串格式化（% 操作符）

```python
name = "Alice"
age = 21
print("My name is %s and I'm %d years old." %(name, age))
```

#### 2. 字符串的`format()`方法

```py
name = "Bob"
age = 30
print("My name is {} and I'm {} years old.".format(name, age))
# 输出：My name is Bob and I'm 30 years old.
```

```py
name = "Charlie"
age = 35
print(f"My name is {name} and I'm {age} years old.")
# 输出：My name is Charlie and I'm 35 years old.
```

### 控制分隔符和结束符

`print()`函数有两个可选参数，分别是`sep`和`end`，它们可以用来控制输出的格式。

```py
print(1, 2, 3, sep=", ")  # 输出：1, 2, 3
print("a", "b", "c", sep="")  # 输出：abc
```

```py
print("Hello", end=" ")
print("World!")  # 输出：Hello World!
```

```py
with open("output.txt", "w") as f:
    print("Hello, World!", file=f)
# This program writes "Hello, World!" to a file named "output.txt".
```

### 打印特殊字符

在`print()`函数中，可以使用转义字符来打印一些特殊的字符。

```py
print("Hello\nWorld!")  # 换行：\n
print("Hello\tWorld!")  # 制表符：\t
print("Hello\"World!\"")  # 双引号：\"
print("Hello\\World!")  # 反斜杠：\\
```

```py
Hello
World!
Hello	World!
Hello"World!"
Hello\World!
```

