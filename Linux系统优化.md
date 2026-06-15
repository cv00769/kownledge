#  limits.conf 与 sysctl.conf 配置

## 1. limits.conf 文件解析

limits.conf 文件是 Linux PAM (Pluggable Authentication Modules) 的一部分，用于限制用户级别的系统资源。

### 文件位置
```
/etc/security/limits.conf
/etc/security/limits.d/*.conf
```

### 配置格式
```
<domain> <type> <item> <value>
```

### 参数说明

#### domain 域
- 用户名
- 组名，前面加 @
- 通配符 * 表示所有用户
- % 表示最大用户数限制（针对用户组）

#### type 类型
- soft - 软限制，用户可自行修改（但不能超过 hard 限制）
- hard - 硬限制，只有 root 用户可以修改
- - - 同时设置 soft 和 hard 限制

#### item 项目
- **nofile** - 最大打开文件数
- **nproc** - 最大进程数
- **memlock** - 最大锁定内存量
- **stack** - 最大栈大小
- **cpu** - CPU 时间（分钟）
- **maxlogins** - 最大登录数
- **priority** - 进程优先级

### 示例配置
```
*               soft    nofile          65535
*               hard    nofile          65535
root            soft    nofile          65535
root            hard    nofile          65535
@developers     hard    nproc           50
tomcat          -       nofile          65535
```

### 注意事项
1. 修改后需要重新登录才能生效
2. 对于服务进程，可能需要在 systemd 服务文件中额外配置
3. 可通过 `ulimit -a` 查看当前用户限制

## 2. sysctl.conf 文件解析

sysctl.conf 用于配置内核参数，影响整个系统的行为。

### 文件位置
```
/etc/sysctl.conf
/etc/sysctl.d/*.conf
```

### 常用参数详解

#### 网络相关
```conf
# 开启 IP 转发（路由器/网关需要）
net.ipv4.ip_forward = 1

# 禁用 ICMP 重定向
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0

# 开启 SYN Cookie 防护 SYN Flood 攻击
net.ipv4.tcp_syncookies = 1

# 调整 TCP 队列大小
net.ipv4.tcp_max_syn_backlog = 8192
net.core.somaxconn = 8192

# TIME_WAIT 状态优化
net.ipv4.tcp_max_tw_buckets = 6000
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_tw_recycle = 1
```

#### 内存相关
```conf
# 调整虚拟内存参数
vm.swappiness = 10

# 内存过量使用策略
vm.overcommit_memory = 1

# 调整脏页写回策略
vm.dirty_ratio = 40
vm.dirty_background_ratio = 10
```

#### 文件系统相关
```conf
# 增加文件描述符限制
fs.file-max = 65535

# 增加 inotify 监视限制
fs.inotify.max_user_watches = 524288
```

#### 内核相关
```conf
# 调整 PID 最大值
kernel.pid_max = 65536

# 内核 panic 后自动重启时间（秒）
kernel.panic = 10
```

### 操作命令
- 查看当前值：`sysctl -a`
- 查看特定参数：`sysctl <parameter>`
- 临时修改：`sysctl -w <parameter>=<value>`
- 永久修改：编辑配置文件后执行 `sysctl -p`

## 3. limits.conf 与 sysctl.conf 的区别

| 特性     | limits.conf               | sysctl.conf            |
| -------- | ------------------------- | ---------------------- |
| 作用范围 | 用户级别                  | 系统级别               |
| 生效对象 | 单个用户或用户组          | 整个系统               |
| 修改权限 | root 用户                 | root 用户              |
| 生效方式 | 需要重新登录              | 立即生效或 sysctl -p   |
| 主要用途 | 限制用户资源使用          | 调整内核参数和系统行为 |
| 文件位置 | /etc/security/limits.conf | /etc/sysctl.conf       |

## 4. 最佳实践建议

1. **limits.conf 配置建议**：
   - 生产环境中合理设置 nofile 和 nproc
   - 为关键服务（如数据库）单独配置用户限制
   - 避免设置过大的 stack 限制

