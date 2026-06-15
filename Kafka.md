# Kafka

## kafka的作用

- 系统解耦
  - **解耦生产者和消费者**：在分布式系统中，不同的组件或服务之间往往存在依赖关系。Kafka 作为消息队列，允许生产者将消息发送到主题，而无需关心消费者的处理情况，消费者也可以根据自己的节奏从主题中获取消息进行处理，从而实现了生产者和消费者之间的解耦。例如，在一个电商系统中，订单生成服务作为生产者，将订单消息发送到 Kafka 主题，而库存管理、物流配送等服务作为消费者，可以从该主题中获取订单消息并进行相应的处理，各服务之间互不干扰，提高了系统的灵活性和可维护性。
- 异步处理
  - **提高系统响应速度**：当一个操作涉及多个子任务，且这些子任务之间没有强依赖关系时，可以使用 Kafka 将这些子任务异步化。生产者将消息发送到 Kafka 后，无需等待所有子任务完成即可返回，从而大大提高了系统的响应速度。以用户注册为例，注册成功后需要发送欢迎邮件、推送新手引导消息等，这些任务可以通过 Kafka 异步处理，让用户能够快速看到注册成功的结果，而不必等待所有后续任务完成。
- 削峰填谷
  - **应对流量波动**：在一些业务场景中，流量可能会出现较大的波动。Kafka 可以在流量高峰时缓存大量的消息，然后在流量低谷时让消费者慢慢处理这些消息，起到削峰填谷的作用，避免系统因突发的高流量而崩溃。例如，在电商促销活动期间，订单量会急剧增加，Kafka 可以接收并暂存大量的订单消息，然后让后续的处理系统按照自身的处理能力逐步处理这些订单，保证系统的稳定性。
- 数据集成与共享
  - **作为数据枢纽**：Kafka 可以作为不同系统之间的数据集成平台，将来自多个数据源的数据汇聚到一起，然后提供给多个不同的系统或应用程序使用。例如，在一个企业的大数据平台中，Kafka 可以收集来自各个业务系统的日志数据、交易数据等，然后将这些数据提供给数据分析系统、数据仓库等进行处理和分析，实现了数据的共享和统一管理。
- 构建实时数据管道
  - **支持实时流计算**：Kafka 与实时流计算框架（如 Apache Flink、Spark Streaming 等）结合紧密，可以构建实时数据管道，实现对实时数据的处理和分析。数据从生产者发送到 Kafka，然后由流计算框架从 Kafka 中读取数据进行实时计算和处理，最后将结果输出到其他系统或存储中。例如，在实时监控系统中，通过 Kafka 收集服务器的性能指标数据，然后利用流计算框架实时分析这些数据，一旦发现异常情况立即发出警报。



## `KRaft` 模式

### 一、架构演进：从 Zookeeper 到 KRaft

#### 1. **历史依赖与痛点**

- **Zookeeper 的角色**：
  在 2.8 版本前，Kafka 依赖 Zookeeper 存储集群元数据（如 Broker 列表、分区分布、消费者组状态），并通过 Zookeeper 实现 Controller 选举和故障检测713。
- 弊端：
  - **运维复杂度高**：需同时维护 Kafka 和 Zookeeper 两套集群，配置同步困难11。
  - **性能瓶颈**：Zookeeper 的事务日志和节点数量限制导致 Kafka 集群扩展受限（通常分区数上限为数万）14。
  - **一致性风险**：Zookeeper 与 Kafka Controller 的元数据可能存在短暂不一致5。

#### 2. **`KRaft` 的核心革新**

- **Raft 协议驱动**：
  `KRaft` 通过 Raft 共识算法实现元数据的分布式管理，将 Zookeeper 的功能集成到 Kafka Broker 中1318。
- 自管理集群：
  - **内置 Quorum 控制器**：3-5 个 Broker 节点组成仲裁集群，负责元数据的持久化和变更协调1015。
  - **无单点故障**：Controller 节点通过 Raft 选举产生，支持自动故障转移，故障恢复时间从 Zookeeper 的 30 秒缩短至 2 秒内1314。
- **性能突破**：
  单个集群可支持数百万分区，元数据吞吐量提升至 45,000 ops/s（Zookeeper 模式仅 5,000 ops/s）1314。

