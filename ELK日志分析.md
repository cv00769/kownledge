# 你ELK日志分析

## **概念与核心原理**

**1. Elasticsearch是什么?**

- Elasticsearch是一个**分布式,开源的搜索引擎和数据分析引擎,**基于 Lucene 构建, 擅长处理海量数据的快速搜索, 分析和存储.
  - **核心优势:**
    - 分布式架构:支持自动分片和副本, 轻松扩展存储和计算能力
    - 实时搜索: 数据写入后可立即被搜索到
    - 灵活的数据模型: 基于 JSON 的**文档存储**
- **核心术语对比(类比MySQL数据库)**

| Elasticsearch 术语   | MySQL 对应概念     | 通俗解释                                                     |
| -------------------- | ------------------ | ------------------------------------------------------------ |
| **集群（Cluster）**  | 整个数据库服务器   | 由一个或多个节点（服务器）组成的集合，共同存储和处理数据，对外提供统一服务。 |
| **节点（Node）**     | 单个数据库服务器   | 集群中的一个实例（服务器 / 进程），可以是主节点（管理集群状态）或数据节点（存储数据、处理请求）。 |
| **索引（Index）**    | 数据库（Database） | 一组具有相似特征的文档的集合，例如 “用户日志”“商品数据”，本质是逻辑上的存储单元。 |
| **文档（Document）** | 表中的一行记录     | 存储的基本数据单元，以 JSON 格式存在，类似 MySQL 中的一行数据，例如一个用户的信息。 |
| **字段（Field）**    | 表中的列（Column） | 文档中的一个数据属性，例如 “用户名”“年龄”，每个字段有明确的数据类型（文本、数值、日期等）。 |
| **分片（Shard）**    | 数据分片（分表）   | 索引数据的物理拆分单元。一个索引可分为多个分片，分布在不同节点上，实现分布式存储和并行处理。 |
| **副本（Replica）**  | 数据备份           | 分片的复制副本，用于高可用性（节点故障时自动切换）和负载均衡（分担搜索请求）。 |

**2. 如何实现海量数据处理?**

- **集群, 节点与角色**
- **集群:**所有节点通过相同的 `cluster.name` 组成一个逻辑整体, 共享数据和状态.
- **节点类型:**
  - **主节点( Master-eligible Node ) :**负责集群元数据管理 ( 如 创建索引, 分配分片 ) , 默认每个节点都有资格成为主节点 ( 可通过配置限时 ) .
  - **数据节点( Data Node ) :**存储数据, 执行数据相关操作 ( 搜索, 聚合, 分片复制 )
  - **客户端节点( Cline Node ) :** 不存储数据,仅作为请求入口, 转发请求到数据节点 (可选角色)

**3. 为什么要分片?**

- 单节点存储能力有限, 分片将数据拆分成小块 ( 默认每个分片最大 50 GB ) , 分布到不同节点, 实现:
  - **水平拓展 : ** 存储和计算能力随节点增加而线性增长
  - **并行处理 : ** 搜索和聚合操作可在多个分片上并行执行, 提升效率
- **分片分类 : **
  - **主分片 ( Primary Shard ) : **原始数据分片, 数量在索引创建时固定 ( 默认1个, 可自定义)
  - **副本分片 ( Replica shard ) : **主分片的复制副本, 数量可动态调整 ( 默认1个副本, 总共有2个分片: 1 主 + 1副本)
- **分片实例 : **若创建一个索引,设置`3个主分片`和`1个副本`,则集群中会有**3个主分片 + 3 副本分片 = 6个分片**, 分布在不同的节点上

**3. 副本（Replica）：高可用与负载均衡**

- **高可用性**：当某个节点故障时，副本分片会自动提升为主分片，保证服务不中断。
- **负载均衡**：搜索请求可分发到主分片或副本分片，减少单个节点压力。



### **数据存储与检索：从文档到索引**

#### 1. **文档（Document）：数据的最小单元**

- 一个用户文档:

```json
{
  "user_id": 1001,
  "name": "张三",
  "age": 30,
  "email": "zhangsan@example.com",
  "create_time": "2023-10-01T08:00:00Z"
}
```

- 每个文档必须属于一个索引，通过 `_id` 唯一标识（可自定义或自动生成）。



#### 2. **索引（Index）：文档的 “容器”**

- 映射（Mapping）：定义索引中文档的字段类型和处理方式，类似数据库表的结构定义。
  - 示例：指定 `name` 字段为文本（可分词搜索），`email` 字段为关键词（精确匹配）。

```json
{
  "mappings": {
    "properties": {
      "name": { "type": "text" },
      "email": { "type": "keyword" }
    }
  }
}
```

- **动态映射（Dynamic Mapping）**：若不手动定义映射，Elasticsearch 会根据写入数据自动推断字段类型（可能导致意外问题，建议手动定义重要字段）。

#### 3. **检索核心：倒排索引（Inverted Index）**

- **什么是倒排索引？**
  传统数据库通过 “文档→关键词” 检索（如查找包含 “张三” 的文档），效率低；
  倒排索引反向存储 “关键词→包含该关键词的文档列表”，例如：

```ini
关键词“张三” → 文档 ID：1001, 1003  
关键词“30” → 文档 ID：1001, 1002  
```

- **Elasticsearch 的优势**：基于 Lucene 的倒排索引实现，支持快速全文搜索、模糊搜索、短语匹配等。





## elasticsearch下载安装

**官网下载地址:**

```http
https://www.elastic.co/downloads/elasticsearch
```



****

### **安装JDK**

**`较新的版本已经自带jdk`**

****

### **安装`elasticsearch`**

**本机器的IP为192.168.50.11**

```bash
yum localinstall -y elasticsearch-8.0.0-x86_64.rpm
```

### **优化系统**

```bash
vim /etc/security/limits.conf
```

```bash
elasticsearch   soft    nofile        655350
elasticsearch   hard    nofile        655350  
*               soft    nproc         65535
elasticsearch   soft    nproc        655350
elasticsearch   hard    nproc        655350 
```

```bash
vim /etc/sysctl.conf
```

```bash
vm.max_map_count = 655360
```

### **配置 `elasticsearch`**

```bash
vim /etc/elasticsearch/elasticsearch.yml
```

```yaml
cluster.name: myel
node.name: server01
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
network.host: 192.168.50.11
http.port: 9200
cluster.initial_master_nodes: ["server10"]

xpack.security.enabled: true
xpack.security.enrollment.enabled: true
xpack.security.http.ssl:
  enabled: true
  keystore.path: certs/http.p12
xpack.security.transport.ssl:
  enabled: true
  verification_mode: certificate
  keystore.path: certs/transport.p12
  truststore.path: certs/transport.p12
```