2. **sysctl.conf 配置建议**：
   - 根据服务器角色调整网络参数
   - 高负载服务器优化 TCP 相关参数
   - 数据库服务器调整内存和文件系统参数
   - 谨慎修改不熟悉的参数，可能导致系统不稳定

3. **调试技巧**：
   - 使用 `ulimit -a` 检查用户限制
   - 使用 `sysctl -a` 检查内核参数
   - 使用 `/proc/sys/` 目录下的文件直接查看或修改参数





# TCP Backlog 详解

## 一、基本概念

TCP backlog（积压队列）是指TCP协议栈中用于存放等待应用程序接受的已完成连接（established connections）的队列大小。它影响服务器处理新连接的能力。

## 二、Backlog 队列类型

在Linux系统中，实际上有两个backlog队列：

1. **SYN队列（半连接队列）**
   - 存放已完成SYN-RECEIVED状态但未完成三次握手的连接
   - 大小由 `/proc/sys/net/ipv4/tcp_max_syn_backlog` 控制

2. **Accept队列（全连接队列）**
   - 存放已完成三次握手等待应用调用accept()的连接
   - 大小由应用程序通过listen()函数的backlog参数和系统限制共同决定

## 三、相关系统参数

### 1. 内核参数
```bash
# 查看SYN队列大小
cat /proc/sys/net/ipv4/tcp_max_syn_backlog

# 查看Accept队列最大大小
cat /proc/sys/net/core/somaxconn

# 查看积压连接溢出统计
netstat -s | grep -i "listen"
```

### 2. 修改参数
```bash
# 临时修改
echo 1024 > /proc/sys/net/core/somaxconn
echo 2048 > /proc/sys/net/ipv4/tcp_max_syn_backlog

# 永久修改（添加到/etc/sysctl.conf）
net.core.somaxconn = 1024
net.ipv4.tcp_max_syn_backlog = 2048

# 使配置生效
sysctl -p
```

## 四、应用程序设置

在服务器程序中，通过listen()函数设置backlog：

```c
int listen(int sockfd, int backlog);
```

实际backlog值取以下两者的较小值：
- 应用程序设置的backlog参数
- 系统的somaxconn值

## 五、最佳实践建议

1. **合理设置backlog大小**：
   - 高并发服务器建议设置为1024或更高
   - 需要同时调整应用程序参数和系统参数

2. **监控队列溢出**：
   ```bash
   # 查看溢出情况
   netstat -s | grep -i "listen"
   
   # 输出示例：
   # 1234 times the listen queue of a socket overflowed
   # 5678 SYNs to LISTEN sockets dropped
   ```

3. **典型场景配置**：
   - Nginx: `listen 80 backlog=2048;`
   - Tomcat: 在Connector中配置`acceptCount`
   - 自定义服务：确保listen()的backlog参数足够大

4. **其他优化**：
   - 启用TCP快速打开（`net.ipv4.tcp_fastopen`）
   - 调整SYN重试次数（`net.ipv4.tcp_synack_retries`）

## 六、常见问题排查

1. **连接被拒绝或超时**：
   - 检查是否因backlog太小导致队列溢出
   - 监控`netstat -s`输出中的"dropped"统计

2. **性能瓶颈**：
   - 当QPS高时，即使backlog足够大，也可能因应用accept速度不够导致溢出
   - 需要优化应用接受连接的速度

3. **与并发连接数的关系**：
   - backlog不等于最大并发连接数
   - 它只影响等待被accept的连接数
   - 实际并发连接数由应用架构和资源决定

## 七、不同服务的Backlog配置

### 1. Nginx
```nginx
server {
    listen 80 backlog=2048;
    # ...
}
```
检查当前值：
```bash
ss -ltn 'sport = :80'
```

### 2. Tomcat
在`server.xml`中配置：
```xml
<Connector port="8080" protocol="HTTP/1.1"
           acceptCount="1024" 
           maxConnections="10000"/>
```