### 二、`KRaft` 模式的核心机制

#### 1. **角色分工**

- **Controller 节点**：
  负责元数据管理（如 Topic 创建、分区分配），通过 Raft 协议确保数据一致性。需在配置文件中静态指定（如`controller.quorum.voters=1@host1:9093,2@host2:9093`）1015。
- **Broker 节点**：
  处理消息读写，通过拉取 Controller 的元数据更新保持状态同步518。

#### 2. **数据存储**

- **元数据日志**：
  所有元数据变更以日志形式持久化到 Controller 节点的本地磁盘，支持快照和增量同步818。
- **消息存储**：
  消息日志仍由 Broker 节点管理，与 Zookeeper 模式无差异5。

#### 3. **关键配置**

- **`process.roles`**：
  定义节点角色（`broker,controller`或仅`broker`），默认未配置则沿用 Zookeeper 模式1115。
- **`controller.quorum.voters`**：
  列出参与 Controller 选举的节点，格式为`id@host:port`，需所有节点配置一致1015。
- **`log.dirs`**：
  需为 Controller 和 Broker 分别指定独立存储路径，避免混合部署时的资源竞争1015。



## Kafka的安装

### **1. 安装JDK**

```bash
#!/bin/bash

# 检查 jdk-8u261-linux-x64.tar.gz 文件是否存在
if [ ! -f "jdk-8u261-linux-x64.tar.gz" ]; then
    echo "错误: jdk-8u261-linux-x64.tar.gz 文件未找到，请确保该文件在当前目录下。"
    exit 1
fi

# 进入 /opt 目录
cd /opt

# 解压 JDK 压缩包
tar xf jdk-8u261-linux-x64.tar.gz

# 将解压后的目录移动到 /usr/local/
mv jdk1.8.0_261/ /usr/local/jdk1.8

# 设置 JDK 环境变量
echo "export JAVA_HOME=/usr/local/jdk1.8" >> /etc/profile.d/jdk.sh
echo "export JRE_HOME=\$JAVA_HOME/jre" >> /etc/profile.d/jdk.sh
echo "export CLASSPATH=.:\$JAVA_HOME/lib:\$JRE_HOME/lib" >> /etc/profile.d/jdk.sh
echo "export PATH=\$JAVA_HOME/bin:\$JRE_HOME/bin:\$PATH" >> /etc/profile.d/jdk.sh

# 使环境变量生效
source /etc/profile

# 查看 JDK 版本
java -version
```

### **2. Kafka安装**

Apache官网:

```http
https://apache.org/
```

Kafka

```http
https://kafka.apache.org/
```

```bash
tar -xf kafka_2.13-3.8.1.tgz
```

```bash
mv kafka_2.13-3.8.1 /usr/local/kafka3.8.1
```

```bash
vim /etc/profile.d/kafka.sh
```

```bash
#! /bin/bash
PATH=/usr/local/kafka3.8.1/bin/:${PATH}
```

```bash
source /etc/profile
```



### **3.修改Kafka配置文件**

```bash
cp /usr/local/kafka3.8.1/config/server.properties /usr/local/kafka3.8.1/config/server.properties.bak
```

```bash
vim /usr/local/kafka3.8.1/config/server.properties
```

```bash
process.roles=controller,broker
node.id=1
cluster.id=MZeJTZB_RTKArivgOHe1MQ
controller.listener.names=CONTROLLER
inter.broker.listener.name=PLAINTEXT
listeners=PLAINTEXT://192.168.50.40:9092,CONTROLLER://192.168.50.40:9093
advertised.listeners=PLAINTEXT://192.168.50.40:9092
controller.quorum.voters=1@192.168.50.40:9093
log.dirs=/var/lib/kafka
log.retention.hours=168
num.network.threads=3

#不设置,在生产消费过程中,会根据分片的数量,来创建副本的数量,如果只有一个或者更少的leader,则会消费失败,num.network.threads=3
offsets.topic.replication.factor=1
transaction.state.log.replication.factor=1
```

**初始化**

```bash
kafka-storage.sh format -t MZeJTZB_RTKArivgOHe1MQ -c /usr/local/kafka3.8.1/config/server.properties
```