### **启动**

```bash
systemctl start elasticsearch.service 
```

****

### **安装kibana**

```bash
yum localinstall -y kibana-8.0.0-x86_64.rpm
```

### **修改配置文件**

```ini
server.port: 5601
server.host: "192.168.50.11"
server.name: "server10"
server.ssl.enabled: true
server.ssl.certificate: /etc/kibana/server.crt
elasticsearch.hosts: ["https://192.168.50.11:9200"]
elasticsearch.username: "kibana_system"
elasticsearch.password: "123456"
elasticsearch.ssl:
certificateAuthorities: ["/etc/kibana/http_ca.crt"] #刚刚传过来的文件
# 证书验证模式
verificationMode: certificate
```

```bash
systemctl start kibana
```



### 回到elasticserch机器

**传送证书凭据给kibana**

```bash
scp /etc/elasticsearch/certs/http_ca.crt kibana的主机ip:/etc/kibana/
```

**PS  :  我自己是为了节省空间将两个软件都安装在一台机器上**

```bash
scp /etc/elasticsearch/certs/http_ca.crt 192.168.50.11:/etc/kibana/
```



**访问 192.168.50.11:5601 测试**

直接在浏览器访问

```http
 https://192.168.50.11:5601
```



### **一键安装本机安装`elasticsearch`和`Kibana`**

```bash
vim install_elastic_Kibana.sh
```

```bash
#!/bin/bash

# Elasticsearch和Kibana自动化安装脚本

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # 无颜色

# 配置信息
ES_RPM="/root/elasticsearch-8.0.0-x86_64.rpm"
KIBANA_RPM="/root/kibana-8.0.0-x86_64.rpm"
HOST_IP="192.168.50.11"
CLUSTER_NAME="myel"
NODE_NAME="server01"
KIBANA_PASSWORD="123456"

# 日志函数
log_info() {
    /usr/bin/echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    /usr/bin/echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    /usr/bin/echo -e "${RED}[ERROR]${NC} $1"
    /usr/bin/exit 1
}

# 检查命令执行状态
check_status() {
    if [ $? -ne 0 ]; then
        log_error "$1"
    else
        log_info "$2"
    fi
}

# 检查是否为root用户
check_root() {
    if [ "$(/usr/bin/id -u)" -ne 0 ]; then
        log_error "请使用root用户执行此脚本"
    fi
}

# 系统优化配置
optimize_system() {
    log_info "开始系统优化配置..."
    
    # 修改limits.conf
    /usr/bin/cat > /etc/security/limits.conf << EOF
elasticsearch   soft    nofile        655350
elasticsearch   hard    nofile        655350  
*               soft    nproc         65535
elasticsearch   soft    nproc        655350
elasticsearch   hard    nproc        655350 
EOF
    check_status "修改limits.conf失败" "limits.conf配置成功"
    
    # 修改sysctl.conf
    /usr/bin/echo "vm.max_map_count = 655360" >> /etc/sysctl.conf
    /usr/sbin/sysctl -p
    check_status "sysctl配置失败" "sysctl配置成功"
    
    log_info "系统优化配置完成"
}

# 安装Elasticsearch
install_elasticsearch() {
    log_info "开始安装Elasticsearch..."
    
    # 安装RPM包
    /usr/bin/yum localinstall -y $ES_RPM
    check_status "Elasticsearch安装失败" "Elasticsearch安装成功"
    
    # 配置Elasticsearch
    /usr/bin/cat > /etc/elasticsearch/elasticsearch.yml << EOF
cluster.name: $CLUSTER_NAME
node.name: $NODE_NAME
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
network.host: $HOST_IP
http.port: 9200
cluster.initial_master_nodes: ["$NODE_NAME"]

xpack.security.enabled: true
xpack.security.enrollment.enabled: true
xpack.security.http.ssl:
  enabled: true
  keystore.path: certs/http.p12
xpack.security.transport.ssl:
  enabled: true
  verification_mode: certificate
  keystore.path: certs/transport.p12
  truststore.path: certs/transport.p12
EOF
    check_status "Elasticsearch配置失败" "Elasticsearch配置成功"
    
    # 创建证书目录
    /usr/bin/mkdir -p /etc/elasticsearch/certs
    /usr/bin/chown -R elasticsearch:elasticsearch /etc/elasticsearch/certs
    
    # 启动Elasticsearch
    /usr/bin/systemctl enable elasticsearch.service
    /usr/bin/systemctl start elasticsearch.service
    check_status "Elasticsearch启动失败" "Elasticsearch启动成功"
    
    # 等待Elasticsearch启动
    log_info "等待Elasticsearch启动..."
    /usr/bin/sleep 30
    
    # 设置密码
    log_info "设置Elasticsearch用户密码..."
    /usr/bin/echo -e "$KIBANA_PASSWORD\n$KIBANA_PASSWORD" | /usr/share/elasticsearch/bin/elasticsearch-reset-password -u kibana_system -i
    check_status "设置kibana_system密码失败" "kibana_system密码设置成功"
    
    log_info "Elasticsearch安装完成"
}

# 安装Kibana
install_kibana() {
    log_info "开始安装Kibana..."
    
    # 安装RPM包
    /usr/bin/yum localinstall -y $KIBANA_RPM
    check_status "Kibana安装失败" "Kibana安装成功"
    
    # 配置Kibana
    /usr/bin/cat > /etc/kibana/kibana.yml << EOF
server.port: 5601
server.host: "$HOST_IP"
server.name: "$NODE_NAME"
server.ssl.enabled: true
server.ssl.certificate: /etc/kibana/server.crt
elasticsearch.hosts: ["https://$HOST_IP:9200"]
elasticsearch.username: "kibana_system"
elasticsearch.password: "$KIBANA_PASSWORD"
elasticsearch.ssl:
  certificateAuthorities: ["/etc/kibana/http_ca.crt"]
  verificationMode: certificate
EOF
    check_status "Kibana配置失败" "Kibana配置成功"
    
    # 复制证书
    /usr/bin/cp /etc/elasticsearch/certs/http_ca.crt /etc/kibana/
    check_status "复制证书失败" "证书复制成功"
    
    # 启动Kibana
    /usr/bin/systemctl enable kibana.service
    /usr/bin/systemctl start kibana.service
    check_status "Kibana启动失败" "Kibana启动成功"
    
    log_info "Kibana安装完成"
}

# 主函数
main() {
    log_info "开始Elasticsearch和Kibana自动化安装..."
    
    check_root
    optimize_system
    install_elasticsearch
    install_kibana
    
    log_info "========================================"
    log_info "安装完成！"
    log_info "Elasticsearch: https://$HOST_IP:9200"
    log_info "Kibana: https://$HOST_IP:5601"
    log_info "========================================"
    log_info "Elasticsearch设置超级管理员密码的方式:"
    log_info "/usr/share/elasticsearch/bin/elasticsearch-reset-password -u elastic -i"
    log_info "========================================"
}

main
```

