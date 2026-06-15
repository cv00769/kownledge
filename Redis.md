# Redis

## **Redis 基础概念**

1. **定义**
   - 开源的 **内存型键值数据库**，支持多种数据结构，常作为数据库、缓存、消息中间件使用。
   - 单线程模型（基于事件驱动和非阻塞 I/O），高性能（读 / 写速度分别可达 10W+/8W+ QPS）。
2. **核心优势**
   - 内存访问速度快，适合高频读场景。
   - 丰富的数据结构（String、Hash、List、Set、ZSet 等）支持复杂业务逻辑。
   - 支持持久化、集群部署、事务和 Lua 脚本。@



## redis 的安装

### 安装相应的工具和环境

```bash
yum install -y wget python3.x86_64  tcl.x86_64 gcc-c++
```

利用wget下载最新版的redis

```bash
wget https://download.redis.io/redis-stable.tar.gz
```

下载好后利用解压

```bash
tar -xf redisXXXXXXXXXXX
```

进入解压后的目录

```bash
cd redisxxxxx
make && make install
```



### 配置redis的环境变量

```bash
vim /etc/profile.d/redis.sh
```

```bash
#! /bin/bash
PATH=${PATH}:/usr/local/redis7.4/bin
```

```bash
source /etc/profile.d/redis.sh
```

这时候应该还在redis的解压目录下,没有的话可以进入,将配置文件放在etc目录下

```bash
mkdir /etc/redis

cp redis.conf /etc/redis
```

最重要的一步

### 配置配置文件

```ini
##### 通用配置
# 绑定IP地址（生产环境建议绑定内网IP）
bind  *  -::*
# 保护模式（无密码且只绑定127.0.0.1时开启）
protected-mode yes
# 监听端口
port 6379
# TCP连接队列长度
tcp-backlog  2048
# 客户端空闲N秒后断开连接（0表示禁用）
timeout 30
# TCP保活时间（秒）
tcp-keepalive 300

# 是否以守护进程运行(就是以后台运行)
daemonize yes
# PID文件位置
pidfile /var/run/redis/redis-server.pid
# 日志级别（debug/verbose/notice/warning）
loglevel warning
# 日志文件路径
logfile /var/log/redis.log
# 数据库数量（默认16个，编号0-15）
databases 16
# 是否显示Redis logo
always-show-logo no

#### 内存配置
# 最大内存限制（0表示不限制）
maxmemory 800m
# 内存淘汰策略：
maxmemory-policy volatile-lru
    # volatile-lru -> 只对设置了过期时间的key进行LRU淘汰
    # allkeys-lru -> 所有key进行LRU淘汰
    # volatile-lfu -> 只对设置了过期时间的key进行LFU淘汰
    # allkeys-lfu -> 所有key进行LFU淘汰
    # volatile-random -> 随机淘汰过期key
    # allkeys-random -> 随机淘汰任意key
    # volatile-ttl -> 淘汰即将过期的key
    # noeviction -> 不淘汰，写入操作返回错误

# 淘汰算法采样数量
maxmemory-samples 5

###### 客户端连接配置
# 最大客户端连接数
maxclients 10000
# 普通客户端输出缓冲区限制
client-output-buffer-limit normal 0 0 0
# 从客户端缓冲区限制 256mb（硬限制) 64mb（软限制） 60（秒）：软限制的持续时间阈值 当任一条件满足时，Redis会：断开该从节点的连接
client-output-buffer-limit replica 256mb 64mb 60
# 发布订阅客户端限制
client-output-buffer-limit pubsub 32mb 8mb 60

###### 数据类型配置
# ziplist（压缩列表）是Redis为优化小数据存储而设计的一种紧凑型内存数据结构，具有以下特点：
    #内存连续：所有元素在内存中连续存储
    #无指针开销：不像链表需要存储前后指针
    #变长编码：根据数据大小自动选择最节省空间的编码方式
    #O(n)访问：需要遍历才能访问任意位置元素
############################################
# hash使用ziplist的最大元素数
hash-max-ziplist-entries 512
# hash使用ziplist的最大值大小（字节）
hash-max-ziplist-value 64
# list使用ziplist的最大大小
list-max-ziplist-size -2
# zset使用ziplist的最大元素数
zset-max-ziplist-entries 128
# zset使用ziplist的最大值大小（字节）
zset-max-ziplist-value 64
# HyperLogLog稀疏表示最大字节数
hll-sparse-max-bytes 3000
# 是否主动rehash
activerehashing yes
# 后台任务执行频率（1-500）
hz 10
# 动态调整hz
dynamic-hz yes

##### 安全
# 设置访问密码 redis6.0之前使用requirepass, 6.0+推荐使用 ACL精细控制用户权限
#requirepass Jnutter12_
# 禁用危险命令
#rename-command CONFIG ""
rename-command FLUSHALL ""
# 重命名命令
rename-command FLUSHDB "FLUSHDB_MYDB"

## ACL规则文件（Redis 6+） 用于授权特定用户权限(确保该文件存在，且具备权限)
#aclfile /usr/local/redis7.4/user.acl

## protected 保护模式下是否允许 CONFIG 命令修改配置
# no    - Block for any connection (remain immutable)
# yes   - Allow for any connection (no protection)
# local - Allow only for local connections. Ones originating from the
#         IPv4 address (127.0.0.1), IPv6 address (::1) or Unix domain sockets.
enable-protected-configs local
# enable-debug-command no
# enable-module-command no
```