```bash
#-t 后加的是cluster.id=MZeJTZB_RTKArivgOHe1MQ
```

### 4.启动

**1. 前台启动**

```bash
kafka-server-start.sh /usr/local/kafka3.8.1/config/server.properties
```

**2. 后台启动**

```bash
kafka-server-start.sh /usr/local/kafka3.8.1/config/server.properties &> /var/log/kafka.log &
```



### **`kafka`一键安装**

```bash
vim kafka.sh
```

```bash
#!/bin/bash

# 检查是否有足够的权限
if [ "$EUID" -ne 0 ]; then
    echo "请使用 root 权限运行此脚本。"
    exit 1
fi

# 定义 Kafka 相关的变量
KAFKA_TAR="kafka_2.13-3.8.1.tgz"
KAFKA_DIR="kafka_2.13-3.8.1"
KAFKA_INSTALL_DIR="/usr/local/kafka3.8.1"
KAFKA_PROFILE="/etc/profile.d/kafka.sh"
KAFKA_CONFIG="/usr/local/kafka3.8.1/config/server.properties"
KAFKA_CONFIG_BAK="/usr/local/kafka3.8.1/config/server.properties.bak"
CLUSTER_ID="j77VOtNzRMyIuFxiEucLCA"

# 获取当前机器的 IP 地址
IP=$(hostname -I | awk '{print $1}')

# 解压 Kafka 压缩包并移动到指定目录
cd /tmp
if [ -f "$KAFKA_TAR" ]; then
    tar -xf "$KAFKA_TAR"
    mv "$KAFKA_DIR" "$KAFKA_INSTALL_DIR"
else
    echo "未找到 $KAFKA_TAR 文件，请检查。"
    exit 1
fi

# 写入环境变量到 profile.d
echo "写入文件 profile.d"
cat > "$KAFKA_PROFILE" << EOF
#! /bin/bash
PATH=$KAFKA_INSTALL_DIR/bin/:$PATH
export PATH
EOF
echo "刷新环境"
source "$KAFKA_PROFILE"

# 备份配置文件
cp "$KAFKA_CONFIG" "$KAFKA_CONFIG_BAK"

# 写入新的配置文件
echo "写入 Server 配置"
cat > "$KAFKA_CONFIG" << EOF
node.id=1
cluster.id=$CLUSTER_ID
listeners=PLAINTEXT://$IP:9092,CONTROLLER://$IP:9093
log.dirs=/var/lib/kafka
num.partitions=3
log.retention.hours=168
process.roles=broker,controller
controller.quorum.voters=1@$IP:9093
EOF

# 格式化 Kafka 存储
/usr/local/kafka3.8.1/bin/kafka-storage.sh format -t "$CLUSTER_ID" -c "$KAFKA_CONFIG"

# 启动 Kafka 服务
echo "启动中......"
"$KAFKA_INSTALL_DIR"/bin/kafka-server-start.sh "$KAFKA_CONFIG" &
```



## Kafka一键部署zookeeper集群