****

### 为方便使用剧本安装(分成两个脚本)

**Elasticsearch 安装脚本**

```bash
vim elastic.sh
```

```bash
#!/bin/bash

# Elasticsearch自动化安装脚本

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # 无颜色

# 配置信息（与kibana.sh保持一致）
ES_RPM="/root/elasticsearch-8.0.0-x86_64.rpm"
HOST_IP="192.168.50.11"
CLUSTER_NAME="myel"
NODE_NAME="server01"
KIBANA_PASSWORD="123456"

# 日志函数
log_info() {
    /usr/bin/echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    /usr/bin/echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    /usr/bin/echo -e "${RED}[ERROR]${NC} $1"
    /usr/bin/exit 1
}

# 检查命令执行状态
check_status() {
    if [ $? -ne 0 ]; then
        log_error "$1"
    else
        log_info "$2"
    fi
}

# 检查是否为root用户
check_root() {
    if [ "$(/usr/bin/id -u)" -ne 0 ]; then
        log_error "请使用root用户执行此脚本"
    fi
}

# 系统优化配置（Elasticsearch专用）
optimize_system() {
    log_info "开始系统优化配置..."
    
    # 修改limits.conf
    /usr/bin/cat > /etc/security/limits.conf << EOF
elasticsearch   soft    nofile        655350
elasticsearch   hard    nofile        655350  
*               soft    nproc         65535
elasticsearch   soft    nproc        655350
elasticsearch   hard    nproc        655350 
EOF
    check_status "修改limits.conf失败" "limits.conf配置成功"
    
    # 修改sysctl.conf
    /usr/bin/echo "vm.max_map_count = 655360" >> /etc/sysctl.conf
    /usr/sbin/sysctl -p
    check_status "sysctl配置失败" "sysctl配置成功"
    
    log_info "系统优化配置完成"
}

# 安装Elasticsearch
install_elasticsearch() {
    log_info "开始安装Elasticsearch..."
    
    # 安装RPM包
    /usr/bin/yum localinstall -y $ES_RPM
    check_status "Elasticsearch安装失败" "Elasticsearch安装成功"
    
    # 配置Elasticsearch
    /usr/bin/cat > /etc/elasticsearch/elasticsearch.yml << EOF
cluster.name: $CLUSTER_NAME
node.name: $NODE_NAME
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch
network.host: $HOST_IP
http.port: 9200
cluster.initial_master_nodes: ["$NODE_NAME"]

xpack.security.enabled: true
xpack.security.enrollment.enabled: true
xpack.security.http.ssl:
  enabled: true
  keystore.path: certs/http.p12
xpack.security.transport.ssl:
  enabled: true
  verification_mode: certificate
  keystore.path: certs/transport.p12
  truststore.path: certs/transport.p12
EOF
    check_status "Elasticsearch配置失败" "Elasticsearch配置成功"
    
    # 创建证书目录
    /usr/bin/mkdir -p /etc/elasticsearch/certs
    /usr/bin/chown -R elasticsearch:elasticsearch /etc/elasticsearch/certs
    
    # 启动Elasticsearch
    /usr/bin/systemctl enable elasticsearch.service
    /usr/bin/systemctl start elasticsearch.service
    check_status "Elasticsearch启动失败" "Elasticsearch启动成功"
    
    # 等待Elasticsearch启动
    log_info "等待Elasticsearch启动..."
    /usr/bin/sleep 30
    
    # 设置kibana_system用户密码（供Kibana连接使用）
    log_info "设置kibana_system用户密码..."
    /usr/bin/echo -e "$KIBANA_PASSWORD\n$KIBANA_PASSWORD" | /usr/share/elasticsearch/bin/elasticsearch-reset-password -u kibana_system -i
    check_status "密码设置失败" "kibana_system密码设置成功"
    
    log_info "Elasticsearch安装完成"
}

# 主函数
main() {
    log_info "开始Elasticsearch安装..."
    check_root
    optimize_system
    install_elasticsearch
    
    log_info "========================================"
    log_info "Elasticsearch安装完成！"
    log_info "访问地址: https://$HOST_IP:9200"
    log_info "超级管理员密码设置命令:"
    log_info "/usr/share/elasticsearch/bin/elasticsearch-reset-password -u elastic -i"
    log_info "========================================"
}

main
```

**kibana.sh（Kibana 安装脚本）**

```bash
vim kibana.sh
```

```bash
#!/bin/bash

# Kibana自动化安装脚本

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # 无颜色

# 配置信息（与elastic.sh保持一致）
KIBANA_RPM="/root/kibana-8.0.0-x86_64.rpm"
HOST_IP="192.168.50.11"
NODE_NAME="server01"
KIBANA_PASSWORD="123456"

# 日志函数
log_info() {
    /usr/bin/echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    /usr/bin/echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    /usr/bin/echo -e "${RED}[ERROR]${NC} $1"
    /usr/bin/exit 1
}

# 检查命令执行状态
check_status() {
    if [ $? -ne 0 ]; then
        log_error "$1"
    else
        log_info "$2"
    fi
}

# 检查是否为root用户
check_root() {
    if [ "$(/usr/bin/id -u)" -ne 0 ]; then
        log_error "请使用root用户执行此脚本"
    fi
}

# 安装Kibana（依赖Elasticsearch已安装并启动）
install_kibana() {
    log_info "开始安装Kibana..."
    
    # 安装RPM包
    /usr/bin/yum localinstall -y $KIBANA_RPM
    check_status "Kibana安装失败" "Kibana安装成功"
    
    # 配置Kibana
    /usr/bin/cat > /etc/kibana/kibana.yml << EOF
server.port: 5601
server.host: "$HOST_IP"
server.name: "$NODE_NAME"
server.ssl.enabled: true
server.ssl.certificate: /etc/kibana/server.crt  # 需提前准备证书（由Elasticsearch生成）
elasticsearch.hosts: ["https://$HOST_IP:9200"]
elasticsearch.username: "kibana_system"
elasticsearch.password: "$KIBANA_PASSWORD"
elasticsearch.ssl:
  certificateAuthorities: ["/etc/kibana/http_ca.crt"]
  verificationMode: certificate
EOF
    check_status "Kibana配置失败" "Kibana配置成功"
    
    # 复制Elasticsearch证书（假设elastic.sh已生成http_ca.crt）
    log_info "复制Elasticsearch证书到Kibana..."
    /usr/bin/cp /etc/elasticsearch/certs/http_ca.crt /etc/kibana/
    check_status "证书复制失败" "证书复制成功"
    
    # 启动Kibana
    /usr/bin/systemctl enable kibana.service
    /usr/bin/systemctl start kibana.service
    check_status "Kibana启动失败" "Kibana启动成功"
    
    log_info "Kibana安装完成"
}

# 主函数
main() {
    log_info "开始Kibana安装..."
    check_root
    
    # 检查Elasticsearch是否已安装（可选增强）
    if [ ! -f /etc/elasticsearch/elasticsearch.yml ]; then
        log_warn "未检测到Elasticsearch配置文件，请先运行elastic.sh"
    fi
    
    install_kibana
    
    log_info "========================================"
    log_info "Kibana安装完成！"
    log_info "访问地址: https://$HOST_IP:5601"
    log_info "用户名: kibana_system | 密码: $KIBANA_PASSWORD"
    log_info "========================================"
}

main
```