### 3. Redis
默认值通常为511，可在配置文件中修改：
```
tcp-backlog 511
```

## 八、内核参数详解

1. **net.core.somaxconn**
   - 默认值：通常为128（不同系统可能不同）
   - 限制所有socket的backlog上限

2. **net.ipv4.tcp_max_syn_backlog**
   - 默认值：通常为256
   - 控制SYN队列大小

3. **net.ipv4.tcp_syncookies**
   - 防御SYN洪泛攻击
   - 当SYN队列满时启用cookie机制

## 九、性能影响

1. **backlog太小**：
   - 导致连接被丢弃
   - 客户端遇到连接错误
   - 降低服务器吞吐量

2. **backlog太大**：
   - 消耗更多内核内存
   - 可能掩盖应用处理能力不足的问题
   - 客户端可能经历长延迟后才收到拒绝

## 十、总结

1. TCP backlog是影响服务器连接处理能力的关键参数
2. 需要同时配置应用程序参数和系统内核参数
3. 理想值取决于服务器负载和应用accept速度
4. 监控队列溢出是识别问题的关键
5. 生产环境建议设置为1024或更高，并根据实际负载调整



# nofile 数量调整

`nofile`（Number of Open Files）是 Linux 系统中一个重要的内核参数，它限制了一个进程可以打开的文件描述符数量。对于高并发的 MongoDB 服务器，适当调整这个值非常重要。

## 查看当前 nofile 限制

### 查看系统全局限制
```bash
cat /proc/sys/fs/file-max
```

### 查看用户级限制
```bash
ulimit -n
```

### 查看 MongoDB 进程的实际限制
```bash
cat /proc/$(pgrep mongod)/limits | grep "Max open files"
```

## 临时修改 nofile 限制

```bash
ulimit -n 65536
```

注意：这种方法只在当前会话有效，重启后会失效。

## 永久修改 nofile 限制

### 1. 修改系统全局限制

编辑 `/etc/sysctl.conf` 文件：
```bash
vi /etc/sysctl.conf
```

添加或修改以下行：
```
fs.file-max = 2097152
```

应用更改：
```bash
sysctl -p
```

### 2. 修改用户级限制

编辑 `/etc/security/limits.conf` 文件：
```bash
vi /etc/security/limits.conf
```

添加以下内容（为 MongoDB 用户设置，通常是 mongod）：
```
mongod soft nofile 65536
mongod hard nofile 65536
* soft nofile 65536
* hard nofile 65536
```

### 3. 对于 systemd 服务（CentOS 7+）

编辑 MongoDB 的 systemd 服务文件：
```bash
vi /usr/lib/systemd/system/mongod.service
```

在 `[Service]` 部分添加：
```
LimitNOFILE=64000
```

然后重新加载 systemd 配置：
```bash
systemctl daemon-reload
systemctl restart mongod
```

## 推荐的 nofile 值

对于 MongoDB 生产环境，建议设置：
- 最小值：`64000`
- 理想值：`unlimited` 或 `200000` 以上（如果系统资源允许）

## 验证修改是否生效

```bash
# 重新登录后检查
ulimit -n

# 检查 MongoDB 进程的限制
cat /proc/$(pgrep mongod)/limits | grep "Max open files"
```

## 注意事项

1. 修改后需要重启 MongoDB 服务才能生效
2. 过高的值可能会消耗过多系统资源
3. 在生产环境中，建议先在测试环境验证
4. 对于容器化部署，还需要在容器层面进行相应配置



# vm.max_map_count 优化

`vm.max_map_count` 是 Linux 内核中一个重要的内存管理参数，尤其对于 MongoDB、Elasticsearch 等内存密集型应用至关重要。

## 什么是 `vm.max_map_count`

`vm.max_map_count` 定义了进程可以拥有的**内存映射区域**的最大数量。每个内存映射通常对应：
- 内存映射文件
- 动态库加载
- 线程栈
- 共享内存段