PS: 注意查看端口netstats -nplt

### 防止启动警告

```bash
vim /etc/systl.conf
```

请求分配内存,内核不做检查

```ini
vm.overcommit_memory = 1
```



## redis-cli命令的使用

```bash
redis  [-h host_ip 默认127.0.0.1]   [-p port 默认6379]  [-s指定套接字] [--user uname]  [--pass 密码]
```

![](C:\Users\Administrator\AppData\Roaming\Typora\typora-user-images\image-20250327185234517.png)

## redis的常用命令

```bash
#用于测试与 Redis 服务器的连接是否正常
ping

#关闭与 Redis 服务器的当前连接
quit

#查找所有符合给定模式的键
KEYS user:*

#检查给定的一个或多个键是否存在，返回存在的键的数量
EXISTS user:1 user:2

#删除给定的一个或多个键，返回被删除键的数量
DEL user:1 user:2

#为给定的键设置过期时间，单位为秒
EXPIRE key seconds

#查看键的剩余过期时间，返回剩余秒数；若键不存在或没有设置过期时间，返回 -1 或 -2
TTL key

#设置键值对
set myKey abc

#取出键值对
get mykey

#设置键的值，可选择设置过期时间。NX 表示只有键不存在时才设置，XX 表示只有键已存在时才设置
SET key value [EX seconds] [PX milliseconds] [NX|XX]

#将键的值递增 1，如果键不存在，先将其值初始化为 0 再递增
INCR key

#将键的值递减 1，如果键不存在，先将其值初始化为 0 再递减
DECR key
```



```bash
#为哈希表中的字段设置值
HSET key field value

#获取哈希表中指定字段的值
HGET key field

#获取哈希表中所有的字段和值
HGETALL key

#删除哈希表中指定的一个或多个字段，返回被删除字段的数量
HDEL key field [field ...]

#将一个或多个值插入到列表的头部
LPUSH key value [value ...]

#将一个或多个值插入到列表的尾部
RPUSH key value [value ...]

#移除并返回列表的第一个元素
LPOP key

#移除并返回列表的最后一个元素
RPOP key

#返回列表中指定区间内的元
LRANGE key start stop

#向集合中添加一个或多个成员
SADD key member [member ...]

#返回集合中的所有成员
SMEMBERS key

#移除集合中一个或多个成员，返回被移除成员的数量
SREM key member [member ...]

#检查成员是否是集合的成员，返回 1 表示是，0 表示不是
SISMEMBER key member

#向有序集合中添加一个或多个成员，并为每个成员指定分数
ZADD key score member [score member ...]

#返回有序集合中指定区间内的成员，可选择是否返回分数
ZRANGE key start stop [WITHSCORES]

#移除有序集合中一个或多个成员，返回被移除成员的数量
ZREM key member [member ...]

#返回有序集合中成员的分数
ZSCORE key member
```