1. **执行顺序**

   - 先安装 Elasticsearch：

     ```bash
     ./elastic.sh
     ```

   - 再安装 Kibana（确保 Elasticsearch 已启动）：

     ```bash
     ./kibana.sh
     ```

2. **验证安装**

   - 访问 Elasticsearch：

     ```plaintext
     https://192.168.50.11:9200
     ```

   - 访问 Kibana（使用kibana_system用户和密码123456登录）：

     ```plaintext
     https://192.168.50.11:5601
     ```



### elasticsearch集群部署

#### 环境准备

##### 配置各个机器的/hosts

```bash
vim /etc/hosts
```

```bash
192.168.50.11 server01
192.168.50.12 server02
192.168.50.13 server03
```

##### 修改各个机器的系统配置

```bash
vim /etc/security/limits.conf
```

```bash
elasticsearch   soft    nofile        655350
elasticsearch   hard    nofile        655350  
*               soft    nproc         65535
elasticsearch   soft    nproc        655350
elasticsearch   hard    nproc        655350 
```

```bash
vim /etc/sysctl.conf
```

```bash
vm.max_map_count = 655360
```

**生效配置**

```bash
sysctl -p
```



#### 部署集群

##### 现在各个机器上安装elasticsearch

```bash
# 下载并安装 RPM/DEB 包
# 以 RPM 为例：
wget https://artifacts.elastic.co/downloads/elasticsearch/elasticsearch-8.8.1-x86_64.rpm
rpm -ivh elasticsearch-8.8.1-x86_64.rpm
```

安装完成后，确保用户 elasticsearch 存在：

```bash
id elasticsearch
```

> 并创建数据与日志目录（如需定制）：

```bash
mkdir -p /var/lib/elasticsearch

mkdir -p /var/log/elasticsearch

chown -R elasticsearch:elasticsearch /var/lib/elasticsearch /var/log/elasticsearch
```



##### 修改server01机器上的elasticsearch的配置文件

```bash
ls /etc/elasticsearch/certs/
#可以看到 http_ca.crt  http.p12  transport.p12

#覆盖所有机器上的证书文件
scp /etc/elasticsearch/certs/* server0[2-3]:/etc/elasticsearch/certs/

scp /etc/elasticsearch/elasticsearch.keystore server0[2-3]:/etc/elasticsearch/
```

```bash
#修改yml文件
vim /etc/elasticsearch/elasticsearch.yml
```

```yaml
# ======================== Cluster & Node =========================
cluster.name: "prod-es-cluster"
node.name: "${HOSTNAME}"
node.roles: ["master", "data", "ingest"]

# ------------------------ Paths ------------------------
path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch

# ----------------------- Network -----------------------
network.host: 0.0.0.0     # 绑定到所有网卡，也可指定 192.168.50.11
http.port: 9200
transport.host: 0.0.0.0  # 节点间通信用

# ---------------------- Discovery ----------------------
discovery.seed_hosts: ["192.168.50.11","192.168.50.12","192.168.50.13"]
cluster.initial_master_nodes: ["server01","server02","server03"]

# ==================== Security (PKCS#12) ====================
xpack.security.enabled: true
xpack.security.enrollment.enabled: false   # 禁用自动 enrollment（首次安装后可关）

# HTTP 层 TLS（客户端如 Kibana 连接）
xpack.security.http.ssl:
  enabled: true
  keystore.path: certs/http.p12
  # 如果 p12 设置了密码，可通过 elasticsearch-keystore 在节点上单独存储：
  #   bin/elasticsearch-keystore add xpack.security.http.ssl.keystore.secure_password

# Transport 层 TLS（节点间互联、mutual auth）
xpack.security.transport.ssl:
  enabled: true
  verification_mode: certificate
  keystore.path: certs/transport.p12
  truststore.path: certs/transport.p12
  # 同样，若 p12 有密码，可：
  #   bin/elasticsearch-keystore add xpack.security.transport.ssl.keystore.secure_password
  #   bin/elasticsearch-keystore add xpack.security.transport.ssl.truststore.secure_password

# --------------------- HTTP/Transport Host  ---------------------
# 允许本地和同网段访问
http.host: [_local_, _site_]
transport.host: [_local_, _site_]

# =================== JVM Heap（可选） ====================
# 编辑 /etc/elasticsearch/jvm.options:
#   -Xms4g
#   -Xmx4g
```

> **注意**：每台机器 `node.name` 与 `cluster.initial_master_nodes` 中的名称需对应。

##### **拷贝刚刚配置好的yml文件**

```bash
scp /etc/elasticsearch/elasticsearch.yml server0[2-3]:/etc/elasticsearch/elasticsearch.yml
```

> **设置节点特有配置：**
>
> 修改 `node.name` 为 `server02`/`server03`。
>
> 确保 `cluster.initial_master_nodes` 包含所有三台（只在首次启动时生效，之后可删除或保留）。
>
> 因为我们在配置文件里设置了node.name: "${HOSTNAME}"
>
> 所以可以不用更改

##### **启动服务**

```bash
systemctl daemon-reload
systemctl enable elasticsearch
systemctl start elasticsearch
```

##### **验证集群健康**

```bash
curl -k --user elastic 'https://192.168.50.11:9200/_cluster/health?pretty'
```

- 返回 `"status" : "green"` 则集群已就绪。



#### 配置 Kibana









## Filebeat

**官网:**

```http
https://www.elastic.co/guide/en/beats/filebeat/8.0/filebeat-overview.html
```



### 安装filebeat

```bash
yum localinstall -y filebeat
systemctl daemon-reload
```

### filebeat 使用