MongoDB 的 WiredTiger 存储引擎会创建大量内存映射，因此需要适当增加此值。

## 查看当前值

```bash
sysctl vm.max_map_count
# 或
cat /proc/sys/vm/max_map_count
```

默认值通常为 `65530`，对于 MongoDB 生产环境可能不足。

## 临时修改（立即生效）

```bash
sysctl -w vm.max_map_count=262144
```

## 永久修改（重启后仍有效）

### 方法1：修改 sysctl.conf

1. 编辑配置文件：
   ```bash
   vi /etc/sysctl.conf
   ```

2. 添加或修改以下行：
   ```
   vm.max_map_count=262144
   ```

3. 应用更改：
   ```bash
   sysctl -p
   ```

### 方法2：创建单独配置文件

1. 创建新配置文件：
   ```bash
   vi /etc/sysctl.d/99-mongodb.conf
   ```

2. 添加内容：
   ```
   vm.max_map_count=262144
   ```

3. 应用配置：
   ```bash
   sysctl --system
   ```

## 推荐值

| 应用场景      | 推荐值  | 说明                     |
| ------------- | ------- | ------------------------ |
| 开发/测试环境 | 262144  | (256K) 基本满足需求      |
| 生产环境      | 1048576 | (1M) 高负载/大数据量场景 |
| 超大集群      | 2097152 | (2M) 极端情况使用        |

## 验证修改是否生效

```bash
sysctl vm.max_map_count
# 或
cat /proc/sys/vm/max_map_count
```

## MongoDB 专用优化建议

1. **结合 WiredTiger 配置**：
   ```yaml
   storage:
     wiredTiger:
       engineConfig:
         cacheSizeGB: 16  # 根据物理内存调整
   ```

2. **监控内存使用**：
   ```bash
   # 查看MongoDB内存映射
   pmap -x $(pgrep mongod) | head -20
   ```

3. **完整内核优化组合**：
   ```
   vm.swappiness=1
   vm.dirty_ratio=15
   vm.dirty_background_ratio=5
   vm.max_map_count=262144
   ```

## 注意事项

1. 修改后**不需要重启 MongoDB**，会立即生效
2. 值设置过高可能导致内存浪费，需根据实际负载调整
3. 在容器环境中，需要在宿主机上修改此参数
4. 对于 Kubernetes 部署，可能需要设置 Pod 的 `securityContext`：
   ```yaml
   securityContext:
     sysctls:
     - name: vm.max_map_count
       value: "262144"
   ```

5. 如果遇到 `mmap failed` 或 `too many open files` 错误，可能需要同时优化 `nofile` 限制

通过合理设置 `vm.max_map_count`，可以显著提高 MongoDB 在高并发、大数据量场景下的稳定性和性能。



---

# CentOS 7 网络性能优化指南  
**通过 `sysctl.conf` 调优内核参数**  

---

## 一、配置文件位置  
- **主配置文件**：`/etc/sysctl.conf`  
- **运行时配置**：`/proc/sys/net/` 目录下的各个参数文件  
- **自定义配置**：可在 `/etc/sysctl.d/` 下创建独立配置文件（如 `90-network-optimization.conf`）

---

## 二、核心网络参数优化  

### 1. TCP/IP 协议栈优化  
在 `/etc/sysctl.conf` 中添加或修改以下参数：  

```bash
# 启用TCP时间戳（避免NAT环境问题）
net.ipv4.tcp_timestamps = 1

# 启用TCP窗口缩放（提升高延迟网络性能）
net.ipv4.tcp_window_scaling = 1

# 增大TCP最大半连接数（防御SYN Flood攻击）
net.ipv4.tcp_max_syn_backlog = 8192

# 增大已建立连接队列长度
net.core.somaxconn = 32768

# 增大系统端口范围
net.ipv4.ip_local_port_range = 1024 65535

# 快速回收TIME-WAIT状态连接（慎用NAT环境）
net.ipv4.tcp_tw_recycle = 0       # CentOS 7.4+已移除该参数
net.ipv4.tcp_tw_reuse = 1         # 允许重用TIME-WAIT sockets

# 保持连接检测参数
net.ipv4.tcp_keepalive_time = 600
net.ipv4.tcp_keepalive_intvl = 30
net.ipv4.tcp_keepalive_probes = 5
```