```bash
#!/bin/bash

slave_ip=("192.168.50.40" "192.168.50.11" "192.168.50.12")
ssh_pass="123"
zookeeper_connection_str=192.168.50.40:2181,192.168.50.11:2181,192.168.50.12:2181



#######################################################################
yum install -y sshpass
cd /opt
#下载zookeeper安装包
wget https://archive.apache.org/dist/zookeeper/zookeeper-3.5.7/apache-zookeeper-3.5.7-bin.tar.gz

tar -xf apache-zookeeper-3.5.7-bin.tar.gz

mv apache-zookeeper-3.5.7-bin /usr/local/zookeeper-3.5.7

cp /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg.bak

cat > /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg << EOF
dataDir=/tmp/zookeeper
clientPort=2181
maxClientCnxns=0
tickTime=2000
initLimit=5
syncLimit=5
admin.enableServer=false
EOF
for ((i=1; i<=${#slave_ip[@]}; i++)); do
  ip=${slave_ip[i-1]}  # 数组索引从 0 开始，i-1 对应第一个 IP
  echo "server.$i=$ip:2888:3888" >> /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg
done



for i in ${slave_ip[*]}
do
	sshpass -p ${ssh_pass} root@${slave_ip} mkdir -p /tmp/zookeeper
	sshpass -p ${ssh_pass} root@${slave_ip} scp /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg 				     server01:/usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg
    sshpass -p ${ssh_pass} root@${slave_ip} scp /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg            	     server01:/usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg
done

j=1 #节点id从1开始
for i in "${slave_ip[@]}"
do
    sshpass -p "${ssh_pass}" ssh root@"$i" "echo '$j' > /tmp/zookeeper/myid"
    if [ $? -ne 0 ]; then
        echo "\033[31在 $i 上设置 myid 文件失败\033[0m"
    fi
    ((j++))
done

for i in ${slave_ip[*]}
do
	echo "启动 zookeeper ..."
	sshpass -p ${ssh_pass} zookeeper-server-start.sh /usr/local/zookeeper-3.5.7/conf/zoo_sample.cfg -daemon
    if [ $? -ne 0 ]; then
        echo "\033[31在 $i 上启动 zookeeper 失败\033[0m"
    fi
done

echo "" > /usr/local/kafka3.8.1/config/server.properties
for ((i=1; i<= ${#slave[@]}; i++))
do
	echo broker.id=$i >> /usr/local/kafka3.8.1/config/server.properties
	echo listeners=PLAINTEXT://${slave[i-1]}:9092 >> /usr/local/kafka3.8.1/config/server.properties
	cat >> /usr/local/kafka3.8.1/config/server.properties << EOF
	num.network.threads=3
	num.io.threads=8
	socket.send.buffer.bytes=102400
	socket.receive.buffer.bytes=102400
	socket.request.max.bytes=104857600
	log.dirs=/tmp/kafka-logs
	num.partitions=1
	num.recovery.threads.per.data.dir=1
	offsets.topic.replication.factor=1
	transaction.state.log.replication.factor=1
	transaction.state.log.min.isr=1
	log.retention.hours=168
	log.segment.bytes=1073741824
	log.retention.check.interval.ms=300000
	zookeeper.connect=$zookeeper_connection_str
	zookeeper.connection.timeout.ms=18000
	group.initial.rebalance.delay.ms=0
	EOF
done


```



## Kafka的Kraft集群

**部署过程:**

### 1. 准备机器,安装Kafka

```bash
192.168.50.11 server01     controller+broker
192.168.50.12 server02     controller+broker
192.168.50.13 server03     controller+broker
192.168.50.14 server04     broker
```

```bash
#!/bin/bash
#一键安装Kafka
```



### 2. 修改Kafka的配置文件

```ini
# 集群ID (所有节点相同)
cluster.id=your-cluster-id

# 监听配置
listeners=PLAINTEXT://:9092,CONTROLLER://:9093
inter.broker.listener.name=PLAINTEXT
controller.listener.names=CONTROLLER

# 日志配置
log.dirs=/var/lib/kafka
num.partitions=3
default.replication.factor=3
min.insync.replicas=2
# 内部topic使用单副本  <默认内部主题副本数量 3>
offsets.topic.replication.factor=2
transaction.state.log.replication.factor=2

# 网络线程数
num.network.threads=3

# IO线程数
num.io.threads=8

# socket缓冲区大小
socket.send.buffer.bytes=102400
socket.receive.buffer.bytes=102400

# 最大请求大小
socket.request.max.bytes=104857600

# 指定所有的 controller节点id@ip:port
controller.quorum.voters=1@192.168.50.11:9093,2@192.168.50.12,3@192.168.50.13
```







## Kafka的使用

```bash
kafka-topics.sh --help
```

**1. 创建主题**

```bash
kafka-topics.sh --create --topic my_topic --bootstrap-server localhost:9092 --partitions 3 --replication-factor 2
```

```bash
ls /var/lib/kafka
```



**2. 查看主题列表**

```bash
kafka-topics.sh --list --bootstrap - server localhost:9092
```



**3. 查看主题详细**

```bash
kafka-topics.sh --describe --topic my_topic --bootstrap - server localhost:9092
```



**4. 删除主题**

```bash
kafka-topics.sh --delete --topic my_topic --bootstrap - server localhost:9092
```



## 分区和副本

### 一、分区（Partition）