```bash
vim /tmp/test.yml
```

#### filebeat.input

```yaml
filebeat.inputs:
- type: log
  enabled: true
  paths:
    - /var/log/messages*

output.console: #控制台输出
  pretty: true
```

```yaml
#基本格式
filebeat.inputs:
- type: log
  paths:
    - /var/log/messages
    - /var/log/*.log
```



##### **一. 多个输入**

```yaml
filebeat.inputs:
- type: filestream          
# 输入类型为文件流（Filebeat 7.11+ 推荐的新日志采集方式，替代旧的 log 类型）
  id: my-filestream-id      
  # 每个 filestream 输入必须指定唯一 ID（重要！用于跟踪文件读取状态，如偏移量、文件元数据等）
  paths:                    # 要监控的文件路径（支持通配符、正则表达式，可配置多个路径）
    - /var/log/system.log   # 具体文件路径 1：监控系统日志
    - /var/log/wifi.log     # 具体文件路径 2：监控 Wi-Fi 日志

- type: filestream          # 第二个文件流输入（支持配置多个输入源）
  id: apache-filestream-id # 唯一 ID（与第一个输入的 ID 不同，避免状态跟踪冲突）
  paths:                    # 支持正则表达式匹配路径（需用引号包裹，避免 YAML 解析错误）
    - "/var/log/apache2/*"  
    # 匹配 /var/log/apache2/ 目录下的所有文件（如 access.log、error.log 等）
  fields:                   # 自定义字段（添加到采集的事件中，用于数据分类或标记）
    apache: true            # 标记为 Apache 相关日志（值为布尔型，也可以是字符串、数值等）
  fields_under_root: true   # 控制自定义字段的存储位置：
          # - true：将字段直接放在事件的根级别（如 { "apache": true }）
# - false（默认）：字段存放在 event.fields 子对象中（如 { "fields": { "apache": true } }）
```

##### **二. 在输入时剔除(文件的内容)**

```yaml
filebeat.inputs:
- type: filestream
  id: my-filestream-id
  paths:
    - /var/log/system.log
  exclude_lines: ['^DEBUG']
```

- **作用**：用于指定要从日志文件中排除的行。当 Filebeat 读取日志文件时，会检查每一行是否匹配 `exclude_lines` 中指定的模式，如果匹配，则该行日志将不会被采集。

##### **三. 在输入时只要(文件的内容)**

```yaml
filebeat.inputs:
- type: log
  ...
  include_line: ["ERR", "WARN"]
```

**两者结合**

```yaml
filebeat.inputs:
- type: log
  ...
  include_lines: ['我想要']
  exclude_lines: ['我不要']
```

##### 四. json

```yaml
filebeat.inputs:
- type: log
  ...
  json.keys_under_root: true #将日志 json 格式解析
  json.add_error_key: true   #如果 json key 有重复 则覆盖
  json.message_key: log		  #开启json格式信息提示,有无法解析的会报报错,在日志里可以看到
  include_lines: ['我想要']
  exclude_lines: ['我不要']
```

您必须至少指定以下设置之一才能启用 JSON 解析 模式：

- **`keys_under_root`**

  默认情况下，解码后的 JSON 放在 “json” 键下 在输出文档中。如果启用此设置，则键将复制到顶部 level 在输出文档中。默认值为 false。

- **`overwrite_keys`**

  如果启用了此设置，则 值会覆盖 Filebeat 通常在发生冲突的情况下添加 （type， source， offset 等）。`keys_under_root`