### 2. 网络设备调优  
```bash
# 增大网络设备队列长度
net.core.netdev_max_backlog = 50000

# 增大内核接收缓冲区范围
net.core.rmem_max = 16777216
net.core.wmem_max = 16777216

# TCP缓冲区默认/最大设置
net.ipv4.tcp_rmem = 4096 87380 16777216
net.ipv4.tcp_wmem = 4096 65536 16777216

# 控制并发异步IO请求数
fs.aio-max-nr = 1048576
```

### 3. 防御DDoS攻击配置  
```bash
# 启用SYN Cookies
net.ipv4.tcp_syncookies = 1

# 减少无效连接探测响应
net.ipv4.tcp_synack_retries = 2

# 限制ICMP请求速率
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
```

---

## 三、应用配置并验证  

### 1. 加载新配置  
```bash
# 立即生效（无需重启）
sysctl -p

# 如果使用自定义文件
sysctl -p /etc/sysctl.d/90-network-optimization.conf
```

### 2. 验证参数生效  
```bash
# 检查单个参数（例如somaxconn）
sysctl net.core.somaxconn

# 查看所有生效的网络参数
sysctl -a | grep -E 'net.ipv4|net.core'
```

### 3. 测试网络性能  
```bash
# 使用iperf3测试带宽
yum install -y iperf3
iperf3 -s -p 5201  # 服务端
iperf3 -c <server_ip> -p 5201  # 客户端

# 监控TCP连接状态
ss -s
```

---

## 四、参数详解表  

| **参数**                       | **推荐值**      | **作用说明**                                                 |
| ------------------------------ | --------------- | ------------------------------------------------------------ |
| `net.core.somaxconn`           | 32768           | 定义每个端口最大监听队列长度（需配合应用配置，如Nginx的`backlog`参数） |
| `net.ipv4.tcp_max_syn_backlog` | 8192            | 控制半连接队列大小，防御SYN Flood攻击                        |
| `net.ipv4.tcp_rmem`            | 4096 87380 16MB | TCP接收缓冲区最小值/默认值/最大值（动态调整）                |
| `net.ipv4.tcp_wmem`            | 4096 65536 16MB | TCP发送缓冲区最小值/默认值/最大值                            |
| `net.ipv4.tcp_tw_reuse`        | 1               | 允许将TIME-WAIT sockets重新用于新的TCP连接（适用于高并发短连接场景） |
| `net.core.netdev_max_backlog`  | 50000           | 网卡接收数据包的速率大于内核处理速率时，队列的最大包数       |

---

## 五、注意事项  

1. **生产环境测试**：  
   - 先在测试环境验证参数影响  
   - 使用`sysctl -w`临时修改单个参数测试（重启失效）  

2. **硬件适配**：  
   - 高配置服务器可进一步增大缓冲区值（如`net.core.rmem_max=32MB`）  
   - 低内存机器需调小值避免OOM  

3. **应用兼容性**：  
   - 某些Java应用需要同步调整`-XX:+UseLinuxPosixThreadCPUClocks`等JVM参数  
   - Nginx需匹配`worker_connections`与`somaxconn`  

4. **云环境限制**：  
   - 阿里云ECS的某些参数可能被hypervisor层限制（如`net.ipv4.tcp_tw_recycle`）  

---

## 六、恢复默认值  

```bash
# 备份当前配置
cp /etc/sysctl.conf /etc/sysctl.conf.bak

# 恢复默认值（删除添加的行）
vi /etc/sysctl.conf

# 重新加载
sysctl -p
```