#### 1. **定义与作用**

- **物理分片**：每个主题（Topic）被划分为多个**分区**，每个分区是一个有序的、不可变的消息序列，消息按追加顺序存储。
- 核心目标
  - **水平扩展**：将数据分散到多个 Broker 节点，支持并行读写，提升吞吐量。
  - **顺序保证**：单个分区内的消息严格按生产顺序处理（跨分区无全局顺序）。
  - **消费者并行消费**：每个分区可被一个消费者组中的一个消费者独立消费，支持多消费者并发处理。

#### 2. **关键特性**

- **分区分布**：每个分区在 Broker 集群中分布存储，同一主题的分区可分布在不同节点。
- **偏移量（Offset）**：每个分区的消息有唯一的偏移量，用于标识消息在分区中的位置。
- **分区数配置**：创建主题时通过 `--partitions` 参数指定（如 `--partitions 3`），后续可动态调整（仅能增加，不能减少）。

#### 3. **分区策略**

生产者发送消息时，通过**分区策略**决定消息写入哪个分区：



- 默认策略
  - 若消息指定 `key`，则通过哈希函数（`key.hashCode() % 分区数`）确定分区，保证相同 `key` 的消息进入同一分区（实现局部有序）。
  - 若未指定 `key`，则轮询分配分区，实现负载均衡。
- **自定义策略**：可通过实现 `Partitioner` 接口自定义分区逻辑。

### 二、副本（Replica）

#### 1. **定义与作用**

- **数据备份**：每个分区可以有多个**副本**（包括 1 个领导者副本和 N-1 个跟随者副本），副本分布在不同 Broker 上。
- 核心目标
  - **高可用性**：当领导者副本所在 Broker 宕机时，跟随者副本可选举为新的领导者，保证服务不中断。
  - **数据冗余**：通过多副本持久化存储，避免单节点故障导致数据丢失。

#### 2. **副本类型**

- **领导者副本（Leader Replica）**：
  负责处理分区的读写请求，每个分区仅有一个领导者副本。

- **跟随者副本（Follower Replica）**：
  从领导者副本同步数据，保持与领导者的状态一致。当领导者宕机时，符合条件的跟随者可参与选举。

  **ISR 集合（In-Sync Replicas）**：
  与领导者副本保持同步的跟随者副本集合，只有在 ISR 中的副本才被视为 “同步副本”。生产者发送消息时，可通过配置 `acks` 参数（如 `acks=all`）要求 ISR 所有副本确认接收，确保数据不丢失。

#### 3. **副本机制**

- **领导者选举**：当领导者宕机时，Kafka 通过 Quorum 触发选举，从 ISR 中选择新的领导者（通常选择偏移量最大的跟随者）。
- **副本同步**：跟随者副本通过定期拉取领导者的日志来保持同步，同步延迟由 `replica.lag.time.max.ms` 参数控制（超过该时间未同步则被移出 ISR）。
- **副本因子**：创建主题时通过 `--replication-factor` 参数指定（如 `--replication-factor 3`，需小于等于 Broker 数量），表示每个分区的副本总数。

### 三、核心区别与关联

| **特性**     | **分区（Partition）**                        | **副本（Replica）**                                |
| ------------ | -------------------------------------------- | -------------------------------------------------- |
| **目的**     | 水平扩展，提升吞吐量和并行处理能力           | 数据冗余，保证高可用性和容错性                     |
| **数量**     | 每个主题可配置多个分区，分区数可动态增加     | 每个分区可配置多个副本，副本因子固定（需重启生效） |
| **数据分布** | 分区分布在不同 Broker 上，单个分区内数据有序 | 副本是分区的完整拷贝，分布在不同 Broker 上         |
| **读写处理** | 每个分区的读写由领导者副本处理               | 跟随者副本仅同步数据，不处理客户端请求             |



## 生产和消费

```bash
# kafka-console-producer.sh   --bootstrap-server 192.168.50.40:9092   --topic test
>111
>222
>333
>^C
[16:12:04] root@kafka:~
# kafka-console-consumer.sh --bootstrap-server 192.168.50.40:9092 --topic test --from-beginning
11111
22222
33333
44444
11111
22222
33333
44444
111
222
333
```