- **`expand_keys`**

  如果启用此设置，Filebeat 将递归 在解码的 JSON 中去点键，并将其扩展为分层对象 结构。例如，将扩展为 . 当 [ECS 记录器](https://github.com/elastic/ecs-logging)生成输入时，应启用此设置。`{"a.b.c": 123}``{"a":{"b":{"c":123}}}`

- **`add_error_key`**

  如果启用此设置，Filebeat 会添加 “error.message” 和 “error.type： json” 键（如果出现 JSON 解组错误） 或者当 a 在配置中定义但不能使用时。`message_key`

- **`message_key`**

  一个可选的配置设置，用于指定 JSON 键 应用 Line Filtering 和 Multiline 设置。如果指定了密钥 必须位于 JSON 对象的顶层，并且与 key 必须是字符串，否则不会有过滤或多行聚合 发生。

- **`document_id`**

  Option 配置设置，将 JSON 键指定为 设置文档 ID。如果已配置，该字段将从原始字段中删除 json 文档并存储在`@metadata._id`

- **`ignore_decoding_error`**

  一个可选的配置设置，用于指定 是否应记录 JSON 解码错误。如果设置为 true，则 errors 不会 被记录下来。默认值为 false。



##### 五. 匹配的文件不要

```yaml
filebeat.inputs:
- type: filestream
  id: my-filestream-id
  paths:
    - /var/log/*.log
  exclude_files: ['error.log']
```

- **作用**：用于指定要排除的整个日志文件。当 Filebeat 扫描指定的路径时，会检查每个文件是否匹配 `exclude_files` 中指定的模式，如果匹配，则该文件将不会被采集。

- 注意事项：

  - `exclude_files` 中的模式也是基于正则表达式的，同样需要确保正则表达式的正确性。

  - 如果有多个文件需要排除，可以使用数组的形式列出，

    例如 `exclude_files: ['error.log', 'access.log']`。

  - `exclude_files` 是在文件级别进行过滤，而 `exclude_lines` 是在行级别进行过滤。因此，如果需要同时排除某些文件和文件中的某些行，可以同时使用这两个参数。

**为什么没有 `include_files`？**

Filebeat 的设计逻辑是：

- **`paths` 本身就是 “包含列表”**，直接指定需要采集的文件路径（支持灵活的路径匹配）。
- **`exclude_files` 是 “排除列表”**，用于在 `paths` 的基础上进一步过滤掉不需要的文件。



##### **常用选项**

`enabled`

使用选项启用和禁用输入。默认情况下，enabled 是 设置为 true。

`tags`

Filebeat 包含在每个已发布字段的标签列表 事件。标签可让您轻松在 Kibana 中选择特定事件或应用 Logstash 中的条件筛选。

```yaml
filebeat.inputs:
- type: log
  . . .
  tags: ["json"]
```

`fields`

您**可以指定以将其他信息添加到 输出**。例如，您可以添加可用于筛选日志的字段 数据。字段可以是标量值、数组、字典或任何嵌套的 这些的组合。默认情况下，您在此处指定的字段将为 分组在输出文档中的子字典下。要存储 custom fields 作为顶级字段，请将 option 设置为 true。 如果在**常规配置中声明了重复字段，则其值 将被此处声明的值覆盖**。

```yaml
filebeat.inputs:
- type: log
  . . .
  fields:
    app_id: query_engine_12
```



#### processors 处理器

**基本语法**

```yaml
processors:
  - <processor_name>:
      when:
        <condition>
      <parameters>

  - <processor_name>:
      when:
        <condition>
      <parameters>

...
```

- `<processor_name>`指定执行某种 的作，例如选择要导出的字段或将元数据添加到 事件。
- `<condition>`指定可选条件。如果 condition 存在，则仅当 condition 为 实现。如果未设置任何条件，则始终执行该作。
- `<parameters>`是要传递给处理器的参数列表。

更复杂版:

```yaml
processors:
  - if:
      <condition>
    then: 
      - <processor_name>:
          <parameters>
      - <processor_name>:
          <parameters>
      ...
    else: 
      - <processor_name>:
          <parameters>
      - <processor_name>:
          <parameters>
      ...
```



##### 丢弃所有消息

```yaml
processors:
  - drop_event:
      when:
        regexp: ###开启正则
          message: "^DBG:"
          
  - drop_event:
      when:
        contains:
          source: "test"
```



#### output

##### output.console 控制台输出

```yaml
output.console:
  pretty: true
```

##### output.elasticsearch

```yaml
output.elasticsearch:
  hosts: ["https://192.168.50.11:9200"]
  username: "elastic"
  password: "你的elastic的密码"
  ssl.certificate_authorities: ["/etc/key/http_ca.crt"]
  ssl.verification_mode: "certificate"
    # 引的生命周期管理需要关闭
  ilm.enabled: false
```



##### **输出到redis**

1. 修改redis的默认用户密码

```bash
vim /etc/redis/redis.conf
```

找到这个行并打开

```bash
##### 安全
# 设置访问密码 redis6.0之前使用requirepass, 6.0+推荐使用 ACL精细控制用户权限
requirepass Jnutter12_  
# 禁用危险命令
```

2. 重启redis

```bash
redis-cli
```

```bash
# redis-cli 
127.0.0.1:6379> shutdown
```

```bash'
redis-server /etc/redis/redis.conf
```

3. 编写filebeat.yml

```bash
vim /tmp/outputRedis.yml
```

```yaml
filebeat.inputs:
  - type: log
    enabled: true
    paths:
      - /var/log/messages*

output.redis:
    hosts: ["192.168.50.30"]
    password: "Jnutter12_"  #默认用户的密码
    key: "filebeat"
    db: 0
    timeout: 5
    

```

```yaml
#多存储redis    
output.redis:
    hosts: ["192.168.50.30:6379"]
    password: "123456"
    key: "default_list"
    keys:
      - key: "nginx"
        when.contains:
          tags: "access"
      - key: "syslog"
        when.contains:
          tags: "syslog"

```

```yaml
#多存储redis在不同的库          
output.redis:
    hosts: ["192.168.240.148:6379"]
    password: "123456"
    key: "default_list"
    keys:
      - key: "nginx"
         db: 0
        when.contains:
          tags: "access"
      - key: "syslog"
        db: 1
        when.contains:
          tags: "syslog"
```

4. 启动filebeat

```bash
filebeat -e -c /tmp/outputRedis.yml
```

5. 到redis客户端查看是否有日志

```bash
redis-cli -h 192.168.50.30 -p 6379 -a Jnutter12_  # 替换为你的 Redis 密码
```

```bash
LRANGE filebeat 0 -1 # 列出列表中所有元素（日志事件以 JSON 格式存储）
```







### 输出到filebeat---->Kafka--->logstatsh---->elasticsearch

#### **创建filebeat文件**

```bash
vim  /tmp/outKafka.yml
```

```bash
filebeat.inputs:
  - type: log
    enabled: true
    paths:
      - /var/log/messages*


output.kafka:
  hosts: ["192.168.50.40:9092"]
  topic: "kafka"
  partition.round_robin:
    reachable_only: false

  required_acks: 1
  compression: gzip
  max_message_bytes: 1000000
```

#### **启动Kafka**

```bash
kafka-server-start.sh /usr/local/kafka3.8.1/config/server.properties &> /var/log/kafka.log &
```

#### **在logstash上编写**

```bash
vim /tmp/logstash.yml
```

```bash
input {
  kafka {
    bootstrap_servers => "192.168.50.40:9092"
    topics => ["kafka"]
    group_id => "logstash-group"
    auto_offset_reset => "latest"
    codec => "json"
    client_id => "logstash-kafka-client"
  }
}

filter {
  json {
    source => "message"
  }
  
  date {
    match => [ "timestamp", "yyyy-MM-dd HH:mm:ss" ]
    target => "@timestamp"
  }
}

output {
  # 输出到 Elasticsearch
  elasticsearch {
    hosts => ["http://192.168.50.11:9200"]
    index => "kafka-%{+yyyy.MM.dd}"
  }

  stdout {
    codec => rubydebug  # 以可读格式输出
  }
}
```

**依次启动**

```bash
/usr/share/logstash/bin/logstash -f /tmp/logstash.yml
```



### 输出到filebeat---->Redis---->logstatsh---->elasticsearch

**第一步,先安装以上的软件**

#### 第一 配置Redis

1. 修改redis的默认用户密码

```bash
vim /etc/redis/redis.conf
```

找到这个行并打开(这个是修改默认用户的密码)一会在输出到filebeat中要用到

```bash
##### 安全
# 设置访问密码 redis6.0之前使用requirepass, 6.0+推荐使用 ACL精细控制用户权限
requirepass Jnutter12_  
# 禁用危险命令
```

2. 重启redis

```bash
redis-cli
```

```bash
# redis-cli 
127.0.0.1:6379> shutdown
```

```bash'
redis-server /etc/redis/redis.conf
```

#### 第二 配置filebeat

1. 编写filebeat.yml

```bash
vim /tmp/outputRedis.yml
```

```yaml
filebeat.inputs:
  - type: log
    enabled: true
    paths:
      - /var/log/messages*

output.redis:
    hosts: ["192.168.50.30"]
    password: "Jnutter12_"  #默认用户的密码
    key: "filebeat"
    db: 0
    timeout: 5
```

```yaml
#多存储redis    
output.redis:
    hosts: ["192.168.50.30:6379"]
    password: "123456"
    key: "default_list"
    keys:
      - key: "nginx"
        when.contains:
          tags: "access"
      - key: "syslog"
        when.contains:
          tags: "syslog"
```

```yaml
#多存储redis在不同的库          
output.redis:
    hosts: ["192.168.240.148:6379"]
    password: "123456"
    key: "default_list"
    keys:
      - key: "nginx"
         db: 0
        when.contains:
          tags: "access"
      - key: "syslog"
        db: 1
        when.contains:
          tags: "syslog"
```

```yaml
#如果你的Redis是一个集群
output.redis:
  #指定redis的 地址，或者集群地址
  #hosts: ["192.168.50.104","192.168.50.105","192.168.50.106"]
  hosts: ["192.168.50.104"]
  #连接redis的密码(默认用户的密码)
  password: "Jnutter12_"
  #指定redis的工作端口
  #port: 6379 可能因版本不同有的版本需要这个
  #指定redis的 库 编号
  db: 0
  #连接redis超时间 5秒
  timeout: 5
  #redis将日志数据以 list 类型存储，key 指定 list的键
  #key: "nginx"

  #如果有多种日志数据，期望 区分，可以用下面的方式将不同的数据存储到不同的 list
  keys:
   - key: "nginx_access"
     when.contains:
       tags: 'access'
   - key: "nginx_error"
     when.contains:
       tags: 'error'
```

#### 第三 编写logstash的配置

```bash
vim /tmp/logredis.conf
```

```yaml
input {
  redis {
    host => "192.168.50.40:9092"
	port => "6379"
	password => "Jnutter12_"
	db => "0"
  }
}

filter {
  json {
    source => "message"
  }
  
  date {
    match => [ "timestamp", "yyyy-MM-dd HH:mm:ss" ]
    target => "@timestamp"
  }
}

output {
  # 输出到 Elasticsearch
  elasticsearch {
    hosts => ["http://192.168.50.11:9200"] #这个在工作时可能用的https服务
    #可以用curl 测试,在控制台 curl http://192.168.50.11:9200或者
    #curl https://192.168.50.11:9200
    #如果是使用https
    #hosts => ["https://192.168.50.11:9200","https://192.168.50.12:9200"] #可指定多台
    #user => "elastic"
    #password => "Jnutter12_"
    #ssl => ture
    #cacert => "/etc/logstatsh/http_ca.crt"
    index => "redis-%{+yyyy.MM.dd}"
  }
  #能在终端看到信息
  stdout {
    codec => rubydebug  # 以可读格式输出
  }
}
```







### 多模块结合使用案例:

##### 1. 收集nginx:

```yaml
filebeat.inputs:
- type: log
  enabled: true
  paths:
   # 收集 /var/log/nginx 目录下的 所有匹配 *.access.log*
   - /var/log/nginx/*.access.log*
  
  tags: ["nginx","access"]

  # exclude_lines: ["error"]  # 不收集日志中包含 "error" 的行
  # include_lines: ["error"]	  # 只收集日志中包含 "error" 的行

  # 排除哪些文件 不考虑收集
  exclude_files: ['.gz$','.zip$','.bz2$']


- type: log
  enabled: true
  paths:
   - /var/log/nginx/*error.log*
  
  tags: ["nginx","error"]
  # 排除哪些文件 不考虑收集
  exclude_files: ['.gz$','.zip$','.bz2$']


# 配置索引模板
setup.template.settings:
  index.number_of_shards: 3    # 主分片数
  index.number_of_replicas: 0  # 副本分片数

# 是否覆盖存在默认模板
setup.template.overwrite: true
# 索引模板名称
setup.template.name: "log-nginx-"
# 运行查询时使用 索引匹配方式
setup.template.pattern: "log-nginx-*"


processors:
 - drop_fields:
     fields: ["offset","log","input","prospector","beat"]


output.elasticsearch:
  hosts: ["https://192.168.50.110:9200"]
  username: "elastic"
  password: "你的elastic管理员密码"
  ssl.certificate_authorities: ["/etc/key/http_ca.crt"]
  ssl.verification_mode: "certificate"
  # 索引的生命周期管理关闭 不会自动失效了
  ilm.enabled: false

  # 指定 日志 存储到 es时创建的索引是什么能,kibana的前端界面看到两个所以
  indices:
    - index: "log-nginx-access-%{+yyyy.MM}"
      # 条件判断 tags 是否包含 "access"
      when.contains:
        tags: "access"

    - index: "log-nginx-error-%{+yyyy.MM}"
      when.contains:
        tags: "error"        

```

#### filebeat模块操作

```bash
ls /etc/filebeat/modules.d/   #放着所有的模块
```

**查看命令帮助**

```bash
filebeat modules -h #查看命令帮助
```

**列出所有自带模块**

```bash
filebeat modules list #列出所有自带模块
```

##### 如何使用模块

**1. 开启模块**

```bash
filebeat modules enable nginx #开启nginx模块
#filebeat modules disable nginx 关闭
```

开启模块后( 查看后缀没有disable )

```bash
ls /etc/filebeat/modules.d/
```



**2. 配置使用模块**

1. 配置filebeat的配置文件

```bash
vim /etc/filebeat/filebeat.yml
```

```ini
# 指定模板配置文件路径
filebeat.config.modules:
  path: /etc/filebeat/modules.d/nginx.yml
  # 是否自动加载 模板配置
  reload.enabled: false
  # 自动加载的 频率
  reload.period: 10s

processors:
 - drop_fields:
     fields: ["offset","log","input","prospector","event"]

output.elasticsearch:
  hosts: ["http://192.168.50.11:9200"]
  ilm.enabled: false

  indices:
    - index: "log-nginx-access-%{+yyyy.MM}"
      when.contains:
        fileset.name: "access"

    - index: "log-nginx-error-%{+yyyy.MM}"
      when.contains:
        fileset.name: "error"

setup.template.name: "log-"
setup.template.pattern: "log-*"
setup.template.overwrite: true
setup.template.settings:
  index.number_of_shards: 2
  index.number_of_replicas: 0
```

2. 配置nginx模块的配置文件

```bash
vim /etc/filebeat/modules.d/nginx.yml
```

```bash
- module: nginx
  # Access logs
  access:
    enabled: true

    # Set custom paths for the log files. If left empty,
    # Filebeat will choose the paths depending on your OS.
    #var.paths:

  # Error logs
  error:
    enabled: true

    # Set custom paths for the log files. If left empty,
    # Filebeat will choose the paths depending on your OS.
    #var.paths:

  # Ingress-nginx controller logs. This is disabled by default. It could be used in Kubernetes environments to parse ingress-nginx logs
  ingress_controller:
    enabled: true

    # Set custom paths for the log files. If left empty,
    # Filebeat will choose the paths depending on your OS.
    #var.paths:

```

**查看已经启动的modules**

```bash
filebeat modules list
```





**前台启动**

```bash
filebeat -e -c /指定的文件路径
```









## logstash

### 官方使用手册

```http
https://www.elastic.co/guide/en/logstash/current/installing-logstash.html
```



### **安装 Logstash**

#### **1. 安装 Java**

```bash
# 安装 OpenJDK 8
sudo yum install -y java-1.8.0-openjdk

# 验证安装
java -version
```

#### **2. 下载并安装 Logstash**

有两种方式安装 Logstash：

##### **方式一：通过 RPM 包安装**

```bash
# 下载 Logstash RPM 包
wget https://artifacts.elastic.co/downloads/logstash/logstash-7.14.0-x86_64.rpm

# 安装 Logstash
sudo rpm -ivh logstash-7.14.0-x86_64.rpm

#创建软连接后续方便直接使用
ln -s /usr/share/logstash/bin/logstash /usr/bin/

#一般的前台启动方式
/usr/share/logstash/bin/logstash -f /tmp/你编写好的.conf

#后台启动
nohup logstash -f /tmp/你编写好的.conf  >> /var/log/logstash/elk.log 2>&1 &
```







##### **方式二：通过 Elastic 官方仓库安装**

```bash
# 导入 Elastic GPG 密钥
sudo rpm --import https://artifacts.elastic.co/GPG-KEY-elasticsearch

# 创建 Elastic 仓库文件
cat <<EOF | sudo tee /etc/yum.repos.d/elastic.repo
[elasticsearch]
name=Elasticsearch repository for 7.x packages
baseurl=https://artifacts.elastic.co/downloads/elasticsearch
gpgcheck=1
gpgkey=https://artifacts.elastic.co/GPG-KEY-elasticsearch
enabled=1
autoclean=1
EOF

# 安装 Logstash
sudo yum install -y logstash
```

------

### **二、配置 Logstash**

#### **1. 配置文件位置**

- **主配置文件**：`/etc/logstash/logstash.yml`
- **JVM 配置文件**：`/etc/logstash/jvm.options`
- **插件配置目录**：`/etc/logstash/conf.d/`

#### **2. 创建第一个配置文件**

创建 `/etc/logstash/conf.d/test.conf` 文件：

```bash
sudo vim /etc/logstash/conf.d/test.conf
```

内容如下：

```conf
input {
  stdin {}  # 从标准输入读取
}

filter {
  grok {
    match => { "message" => "%{COMBINEDAPACHELOG}" }  # 解析 Apache 日志
  }
  date {
    match => [ "timestamp", "dd/MMM/yyyy:HH:mm:ss Z" ]  # 解析时间戳
  }
}

output {
  stdout { codec => rubydebug }  # 输出到控制台
}
```

------

### **三、启动和管理 Logstash**

#### **1. 启动 Logstash**

```bash
# 启动服务
sudo systemctl start logstash

#停止
sudo systemctl stop logstash

# 设置开机自启
sudo systemctl enable logstash

# 查看状态
sudo systemctl status logstash
```

#### **2. 测试配置文件**

在启动前，建议先测试配置文件语法是否正确：

```bash
sudo /usr/share/logstash/bin/logstash -t -f /etc/logstash/conf.d/test.conf
```

#### **3. 运行测试日志**

运行一个简单的测试流程：

```bash
sudo /usr/share/logstash/bin/logstash -e 'input { stdin {} } output { stdout {} }'
```

输入任意文本（如 `Hello, Logstash!`），按回车后会看到处理后的输出。

------

### **四、常用配置示例**

#### **1. 收集系统日志**

```conf
input {
  file {
    path => "/var/log/messages"
    start_position => "beginning"
  }
}

output {
  elasticsearch {
    hosts => ["http://localhost:9200"]
    index => "syslog-%{+YYYY.MM.dd}"
  }
}
```

#### **2. 解析 Apache 日志**

```conf
input {
  file {
    path => "/var/log/httpd/access_log"
  }
}

filter {
  grok {
    match => { "message" => "%{COMBINEDAPACHELOG}" }
  }
}

output {
  elasticsearch {
    hosts => ["http://localhost:9200"]
    index => "apache_logs-%{+YYYY.MM.dd}"
  }
}
```

#### 3. 热图map.conf

```bash
input {
  file {
    path => "/tmp/nginx/*"
    exclude => "beginning"
    tags => ["nginx"]
  }
}
filter {
  grok {
     match => {
         # 或者自定义 采集日志的字段
         "message" => '%{IPV4:remote_ip} - %{USER:remote_user} \[%{HTTPDATE:time}\] "%{WORD:method} %{NOTSPACE:url} %{DATA:protocol}" %{NUMBER:status} %{NUMBER:bytes} "%{NOTSPACE:referer}" "%{DATA:agent}" "%{DATA:ip_list}"'
     }
  }
  geoip {
    source => "remote_ip"       # 你的日志中实际存储 IP 的字段（如 access.log 中的 $remote_addr）
    target => "client"          # 必须添加，指定地理信息的存储位置
  }
}
output {
  elasticsearch {
    hosts => ["http://192.168.50.11:9200"]
    index => "nginxmap-%{+yyyy.MM.dd}"
  }
  stdout {
    codec => rubydebug
  }
}
```



------

### **五、性能优化与生产环境配置**

#### **1. 调整 JVM 堆内存**

编辑 `/etc/logstash/jvm.options`，修改以下参数（根据服务器内存调整）：

```bash
-Xms2g
-Xmx2g
```

#### **2. 启用持久化队列**

编辑 `/etc/logstash/logstash.yml`，启用持久化队列防止数据丢失：

```yaml
queue.type: persisted
```

#### **3. 多线程处理**

编辑 `/etc/logstash/logstash.yml`，设置工作线程数（通常设置为 CPU 核心数）：

```yaml
pipeline.workers: 4
```

------

### **六、防火墙与 SELinux 配置**

#### **1. 开放端口（如使用 TCP/UDP 输入）**

```bash
sudo firewall-cmd --permanent --add-port=5140/tcp
sudo firewall-cmd --permanent --add-port=5140/udp
sudo firewall-cmd --reload
```

#### **2. SELinux 设置**

如果启用了 SELinux，建议将其设置为宽松模式（或根据实际需求配置策略）：

```bash
sudo setenforce 0
sudo sed -i 's/^SELINUX=enforcing/SELINUX=permissive/' /etc/selinux/config
```

------

### **参考文档**

- [Logstash 官方文档](https://www.elastic.co/guide/en/logstash/current/index.html)
- [Grok 模式库](https://github.com/elastic/logstash/tree/main/logstash-core/lib/logstash/patterns)

通过以上步骤，你可以在 **CentOS 7** 上成功部署并运行 Logstash，用于日志收集、处理和转发。如需更复杂场景，可结合插件生态进一步扩展功能。