通过以上优化，可显著提升CentOS 7在高并发网络场景下的性能（实测可提升30%以上的TCP连接吞吐量）。建议结合监控工具（如`nethogs`、`iftop`）持续观察调整效果。



# CentOS 系统安全加固参考

## 一、系统基础安全加固

### 1. 账户与认证安全

#### 1.1 账户策略配置
```bash
# 编辑登录策略
vim /etc/login.defs
```
建议配置：
```
PASS_MAX_DAYS 90     # 密码最长使用期限
PASS_MIN_DAYS 7      # 密码最短使用期限
PASS_MIN_LEN 10      # 密码最小长度
PASS_WARN_AGE 14     # 密码到期前警告天数
```

#### 1.2 禁用不必要的用户
```bash
# 锁定不必要账户
usermod -L sync
usermod -L shutdown
usermod -L halt
usermod -L operator

# 或直接禁止shell访问
usermod -s /sbin/nologin <username>
```

#### 1.3 配置sudo权限
```bash
visudo
```
建议：
- 限制sudo使用必须密码
- 按需授权，避免全权授予

### 2. SSH安全加固

#### 2.1 修改SSH配置文件
```bash
vim /etc/ssh/sshd_config
```
关键配置项：
```
Port 2222                     # 修改默认端口
Protocol 2                    # 仅使用SSHv2
PermitRootLogin no            # 禁止root直接登录
MaxAuthTries 3                # 最大尝试次数
ClientAliveInterval 300       # 客户端活跃检查间隔
ClientAliveCountMax 0         # 超时自动断开
AllowUsers user1 user2        # 仅允许特定用户登录
DenyUsers baduser1 baduser2   # 禁止特定用户登录
```

#### 2.2 使用密钥认证
```bash
# 生成密钥对
ssh-keygen -t rsa -b 4096

# 上传公钥到服务器
ssh-copy-id -i ~/.ssh/id_rsa.pub user@host -p 2222
```

### 3. 文件系统安全

#### 3.1 关键目录权限设置
```bash
chmod 750 /etc/rc.d/init.d/
chmod 600 /etc/ssh/sshd_config
chmod 700 /root
chmod 600 /etc/shadow
```

#### 3.2 文件属性保护
```bash
chattr +i /etc/passwd
chattr +i /etc/shadow
chattr +i /etc/group
chattr +i /etc/gshadow
```

## 二、网络安全加固

### 1. 防火墙配置

#### 1.1 使用firewalld
```bash
systemctl enable firewalld
systemctl start firewalld

# 基本规则配置
firewall-cmd --permanent --add-port=2222/tcp
firewall-cmd --permanent --add-service=http
firewall-cmd --reload
```

#### 1.2 高级规则示例
```bash
# 限制SSH访问IP
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="192.168.1.0/24" port port="2222" protocol="tcp" accept'

# 防DDOS基础配置
firewall-cmd --permanent --add-rich-rule='rule protocol value="tcp" accept limit value="25/m" log'
```

### 2. 内核参数优化

编辑`/etc/sysctl.conf`：
```conf
# 禁用ICMP重定向
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0

# 防SYN Flood攻击
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_max_syn_backlog = 8192

# 禁用IP源路由
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# 开启恶意ICMP错误消息保护
net.ipv4.icmp_ignore_bogus_error_responses = 1
```

生效配置：
```bash
sysctl -p
```

## 三、服务与进程安全

### 1. 服务管理

#### 1.1 禁用不必要服务
```bash
systemctl disable bluetooth
systemctl disable cups
systemctl disable postfix
```

#### 1.2 服务权限控制
```bash
# 检查服务运行账户
ps aux | grep <service>

# 修改服务运行账户
vim /usr/lib/systemd/system/<service>.service
[Service]
User=limiteduser
Group=limitedgroup
```

### 2. SELinux配置

#### 2.1 检查SELinux状态
```bash
sestatus
getenforce
```