相关的命令 

```bash
flushdb  清空当前库

flushall  清空所有的库

dbsize  查看当前库的key的数量

config get [配置文件的选项]

config set [直接配置配置文件]   立即生效

config rewrite 将配置写入redis写入配置文件

monitor 实时监控操作

info 查看服务器所有信息

auth [密码]   密码验证

save 手动持久化数据

role   查看当前服务角色

shutdown 关闭服务
```



## ACL 相关命令

```bash
ACL LIST 列出所有用户

ACL GETUSER 获取用户详细

ACL SETUSER [用户] [规则]    设置用户规则

ACL DELUSER [用户] 删除用户
```



### ACL SETUSER [用户] [规则]    设置用户规则

[+/-]命令   一个命令表示允许执行这个命令/不能执行

[+/-'@']命令  允许执行某一类命令

命令类型: admin   read    write     dangerous    all

~ 允许访问匹配的键

& 允许访问的指定的pub/sub推送与订阅

常用的acl命令实例

```bash
acl setuser admin on >[密码] +@all ~* &*
创建管理员用户

acl setuser readonly on >[密码] +@read ~cache:*
创建只读用户

acl setuser safeuser on >[密码] +@all -FLUSHDB -FLUSHALL -KEYS
创建限制的用户

```

持久化配置

默认情况下,acl规则仅在内存中生效,想要持久生效就写到配置文件中

或者将当前的配置直接持久化

```bash
acl all
```



## redis的数据类型

******



| **数据结构**    | **底层实现**          | **常用命令**                   | **典型场景**                           |
| --------------- | --------------------- | ------------------------------ | -------------------------------------- |
| **String**      | 动态字符串（SDS）     | `SET`, `GET`, `INCR`, `DECR`   | 缓存、计数器、分布式锁（`SETNX`）      |
| **Hash**        | 哈希表                | `HSET`, `HGET`, `HGETALL`      | 存储对象（如用户信息：`user:1001`）    |
| **List**        | 双向链表 / 压缩列表   | `LPUSH`, `RPOP`, `LRANGE`      | 队列（FIFO）、栈（LIFO）、最新列表     |
| **Set**         | 哈希表 / 有序整数集合 | `SADD`, `SMEMBERS`, `SINTER`   | 去重集合（如标签、点赞用户）           |
| **ZSet**        | 跳表 + 哈希表         | `ZADD`, `ZRANGE`, `ZREVRANGE`  | 排序场景（如排行榜、带权重的集合）     |
| **Bitmap**      | 位数组                | `SETBIT`, `GETBIT`, `BITCOUNT` | 统计用户在线状态、签到（节省内存）     |
| **HyperLogLog** | 概率数据结构          | `PFADD`, `PFCOUNT`, `PFMERGE`  | 基数统计（如独立用户数，误差约 0.81%） |

### 字符串(string)

常用命令:

```
	set key value 设置值

get key 获取key值

incr key 自增计数器

​	append key value 追加内容
```

​	场景:

- **缓存**：存储序列化的对象（如用户信息）。
- **计数器**：统计访问量、点赞数等（利用 `INCR` 原子操作）。
- **分布式锁**：通过 `SET key value NX` 实现简单锁机制。

### 列表(list)

​		lpush/rpush key value左/右插入

​		lpop/rpop key 左/右弹出元素

​		lrange 获取指定范围内的元素

场景:

- **消息队列**：通过 `LPUSH` + `BRPOP` 实现生产者-消费者模型。
- **时间线**：存储用户最新动态（如微博时间线）。
- **分页查询**：通过 `LRANGE` 获取分页数据。

### 集合(set)

常用命令:

sadd key member 添加元素

smembers key 获取所有元素

sinter key1 key2 求交集

sismember key member 判断元素是否存在

场景:

+ 标签系统：存储用户兴趣标签（自动去重）。

- 共同好友：通过 `SINTER` 计算多个用户的交集。
- 唯一性控制：防止重复提交（如抽奖活动限制用户ID重复）。

### 有序集合(sorted set/zset)

​		常用命令:

​		ZADD key score member 添加元素及分数

​		ZRANGE key start end [WITHSCORES] 按分数升序获取

​		ZREVRANGE 按分数降序获取

​		ZRANK key member 获取排名

### 哈希(Hash)类似结构体

hset key 



****



## redis的持久化机制

### RDB（Redis Database）(追加型)

RDB 持久化是把 Redis 在某个时间点的内存数据快照保存到磁盘的文件里，默认文件名是 `dump.rdb`。

#### 优点

- **文件紧凑**：RDB 文件是经过压缩的二进制文件，占用空间小，便于传输和备份。
- **恢复速度快**：相较于 AOF 持久化，在恢复大数据集时，RDB 方式的恢复速度更快。
- **对性能影响小**：Redis 主进程在保存 RDB 文件时，会通过 fork 子进程来完成，主进程基本不受影响。

#### 缺点

- **数据可能丢失**：由于 RDB 是间隔一段时间进行一次快照，所以如果在两次快照之间 Redis 发生故障，这段时间内的数据会丢失。
- **fork 操作开销大**：在数据量较大时，fork 子进程可能会消耗较多的系统资源，并且可能会导致 Redis 短暂阻塞。



#### 触发方式

- **手动触发**：可以使用 `SAVE` 或 `BGSAVE` 命令。`SAVE` 会阻塞 Redis 主进程，直到 RDB 文件创建完成；`BGSAVE` 则会在后台异步执行保存操作。
- **自动触发**：可以在 `redis.conf` 配置文件中设置快照条件，例如：

```ini
save 900 1
save 300 10
save 60 10000
```





### AOF（Append Only File）(完整型)

AOF 持久化是将 Redis 执行的所有写命令追加到一个文件末尾，当 Redis 重启时，会重新执行这些命令来恢复数据。

#### 优点

- **数据安全性高**：AOF 可以配置不同的同步策略，如每秒同步、每次写操作同步等，最大程度减少数据丢失的风险。
- **可读性强**：AOF 文件是纯文本文件，包含了所有的写命令，方便查看和修改。

#### 缺点

- **文件体积大**：随着时间推移，AOF 文件会越来越大，可能会占用较多的磁盘空间。
- **恢复速度慢**：由于需要重新执行所有的写命令，AOF 的恢复速度相对 RDB 较慢。



#### 配置

在 `redis.conf` 中可以开启 AOF 持久化：

```bash
appendonly yes
```

还可以配置同步策略：

```ini
# 每次写操作都同步到磁盘，数据安全性最高，但性能最差
appendfsync always
# 每秒同步一次，兼顾了性能和数据安全性
appendfsync everysec
# 由操作系统决定何时同步，性能最好，但数据安全性最差
appendfsync no
```



### 混合持久化

Redis 4.0 引入了混合持久化的方式，结合了 RDB 和 AOF 的优点。在开启混合持久化后，AOF 文件在重写时，会将 RDB 格式的数据以二进制形式写入 AOF 文件开头，后面再追加增量的写命令。这样在恢复数据时，先加载 RDB 部分，再执行增量的写命令，既保证了恢复速度，又减少了数据丢失的风险。

要开启混合持久化，可以在 `redis.conf` 中配置：

```ini
aof-use-rdb-preamble yes
```





## redis常用命令练习

使用redis的string命令,如何设置一个键为"username",值为""