#### 2.2 配置建议
```bash
# 修改为enforcing模式
vim /etc/selinux/config
SELINUX=enforcing

# 常用命令
setenforce 1       # 临时启用
setenforce 0       # 临时禁用
restorecon -Rv /   # 恢复文件上下文
```

## 四、日志与监控

### 1. 日志配置增强

#### 1.1 配置rsyslog
```bash
vim /etc/rsyslog.conf
```
增加配置：
```
# 记录su命令使用
authpriv.* /var/log/sulog

# 记录所有用户执行的命令
local7.* /var/log/commands.log
```

#### 1.2 配置logrotate
```bash
vim /etc/logrotate.conf
```
建议配置：
```
weekly
rotate 26
compress
dateext
missingok
notifempty
```

### 2. 入侵检测配置

#### 2.1 安装配置AIDE
```bash
yum install aide
aide --init
mv /var/lib/aide/aide.db.new.gz /var/lib/aide/aide.db.gz

# 定期检查
aide --check
```

#### 2.2 配置fail2ban
```bash
yum install epel-release
yum install fail2ban

# 配置SSH防护
vim /etc/fail2ban/jail.local
[sshd]
enabled = true
port = 2222
filter = sshd
logpath = /var/log/secure
maxretry = 3
bantime = 3600
```

## 五、高级安全配置

### 1. 内核模块安全

#### 1.1 禁用危险模块
```bash
echo "install cramfs /bin/true" >> /etc/modprobe.d/disable.conf
echo "install freevxfs /bin/true" >> /etc/modprobe.d/disable.conf
echo "blacklist usb-storage" >> /etc/modprobe.d/disable.conf
```

#### 1.2 检查已加载模块
```bash
lsmod | grep -i <module_name>
```

### 2. 资源限制配置

编辑`/etc/security/limits.conf`：
```
* hard core 0           # 禁止生成core文件
* hard nproc 500       # 限制用户进程数
* hard nofile 65535    # 限制文件打开数
```

### 3. 定期安全更新

```bash
# 配置自动安全更新
yum install yum-cron
vim /etc/yum/yum-cron.conf
update_cmd = security
apply_updates = yes

systemctl enable yum-cron
systemctl start yum-cron
```

## 六、安全审计与检查

### 1. 使用OpenSCAP进行安全审计
```bash
yum install openscap-scanner scap-security-guide
oscap xccdf eval --profile xccdf_org.ssgproject.content_profile_standard \
--results scan-results.xml \
--report scan-report.html \
/usr/share/xml/scap/ssg/content/ssg-centos7-ds.xml
```

### 2. 定期安全检查清单

1. 检查异常用户：`awk -F: '($3 == 0) {print $1}' /etc/passwd`
2. 检查空密码账户：`awk -F: '($2 == "") {print $1}' /etc/shadow`
3. 检查SUID/SGID文件：`find / -perm -4000 -o -perm -2000 -type f -exec ls -l {} \;`
4. 检查未授权的世界可写文件：`find / -perm -2 -type f -exec ls -l {} \;`
5. 检查未授权的世界可写目录：`find / -perm -2 -type d -exec ls -ld {} \;`





# CentOS 7 打补丁全面指南

## 一、补丁管理基础

### 1.1 CentOS 补丁类型
- **安全补丁**：修复安全漏洞（标记为 `security`）
- **错误修复**：修复软件功能问题（标记为 `bugfix`）
- **增强更新**：功能改进或新增特性（标记为 `enhancement`）

### 1.2 补丁来源
- 官方仓库：通过 yum 从 CentOS 官方镜像获取
- EPEL 仓库：额外软件包的更新
- 第三方仓库：如 Remi、IUS 等（需谨慎使用）

## 二、标准补丁更新流程

### 2.1 检查可用更新
```bash
# 检查所有可用更新
yum check-update

# 仅检查安全更新
yum --security check-update

# 查看特定软件包可更新版本
yum list updates <package_name>
```

### 2.2 执行更新
```bash
# 更新所有软件包（包括内核）
yum update

# 仅更新安全相关补丁（推荐生产环境使用）
yum --security update

# 更新指定软件包
yum update <package_name1> <package_name2>

# 模拟更新（不实际执行）
yum update --assumeno
```

### 2.3 内核更新特别处理
```bash
# 查看已安装内核
rpm -q kernel

# 仅更新非内核软件包
yum --exclude=kernel* update

# 清理旧内核（保留最新3个）
package-cleanup --oldkernels --count=3
```

## 三、自动化补丁管理

### 3.1 配置 yum-cron 自动更新
```bash
# 安装 yum-cron
yum install yum-cron

# 配置自动更新策略
vim /etc/yum/yum-cron.conf
```
关键配置项：
```
update_cmd = security       # 仅应用安全更新
download_updates = yes      # 下载更新
apply_updates = yes/no      # 是否自动应用（生产环境建议no）
emit_via = email            # 发送邮件通知
email_to = admin@example.com # 通知邮箱
```

```bash
# 启用并启动服务
systemctl enable yum-cron
systemctl start yum-cron
```

### 3.2 使用无人值守更新
```bash
# 安装所需工具
yum install yum-utils

# 创建自动更新脚本
cat > /usr/local/bin/auto-update.sh <<'EOF'
#!/bin/bash
LOG_FILE="/var/log/auto-update.log"
echo "Update started at $(date)" >> $LOG_FILE
yum --security update -y >> $LOG_FILE 2>&1
needrestart -r a -l >> $LOG_FILE 2>&1
echo "Update completed at $(date)" >> $LOG_FILE
EOF

chmod +x /usr/local/bin/auto-update.sh

# 设置每周自动执行
echo "0 3 * * 1 root /usr/local/bin/auto-update.sh" > /etc/cron.d/auto-update
```

## 四、高级补丁管理技巧

### 4.1 创建本地补丁仓库
```bash
# 安装必要工具
yum install createrepo yum-utils

# 创建本地目录
mkdir -p /var/local/repos/updates

# 下载指定更新包
yumdownloader --resolve --destdir=/var/local/repos/updates <package_name>

# 创建仓库索引
createrepo /var/local/repos/updates

# 创建本地仓库配置
cat > /etc/yum.repos.d/local-updates.repo <<EOF
[local-updates]
name=Local Updates Repository
baseurl=file:///var/local/repos/updates
enabled=1
gpgcheck=0
EOF
```

### 4.2 补丁回滚操作
```bash
# 查看事务历史
yum history

# 回滚特定事务
yum history undo <transaction_id>

# 查看软件包变更历史
rpm -q --changelog <package_name>

# 降级到特定版本
yum downgrade <package_name>-<version>
```

## 五、生产环境最佳实践

### 5.1 补丁管理策略
1. **测试环境先行**：所有补丁先在测试环境验证
2. **维护更新窗口**：固定时间进行更新操作
3. **分级更新**：按业务重要性分批更新服务器
4. **备份机制**：更新前做好系统和数据备份
5. **回滚计划**：准备详细的回滚方案

### 5.2 关键检查点
```bash
# 更新前检查
rpm -qa --last | head       # 查看最近安装的软件包
df -h                       # 检查磁盘空间
free -h                     # 检查内存使用

# 更新后验证
journalctl -xe              # 检查系统日志
systemctl --failed          # 检查失败服务
ss -tulnp                  # 检查网络服务状态
```



## 六、常见问题解决

### 6.1 依赖问题处理
```bash
# 尝试清理缓存
yum clean all
rm -rf /var/cache/yum/*

# 排除问题包
yum update --exclude=problem-package

# 手动解决依赖
yum deplist <package_name>
```

### 6.2 空间不足处理
```bash
# 清理旧软件包
yum clean packages

# 清理旧内核
package-cleanup --oldkernels --count=2

# 扩展根分区（LVM环境）
lvextend -L +5G /dev/centos/root
xfs_growfs /dev/centos/root
```

