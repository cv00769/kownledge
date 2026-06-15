# doker

## doker简介

Doker官网:[https://www.docker.com](https://www.docker.com/)
Github Docker 源码：https://github.com/docker/docker-ce
Doker 镜像仓库官网：https://hub.docker.com/     一般打不开要开梯子
Doker 文档官网：[https://docs.docker.com/](https://hub.docker.com/)

### 1.什么是docker

Docker 是一个开源的应用容器引擎，基于 [Go 语言](https://www.runoob.com/go/go-tutorial.html) 并遵从 Apache2.0 协议开源。
Docker 可以让开发者打包他们的应用以及依赖包到一个轻量级、可移植的容器中，然后发布到任何流行的 Linux 机器上，也可以实现虚拟化。
容器是完全使用沙箱机制，相互之间不会有任何接口（类似 iPhone 的 app）,更重要的是容器性能开销极低。
Docker 从 17.03 版本之后分为 CE（Community Edition: 社区版） 和 EE（Enterprise Edition: 企业版），我们用社区版就可以了。

### 2.docker设计目标

2.1：提供一个简单的应用程序打包工具，可以将应用程序和它相关依赖的包都会打进去
2.2：开发人员和运维人员职责逻辑分离，开发人员只需要关心如何打包容器，运维人员只需要关心怎么去管理这些容器，不需要关心里面具体的配置
2.3：多环境保持一致性，不管测试环境正式环境，只需要部署docker镜像

3：docker基本组成
3.1：docker client 客户端(docker命令)
3.2：docker daemon docker守护进程
3.3：docker images 镜像
3.4：docker container 容器 
3.5：docker registry 镜像仓库

4.docker容器和虚拟机的比较



5:  镜像的概念
5.1：什么是镜像
它是一个分层存储的文件，是一个软件环境，一个镜像可以创建多个容器，一种标准化的交付，一个不包含liunx内核的精简的操作系统

5.2：在哪里下载镜像

```http
https://hub.docker.com/explore
```

是由docker公司维护的公共的注册中心，包含大量的容器镜像，docker工具默认从这个地址下载镜像



5.3：配置国内下载镜像地址，由于官方在国外，下载很慢，需要配置一个国内的下载地址

6.镜像与容器的关联
一个镜像可包含多个容器，容器是在镜像的最上面加了一层读写层，镜像里面的文件改动时，它不会直接改动镜像，而是将要改动的文件拷贝到读写层，如果容器删除了，最上面的读写层也就删除了，改动也就丢失了，所以无论多少个容器共享一个镜像，所做的写操作都是从镜像的文件系统中复制过来操作的，并不会修改镜像的源文件，这种方式提高了磁盘的利用率。如果想持久化这些改动，可以通过docker commit将容器保存成一个新镜像。

7.Docker的应用场景
• Web 应用的自动化打包和发布。
• 自动化测试和持续集成、发布。
• 在服务型环境中部署和调整数据库或其他的后台应用。
• 从头编译或者扩展现有的 OpenShift 或 Cloud Foundry 平台来搭建自己的 PaaS 环境。

## Docker架构

![img](D:\photo\docker-architecture-17471841079453.webp)

包括三个基本概念:
• 镜像（Image）：Docker 镜像（Image），就相当于是一个 root 文件系统。比如官方镜像 ubuntu:16.04 就包含了完整的一套 Ubuntu16.04 最小系统的 root 文件系统。
• 容器（Container）：镜像（Image）和容器（Container）的关系，就像是面向对象程序设计中的类和实例一样，镜像是静态的定义，容器是镜像运行时的实体。容器可以被创建、启动、停止、删除、暂停等。
• 仓库（Repository）：仓库可看成一个代码控制中心，用来保存镜像。
Docker 使用客户端-服务器 (C/S) 架构模式，使用远程API来管理和创建Docker容器。
Docker 容器通过 Docker 镜像来创建。
容器与镜像的关系类似于面向对象编程中的对象与类。

## doker的安装

安装Docker的官方文档:

```http
https://docs.docker.com
```







## Docker镜像加速

```bash
vim /etc/docker/daemon.json
```

以下二选一

```ini
{
"registry-mirrors": [
"https://proxy.1panel.live",
"https://docker.1panel.top",
"https://docker.m.daocloud.io",
"https://docker.1ms.run",
"https://docker.ketches.cn"
]
}
```

```ini
{
"registry-mirrors": [
"https://docker.m.daocloud.io",
"https://noohub.ru",
"https://huecker.io",
"https://dockerhub.timeweb.cloud",
"https://0c105db5188026850f80c001def654a0.mirror.swr.myhuaweicloud.com",
"https://5tqw56kt.mirror.aliyuncs.com",
"https://docker.1panel.live",
"http://mirrors.ustc.edu.cn/",
"http://mirror.azure.cn/",
"https://hub.rat.dev/",
"https://docker.ckyl.me/",
"https://docker.chenby.cn",
"https://docker.hpcloud.cloud",
"https://docker.m.daocloud.io"
]
}
```

```bash
systemctl daemon-reload
systemctl restart docker
```



dockerd服务的一些参数可以通过启动时指定，也可以通过配置/etc/docker/daemon.json文件启动时加载生效

dockerd  --help可以查看到想要配置的参数的解释
例如
**# dockerd  --data-root /var/lib/docker   --log-level info   --log-driver  json-file   .......**

例如: 配置daemon.json 配置文件

```bash
# vim   /etc/docker/daemon.json
{
     "data-root":"/var/lib/docker",
     "log-driver":"json-file",
     "log-level":"info",
     "Default-Runtime" : io.containerd.runc.v2     #修改docker与linux的内核交互的插件
}
# systemctl  daemon-reload
# systemctl   restart docker
```

文档:https://docs.docker.com/config/daemon/

json文件示例: https://docs.docker.com/engine/reference/commandline/dockerd/









## 深度解析docker的底层原理

Docker 是目前最流行的容器化技术，其核心在于利用 Linux 内核特性（如 Namespace、Cgroups、UnionFS）实现轻量级虚拟化。下面从 架构、核心组件、资源隔离、镜像存储、网络模型 等方面深入解析 Docker 的底层机制。  

### 1.Docker 架构

Docker 采用 Client-Server 架构，主要包含：
Docker Client：用户命令行工具（docker run）。
 Docker Daemon（dockerd）：核心服务，管理容器生命周期。
Containerd：负责容器运行时（如创建、停止容器）。
runc：底层 OCI（Open Container Initiative）标准实现，直接调用 Linux 内核功能。

用户 → Docker CLI → Docker Daemon → Containerd → runc → Linux Kernel



### 2.Docker 核心底层技术

2.1 Linux Namespace（进程隔离）
Docker 使用 Namespace 实现进程、网络、文件系统等资源的隔离：

| NAMESPACE         | 作用           | DOCKER 中的应用                    |
| ----------------- | -------------- | ---------------------------------- |
| PID Namespace     | 进程隔离       | 容器内进程PID=1，独立于宿主机      |
| Network Namespace | 网络隔离       | 容器拥有独立ip，端口，路由表       |
| Mount Namespace   | 文件系统隔离   | 容器内/独立挂载点                  |
| UTS Namespace     | 主机名隔离     | 容器可以自定义hostname             |
| IPC Namespace     | 进程间通信隔离 | 容器内进程通信(如共享内存)独立     |
| User Namespace    | 用户权限隔离   | 容器内root用户映射到宿主机普通用户 |

示例：查看容器的 Namespace  
ls -l /proc/<容器PID>/ns  # 查看容器的所有 Namespace



2.2 Cgroups（资源限制）
Cgroups（Control Groups） 由 Linux 内核提供，用于限制容器资源：

| CGROUPS子系统功能 |                                       |
| :---------------: | ------------------------------------- |
|        cpu        | CPU 使用率限制（如 --cpus=0.5）。     |
|      memory       | 内存限制（如 --memory=500M）。        |
|       blkio       | 磁盘 I/O 限制（如限制读写速度）。     |
|      devices      | 设备访问控制（如禁止访问 /dev/sda）。 |
|      net_cls      | 网络流量分类（结合 TC 限速）。        |

示例：查看容器的 Cgroup  
cat /sys/fs/cgroup/memory/docker/<容器ID>/memory.limit_in_bytes





2.3 UnionFS（联合文件系统）
Docker 使用 UnionFS 实现镜像分层存储和容器可写层：
镜像层（只读）：Dockerfile 每行指令生成一层（如 FROM、RUN）。
容器层（可写）：运行时在镜像层之上添加可写层（Copy-on-Write 机制）。

常见 UnionFS 实现：
OverlayFS（默认）：高性能，lowerdir（镜像层）+ upperdir（容器层）+ merged（最终视图）。
AUFS（早期版本使用）：已被 OverlayFS 取代。
devicemapper：适用于某些旧版 Linux 发行版。

示例：查看容器的文件系统挂载  
mount | grep overlay  # 查看 OverlayFS 挂载信息



### 3.Docker 镜像与容器

3.1 镜像（Image）
本质：由一系列只读层（Layer）组成的文件系统快照。
存储位置：默认在 /var/lib/docker/overlay2/（OverlayFS 驱动）。
构建过程：
FROM alpine:3.14          # 基础镜像层
RUN apk add curl         # 新增一层（安装 curl）
COPY app.py /app/        # 新增一层（复制文件）每行指令生成一个 Layer，最终组成镜像。

3.2 容器（Container）
本质：镜像的运行时实例，包含：
可写层（存储运行时修改）。
Namespace + Cgroups（隔离环境）。
生命周期：
docker create → docker start → docker stop → docker rm



### 4.网络模型

Docker 默认提供 5 种网络模式：

| 网络模式   | 特点                                   | 使用场景           |
| ---------- | -------------------------------------- | ------------------ |
| bridge默认 | 虚拟网桥 docker0，容器分配独立 IP。    | 单机容器通信。     |
| host       | 直接使用宿主机网络栈（无隔离）。       | 高性能场景。       |
| none       | 无网络（需手动配置）。                 | 特殊安全需求。     |
| overlay    | 跨主机容器通信（Swarm/K8s）。          | 集群部署。         |
| macvlan    | 容器直接绑定物理网卡（获取真实 MAC）。 | 需要直连物理网络。 |

示例：查看 Docker 网络  
docker network ls
ip addr show docker0  # 查看默认网桥



### 5.Docker 存储卷（Volume）

• 作用：持久化容器数据，绕过 UnionFS 的可写层。
• 类型：
• 匿名卷：docker run -v /data（自动生成卷名）。
• 命名卷：docker run -v my_volume:/data（显式指定卷名）。
• 绑定挂载：docker run -v /host/path:/container/path（直接挂载宿主机目录）。

数据存储位置：
/var/lib/docker/volumes/  # 命名卷默认存储路径

### 6.Docker 与虚拟机的区别


![](C:\Users\w'y'z\Desktop\4.28图库\docker1.png)



### 7.总结：Docker 底层核心

\1. Namespace → 提供进程、网络、文件系统等隔离。  

\2. Cgroups → 限制 CPU、内存等资源。  

\3. UnionFS → 实现镜像分层和容器可写层。  

\4. 网络模型 → bridge/host/overlay 等满足不同需求。  

\5. Volume → 持久化存储绕过容器生命周期成为宿主机的生命周期。  

**Docker 的本质：**
轻量级虚拟化（基于 Linux 内核特性）。
镜像分层（UnionFS 实现高效存储）。 
声明式配置（Dockerfile 定义环境）。  



## docker的命令

### 容器生命周期管理

#### Docker run

**语法**

```bash
docker run [OPTIONS] IMAGE [COMMAND] [ARG...]
```

**常用参数说明：**

- **`-d`**: 后台运行容器并返回容器 ID。
- **`-it`**: 交互式运行容器，分配一个伪终端。
- **`--name`**: 给容器指定一个名称。
- **`-p`**: 端口映射，格式为 `host_port:container_port`。
- **`-v`**: 挂载卷，格式为 `host_dir:container_dir`。
- **`--rm`**: 容器停止后自动删除容器。
- **`--env` 或 `-e`**: 设置环境变量。
- **`--network`**: 指定容器的网络模式。
- **`--restart`**: 容器的重启策略（如 `no`、`on-failure`、`always`、`unless-stopped`）。
- **`-u`**: 指定用户。

**使用示例:**

**1. 基本使用**

```bash
docker run ubuntu
```

拉取 ubuntu 镜像并在前台启动一个容器。

**2. 后台运行容器**

```bash
docker run -d ubuntu
```

在后台运行 ubuntu 容器并返回容器 ID。

**3. 交互式运行并分配终端**

```bash
docker run -it ubuntu /bin/bash
```

以交互模式运行 ubuntu 容器，并启动一个 Bash shell。

**4. 指定容器名称**

```bash
docker run --name my_container ubuntu
```

运行一个 ubuntu 容器，并将其命名为 my_container。

**5. 端口映射**

```bash
docker run -p 8080:80 nginx
```

将本地主机的 8080 端口映射到容器内的 80 端口，运行 nginx 容器。

**6. 挂载卷**

```bash
docker run -v /host/data:/container/data ubuntu
```

将主机的 /host/data 目录挂载到容器内的 /container/data 目录。

**7. 设置环境变量**

```bash
docker run -e MY_ENV_VAR=my_value ubuntu
```

设置环境变量 MY_ENV_VAR 的值为 my_value，运行 ubuntu 容器。

**8. 使用网络模式**

```bash
docker run --network host nginx
```

使用主机的网络模式运行 nginx 容器。

**9. 指定重启策略**

```bash
docker run --restart always nginx
```

设置容器的重启策略为 always，即使容器停止也会自动重启。

**10. 指定用户**

```bash
docker run -u user123 ubuntu
```

**11. 多参数结合**

```bash
docker run -dt --name mysql1 -e MYSQL_ROOT_PASSWORD=Uplooking_123  -v /var/lib/mysql1:/var/lib/mysql  mysql:5.7
```



#### Docker exec

`docker exec` 命令用于在运行中的容器内执行一个新的命令。

**语法**

```bash
docker exec [OPTIONS] CONTAINER COMMAND [ARG...]
```

**常用参数**

- **`-d, --detach`**: 在后台运行命令。
- **`--detach-keys`**: 覆盖分离容器的键序列。
- **`-e, --env`**: 设置环境变量。
- **`--env-file`**: 从文件中读取环境变量。
- **`-i, --interactive`**: 保持标准输入打开。
- **`--privileged`**: 给这个命令额外的权限。
- **`--user, -u`**: 以指定用户的身份运行命令。
- **`--workdir, -w`**: 指定命令的工作目录。
- **`-t, --tty`**: 分配一个伪终端。

**使用示例:**

**在容器内运行命令：**

```bash
docker exec my_container ls /app
```

在运行中的 my_container 容器内执行 ls /app 命令，列出 /app 目录的内容。

**以交互模式运行命令：**

```bash
docker exec -it my_container /bin/bash
#简单写
docker exec -it 容器名 bash
```

在运行中的 my_container 容器内启动一个交互式的 Bash shell。-i 保持标准输入打开，-t 分配一个伪终端。

**在后台运行命令：**

```bash
docker exec -d my_container touch /app/newfile.txt
```

在运行中的 my_container 容器内后台执行 touch /app/newfile.txt 命令，创建一个新文件。

**设置环境变量：**

```bash
docker exec -e MY_ENV_VAR=my_value my_container env
```

在运行中的 my_container 容器内执行 env 命令，并设置环境变量 MY_ENV_VAR 的值为 my_value。

**以指定用户身份运行命令：**

```bash
docker exec -u user123 my_container whoami
```

在运行中的 my_container 容器内以 user123 用户身份执行 whoami 命令。

**指定工作目录：**

```bash
docker exec -w /app my_container pwd
```

在运行中的 my_container 容器内以 /app 目录为工作目录执行 pwd 命令。



#### Docker kill

```bash
docker kill [OPTIONS] CONTAINER [CONTAINER...]
```

OPTIONS说明：

- **`-s, --signal`**: 发送给容器的信号（默认为 SIGKILL）。

**常用信号**

- **SIGKILL**: 强制终止进程（默认信号）。
- **SIGTERM**: 请求进程终止。
- **SIGINT**: 发送中断信号，通常表示用户请求终止。
- **SIGHUP**: 挂起信号，通常表示终端断开。

**使用示例:**

**立即终止一个容器:**

```bash
docker kill my_container
```

立即终止名称为 my_container 的容器。

**发送自定义信号:**

```bash
docker kill -s SIGTERM my_container
```

向名称为 my_container 的容器发送 SIGTERM 信号，而不是默认的 SIGKILL 信号。

**同时终止多个容器:**

```bash
docker kill container1 container2 container3
```

立即终止 container1、container2 和 container3 容器。



#### Docker create

`docker create` 命令用于创建一个新的容器，但不会启动它。

`docker create` 命令会根据指定的镜像和参数创建一个容器实例，但容器只会在创建时进行初始化，并不会执行任何进程。

**语法**

```bash
docker create [OPTIONS] IMAGE [COMMAND] [ARG...]
```

**常用参数**

- **`--name`**: 给容器指定一个名称。
- **`-p, --publish`**: 端口映射，格式为 `host_port:container_port`。
- **`-v, --volume`**: 挂载卷，格式为 `host_dir:container_dir`。
- **`-e, --env`**: 设置环境变量。
- **`--network`**: 指定容器的网络模式。
- **`--restart`**: 容器的重启策略（如 `no`、`on-failure`、`always`、`unless-stopped`）。
- **`-u, --user`**: 指定用户。
- **`--entrypoint`**: 覆盖容器的默认入口点。
- **`--detach`**: 在后台创建容器。

**使用示例:**

**创建一个容器：**

```bash
docker create ubuntu
```

根据 ubuntu 镜像创建一个容器，但不会启动它。

**创建并指定容器名称：**

```bash
docker create --name my_container ubuntu
```

创建一个名为 my_container 的容器，但不会启动它。

**创建并设置环境变量：**

```bash
docker create -e MY_ENV_VAR=my_value ubuntu
```

创建一个容器，并设置环境变量 MY_ENV_VAR 的值为 my_value。

**创建并挂载卷：**

```bash
docker create -v /host/data:/container/data ubuntu
```

创建一个容器，并将主机的 /host/data 目录挂载到容器的 /container/data 目录。

**创建并端口映射：**

```bash
docker create -p 8080:80 nginx
```

创建一个容器，将本地主机的 8080 端口映射到容器的 80 端口，但不会启动它。

**创建并指定重启策略：**

```bash
docker create --restart always nginx
```

创建一个容器，并将重启策略设置为 always。

**创建并指定用户：**

```bash
docker create -u user123 ubuntu
```

创建一个容器，并以 user123 用户运行容器。

##### 查看容器

在创建容器之后，可以使用 docker ps -a 命令查看所有容器，包括已创建但未启动的容器。

```bash
docker ps -a
```

##### 启动已创建的容器

使用 docker start 命令来启动已创建但未启动的容器：

```bash
docker start my_container
```



#### Docker start/stop/restart

**docker start** 命令用于启动一个或多个已经创建的容器。

**docker stop** 命令用于停止一个运行中的容器。

**docker restart** 命令用于重启容器。

**语法**

```bash
docker start [OPTIONS] CONTAINER [CONTAINER...]
```

**参数**

- **`-a`**: 附加到容器的标准输入输出流。
- **`-i`**: 附加并保持标准输入打开。

**使用方式**

```bash
docker start my_container
```

启动名称为 my_container 的容器。



启动并附加到容器:

```bash
docker start -a my_container
```

启动容器并附加到它的标准输入输出流。



同时启动多个容器:

```bash
docker start container1 container2 container3
```



#### Docker rename

**语法**

```bash
docker rename <当前容器名称或ID> <新容器名称>
```

常用参数说明：

- **当前容器名称或ID**：需要修改名称的现有容器的名称或者 ID。
- **新容器名称**：将容器重命名为指定的新名称。这个名称必须唯一，不能与其他正在运行的容器冲突。

**使用案例:**

**1、重命名容器**

假设有一个正在运行的容器，名称为 my_old_container，并且需要将它重命名为 my_new_container：

```bash
docker rename my_old_container my_new_container
```

执行成功后，容器的名称将变为 my_new_container。你可以通过以下命令确认：

```bash
docker ps -a
```

**2、使用容器 ID 重命名**

如果你不知道容器的名称，但知道其 ID，可以使用容器的 ID 来重命名。例如：

```bash
docker rename 123abc456def my_new_container
```

同样，123abc456def 是容器的 ID，重命名后可以通过 docker ps -a 查看。

**3、检查是否重名**

如果你尝试重命名的名称已经被其他容器使用，Docker 会返回错误：

```bash
docker rename my_old_container existing_container_name
```

### Docker容器操作

#### Docker ps

**使用语法:**

```bash
docker ps [OPTIONS]
```

OPTIONS说明：

- **`-a, --all`**: 显示所有容器，包括停止的容器。
- **`-q, --quiet`**: 只显示容器 ID。
- **`-l, --latest`**: 显示最近创建的一个容器，包括所有状态。
- **`-n`**: 显示最近创建的 n 个容器，包括所有状态。
- **`--no-trunc`**: 不截断输出。
- **`-s, --size`**: 显示容器的大小。
- **`--filter, -f`**: 根据条件过滤显示的容器。
- **`--format`**: 格式化输出。

**使用案例:**

**1、列出所有在运行的容器信息**

默认情况下，docker ps 只显示正在运行的容器。

```bash
docker ps
CONTAINER ID   IMAGE          COMMAND                ...  PORTS                    NAMES
09b93464c2f7   nginx:latest   "nginx -g 'daemon off" ...  80/tcp, 443/tcp        myrunoob
96f7f14e99ab   mysql:5.6      "docker-entrypoint.sh" ...  0.0.0.0:3306->3306/tcp  mymysql
```

输出详情介绍：

**CONTAINER ID:** 容器 ID。

**IMAGE:** 使用的镜像。

**COMMAND:** 启动容器时运行的命令。

**CREATED:** 容器的创建时间。

**STATUS:** 容器状态。

状态有7种：

- created（已创建）
- restarting（重启中）
- running（运行中）
- removing（迁移中）
- paused（暂停）
- exited（停止）
- dead（死亡）

**PORTS:** 容器的端口信息和使用的连接类型（tcp\udp）。

**NAMES:** 自动分配的容器名称。

**2、列出所有容器，包括停止的容器**

```bash
docker ps -a
```

显示所有容器，包括停止的容器。

**3、只显示容器 ID**

```bash
docker ps -q
```

只显示容器 ID。

**4、显示最近创建的一个容器**

```bash
docker ps -l
```

显示最近创建的一个容器，包括所有状态。

**5、显示最近创建的 n 个容器**

```bash
docker ps -n 3
```

显示最近创建的 3 个容器，包括所有状态。

**6、显示容器的大小**

```bash
docker ps -s
```

显示容器的大小。

**7、根据条件过滤显示的容器**

```bash
docker ps -f "status=exited"
```

显示状态为 exited 的容器。

```bash
docker ps -f "name=my_container"
```

显示名称包含 my_container 的容器。

**8、格式化输出**

```bash
docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Status}}"
```

以表格形式显示容器的 ID、名称和状态。

#### Docker inspect

**语法**

```bash
docker inspect [OPTIONS] NAME|ID [NAME|ID...]
#命令用于获取 Docker 对象（容器、镜像、卷、网络等）的详细信息。
```

OPTIONS 说明：

- **`-f, --format`**: 使用 Go 模板语法格式化输出。
- **`--type`**: 返回指定类型的对象信息（可选类型：`container`、`image`、`network`、`volume`）。

#### Docker top

`docker top` 命令用于显示指定容器中的正在运行的进程。

**语法**

```bash
docker top [OPTIONS] CONTAINER [ps OPTIONS]
```

**使用示例:**

**查看容器内的进程:**

```bash
docker top my_container
```

这将显示容器 my_container 中所有正在运行的进程。

**使用自定义 ps 选项:**

```bash
docker top my_container -o pid,comm
```

这将显示容器 my_container 中所有正在运行的进程，并只显示 pid 和 comm 列。

#### Docker attach

`docker attach` 命令用于附加到正在运行的 Docker 容器的标准输入、输出和错误输出（stdin、stdout、stderr）。

**语法**

```bash
docker attach [OPTIONS] CONTAINER
```

**常用选项**

- **`--detach-keys`**: 设置一个在容器中分离的键序列（例如，`ctrl-c`）。
- **`--no-stdin`**: 不附加标准输入。
- **`--sig-proxy`**: 当键盘中断时，将信号代理到容器（默认为 true）。

**使用示例**

附加到正在运行的容器：

```bash
docker attach my_container
```

附加到名为 my_container 的容器，用户可以直接与容器的标准输入、输出和错误输出交互。

附加到容器并禁用标准输入：

```bash
docker attach --no-stdin my_container
```

附加到 my_container 容器，但不附加标准输入。

设置分离键序列：

```bash
docker attach --detach-keys="ctrl-c" my_container
```

附加到 my_container 容器，并设置 ctrl-c 为分离键序列。

#### Docker event

`docker events` 命令用于实时获取 Docker 守护进程生成的事件。

**语法**

```bash
docker events [OPTIONS]
```

OPTIONS说明：

- **`-f, --filter`**: 根据提供的条件过滤输出。
- **`--format`**: 使用 Go 模板格式化输出。
- **`--since`**: 显示从指定时间开始的事件。
- **`--until`**: 显示直到指定时间的事件。

#### Docker logs

`docker logs` 命令用于获取和查看容器的日志输出。

**语法**

```bash
docker logs [OPTIONS] CONTAINER
```

- **`-f, --follow`**: 跟随日志输出（类似于 `tail -f`）。
- **`--since`**: 从指定时间开始显示日志。
- **`-t, --timestamps`**: 显示日志时间戳。
- **`--tail`**: 仅显示日志的最后部分，例如 `--tail 10` 显示最后 10 行。
- **`--details`**: 显示提供给日志的额外详细信息。
- **`--until`**: 显示直到指定时间的日志。

#### Docker wait

`docker wait` 命令用于阻塞，直到指定的容器停止运行，然后返回容器的退出代码。

```bash
docker wait [OPTIONS] CONTAINER [CONTAINER...]
```

#### Docker export

```bash
docker export [OPTIONS] CONTAINER
```

OPTIONS说明：

- **`-o, --output`**: 将输出保存到指定文件，而不是输出到标准输出。



#### Docker port

`docker port` 命令用于显示容器的端口映射信息，即容器内部的端口如何映射到宿主机的端口。

**语法**

```bash
docker port CONTAINER [PRIVATE_PORT[/PROTO]]
```

- **`CONTAINER`**: 要查询端口映射的容器的名称或 ID。
- **`PRIVATE_PORT`** (可选): 容器内部的端口号。
- **`PROTO`** (可选): 协议类型（`tcp` 或 `udp`），默认是 `tcp`。

#### Docker stats

`docker stats` 命令用于实时显示 Docker 容器的资源使用情况，包括 CPU、内存、网络 I/O 和块 I/O。

**语法**

```bash
docker stats [OPTIONS] [CONTAINER...]
```

OPTIONS 说明：

- **--all , -a :**显示所有的容器，包括未运行的。
- **--format :**指定返回值的模板文件。
- **--no-stream :**展示当前状态就直接退出了，不再实时更新。
- **--no-trunc :**不截断输出。

#### Docker update

`docker update` 命令用于更新 Docker 容器的资源限制，包括内存、CPU 等。

**语法**

```bash
docker update [OPTIONS] CONTAINER [CONTAINER...]
```

- `CONTAINER`：要更新资源限制的容器名称或容器 ID。你可以指定一个或多个容器。
- `OPTIONS`：用于指定需要更新的资源限制。

**`--memory, -m`**：设置容器的内存限制。

**`--memory-swap`**：设置容器的内存和交换空间（swap）的总限制。如果设置为 `-1`，表示不限制交换空间。

**`--cpu-shares`**：设置容器的 CPU 优先级，相对值。默认为 `1024`，较大的值表示较高的优先级。

**`--cpus`**：设置容器使用的 CPU 核心数。这个选项可以限制容器最多使用的 CPU 核心数。

**`--cpu-period`**：设置 CPU 周期时间。用于配合 `--cpu-quota` 限制容器的 CPU 使用时间。单位是微秒（默认值：`100000` 微秒 = 100ms）。

**`--cpu-quota`**：设置容器在每个周期内可以使用的最大 CPU 时间。单位是微秒。需要与 `--cpu-period` 配合使用。

**`--blkio-weight`**：设置块 I/O 权重（范围：`10` 到 `1000`），表示容器对磁盘 I/O 操作的优先级。默认值为 `500`。

**`--pids-limit`**：设置容器可以使用的最大进程数。

**`--restart`**：设置容器的重启策略（`no`、`on-failure`、`always`、`unless-stopped`）。



#### Docker commit

`docker commit` 命令用于将容器的当前状态保存为一个新的 Docker 镜像。

**语法**

```bash
docker commit [OPTIONS] CONTAINER [REPOSITORY[:TAG]]
```

- **-a :**提交的镜像作者。
- **-c :**使用 Dockerfile 指令来创建镜像。
- **-m :**提交时的说明文字。
- **-p :**提交镜像前暂停容器（默认为 true）。

#### Docker cp

`docker cp` 命令用于在 Docker 容器和宿主机之间复制文件或目录。

**语法**

```bash
docker cp [OPTIONS] SRC_PATH CONTAINER:DEST_PATH
docker cp [OPTIONS] CONTAINER:SRC_PATH DEST_PATH
```

**从容器复制文件到宿主机**

```
docker cp my_container:/path/in/container /path/on/host
```

将容器 my_container 内的 /path/in/container 文件或目录复制到宿主机的 /path/on/host。

**从宿主机复制文件到容器**

```
docker cp /path/on/host my_container:/path/in/container
```

#### Docker diff

`docker diff` 命令用于显示 Docker 容器文件系统的变更。它显示自容器创建以来，文件系统中发生的所有修改，包括添加、删除和修改的文件或目录。

**语法**

```bash
docker diff CONTAINER
```

- **`CONTAINER`**: 容器的名称或 ID。

`docker diff` 命令的输出包含以下三种类型的变更：

- **`A`**: 表示新增的文件或目录。

- **`D`**: 表示删除的文件或目录。

- **`C`**: 表示修改过的文件或目录。

  **查看容器的文件系统变更**

  ```bash
  docker diff my_container
  ```

  显示名为 my_container 的容器的文件系统变更。



### Docker查看信息

```bash
docker info  #查看docker的详细信息可以看版本之类的信息
docker ins
docker version   #查看与上面相似的信息
```

### Docker搜索镜像

```bash
docker search nginx 				#搜索镜像，默认在官方的仓库搜索
docker  search nginx  --limit=100    #指定返回结果条数的限制
```

### Docker拉取镜像

```bash
docker  pull nginx:latest   #从镜像仓库拉取最新的nginx的镜像
docker  pull nginx #没有指定版本就会拉取最新的镜像latest
```



```bash
docker image ls   #等同于 docker images   查看本机的所有的本地镜像
docker image rm  name/id 等同于 docker rmi  name/id   等同于 docker remove name/id     删除镜像
docker image prune  --删除悬挂('(没有名称的，显示<none>) 的且未被使用的镜像)
docker image prune --all   删除所有的没有使用的镜像，不仅仅是悬挂的，只要是没有使用的镜像全部删除
docker image history  name/id    ---查看某个进行的历史信息，可以看到每一层做了什么 
docker  image  inspect  name/id  ---详细查看镜像信息

docker的镜像的保存
docker image save  nginx:1.18 -o /tmp/nginx:1.18.tar

docker 从本地镜像tar文件加载进来成为镜像load
docker image load -i /tmp/nginx:1.18.tar

docker 的tag标签像是重新命名镜像名
docker imager tag nginx:1.18   nginx:18
会生成一个nginx：18的镜像，但是之前的版本也会存在

指定格式查看
docker image  ls --format  "table {{.ID}}\t{{.Repository}}\t{{.Tag}}\t{{.Size}}"     ---这些变量要使用{{}}来包含着，变量是什么可以看json的格式里面可以看到
docker image  ls --format  "json"   --查看json格式的image
```



### 推本地的镜像到hub.docker.com仓库

1.使用tag命令做镜像的标签，将镜像的名称更改为符合自己仓库的名称

```bash
docker imager tag nginx:1.18   wyz/nginx:18
```



2.登录
命令用法 

```bash
docker login   -uuser_name  -ppassword   <登陆的仓库地址,默认登陆docker官方仓库>
docker login  https://index.docker.io/v1/    --指定登录到哪里不写登录到官方的仓库
Login with your Docker ID to push and pull images from Docker Hub. If you don't have a Docker ID, head over to https://hub.docker.com to create one.
Username: wyz 
Password: 
```



注意：
 登陆成功后，在当前用户家目录中生成授权json文件     ----这个文件表示着登录的状态，可以手动编写这个文件表示连接,退出时会自动删除这个文件

```bash
vim /root/.docker/config.json
```



```bash
{
	"auths": {
			"https://index.docker.io/v1/": {
			"auth": "a2luZzAwOGF5OmtpbmcxNTY0NDczOTY="
			}
	}
}
```





3.push 将镜像 推到 镜像仓库,默认为 hub.docker.com仓库,首先需要 docker login 登陆

docker image push wyz/nginx:1.18

4.退出登录
docker logout

镜像仓库分为两种仓库
公有：任何人都可以pull，登录的人可以push
私有：pull与push都要登录





## docker容器container

### 容器的简介

镜像时构建时，容器是运行时，容器是镜像的一个实例

当容器启动时，一个新的可写层被加载到镜像的顶部。这一层通常被称作“容器层”，“容器层”之下的都叫“镜像层”。
当要修改一些文件就会从镜像层复制文件到容器层进行修改，写时复制

### 容器的常用的命令：

```bash
docker container ps   等同于 docker ps  查看运行的容器
docker ps   --查看进行时的容器
docker ps -a --查看所有的容器，包括没有运行的
docker ps -q   ---查看运行的容器的id(只会显示id)
docker ps -qa   ---查看所有的容器的id
docker container rm  容器名    ---删除容器
docker container rm -f  容器名    ---强制删除容器
docker  rm -f $(docker ps -a | grep -i "exited" | awk '{print $1}')  删除退的的容器
docker    rm   780d9783aebe     根据ID删除容器，ID可缩写，其实其他的操作可以不写名称只写id也是可以的
docker state 容器名称  --查看容器的运行资源的使用情况 类似于top
docker logs  容器名称   ---查看容器的日志信息(容器内的输出信息)   注意:如果做了映射是不会看到内容的
docker logs  -f  mycentos         在ocker主机前台输出容器内的输出信息  -f 持续查看(tail  -f)
docker  stop mycentos       停止容器
docker  start mycentos       启动容器
docker  restart mycentos    重启容器
docker container   kill  容器名  --杀死 正则运行的容器<非正常退出>
docker top 容器名  --查看容器的进程数
docker inspect  容器名  ---详细查看某个容器信息
docker container rename  oldname  newname   ----更改容器的名称
docker container  cp    ---- 容器与 docker主机之间 文件数据拷贝
```



```
举例：docker  container  cp   web1:/etc/nginx/nginx.conf:/opt    ----拷贝web1的nginx.conf文件到本机的/opt下面
           docker  container  cp   /opt/nginx.conf :web1:/etc/nginx/nginx.conf     ----拷贝/opt的nginx.conf文件到本机的web1容器的/etc/nginx/nginx.conf覆盖掉原来的文件
```

docker  container exec -it  容器名 命令  在容器里面执行某个命令
docker  container exec -it mysql1 bash  --登录到容器里面
docker container commit [OPTIONS] 容器名称  镜像:版本

```bash
-a, --author：设置镜像作者信息（如 -a "John Doe <john@example.com>"）。
-c, --change：应用 Dockerfile 指令到新镜像（如 -c "ENV DEBUG=true"）。
-m, --message：提交镜像时附加的描述信息（如 -m "Fixed bug in web app"）。
-p, --pause：提交时暂停容器（默认 true，确保文件系统一致性）。
docker container commit  mysql1 mydata:5.7
```

docker  container   update   -h     ---更新容器的设置,更新容器资源限制
docker  container   pause      ---暂停容器内部的进程
docker  container   unpause   ---取消  暂停容器内部的进程
docker   container   port        ----查看容器内部映射出的端口
docker  container create  容器名  镜像   -----创建容器但不运行
















## docker的网络

### 前序

network文档: https://docs.docker.com/engine/network/

docker  network  ls   ---列出docker的网络
NETWORK ID     NAME      DRIVER(网络类型)      SCOPE
39bba04ab796   bridge       bridge                           local
296dc6800e1b   host          host                               local
f146f88f5308      none          null                               local



### docker默认的三种网络

```bash
bridge   #bridge桥接网络将docker容器组成一个NAT类型的内部局域网,并且拥有自己的网段和 网关，且默认可以通过 docker0网关与外界进行网络通信.
host     #容器于主机的网络完全重叠，容器使用的网络与主机的网络ip一致，网络相关的都是主机的
null/none  #容器隔离为内部的局域网，但是无法与外界通信类似于仅主机模式
```

```
docker0: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500    充当容器的网关
        inet 172.17.0.1  netmask 255.255.0.0  broadcast 172.17.255.255 
        inet6 fe80::42:54ff:fef1:88ac  prefixlen 64  scopeid 0x20<link>
        ether 02:42:54:f1:88:ac  txqueuelen 0  (Ethernet)
        RX packets 419  bytes 1184182 (1.1 MiB)
        RX errors 0  dropped 0  overruns 0  frame 0
        TX packets 467  bytes 74432 (72.6 KiB)
        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0

ens33: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500
        inet 192.168.234.212  netmask 255.255.255.0  broadcast 192.168.234.255
        inet6 fe80::20c:29ff:fe76:50bd  prefixlen 64  scopeid 0x20<link>
        ether 00:0c:29:76:50:bd  txqueuelen 1000  (Ethernet)
        RX packets 315592  bytes 407715578 (388.8 MiB)
        RX errors 0  dropped 0  overruns 0  frame 0
        TX packets 71731  bytes 6940612 (6.6 MiB)
        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
 
vethdb195bc: flags=4163<UP,BROADCAST,RUNNING,MULTICAST>  mtu 1500      容器内的网络桥接到当前进行连接(这个网卡是容器与宿主机通信的桥梁，一端连接容器的eth0，另一端挂载到Docker的网桥)
        inet6 fe80::d866:31ff:feaa:21ab  prefixlen 64  scopeid 0x20<link>
        ether da:66:31:aa:21:ab  txqueuelen 0  (Ethernet)
        RX packets 316  bytes 1172504 (1.1 MiB)
        RX errors 0  dropped 0  overruns 0  frame 0
        TX packets 334  bytes 64994 (63.4 KiB)
        TX errors 0  dropped 0 overruns 0  carrier 0  collisions 0
```



### 扩展网络类型

除了默认网络之外，docker还支持
**Overlay网络**
描述：跨主机通信的网络模式，基于vxlan协议构建虚拟网络，常用于Docker Swarm 集群34
特点：支持多主机间的容器通信
自动管理网络路由和服务发现。
适用场景‌：分布式应用、微服务集群。

Container 模式‌
• ‌描述‌：容器共享其他容器的网络命名空间，与指定容器共用 IP 和端口25。
• ‌特点‌：• 无需端口映射即可访问共享网络的容器；
• 容器间网络完全透明56。

• ‌适用场景‌：多个容器需紧密协作（如 Sidecar 模式的监控、日志收集）56。

 ‌Macvlan 网络‌
• ‌描述‌：为容器分配独立 MAC 地址，使其直接接入物理网络，类似独立物理设备36。
• ‌特点‌：• 容器通过 MAC 地址直连物理网络；
• 支持 VLAN 划分68。

• ‌适用场景‌：需要容器直接暴露在物理网络（如 IoT 设备模拟）



### 创建网络与查看网络，删除网络

#### 1.创建网络

docker network create --driver  bridge  mynet   --创建一个名称为mynet的网络
docker network create --driver   网络类型  网络名称

#### 2.查看网络

docker network inspect mynet  ---查看网络详细的信息

docker network ls   列出所有的网络

NETWORK ID     NAME      DRIVER(网络类型)      SCOPE
39bba04ab796   bridge       bridge                           local
296dc6800e1b   host          host                               local
f146f88f5308      none          null                               local
adsada6              mynet       bridge                           local

#### 3.删除网络

docker network rm mynet  ---删除网络


项目时指定在同一个网络时，他们默认就做了类似于A记录解析
当要连接到同一网段的其他主机的某个服务**直接使用容器名就可以连接了**

如果不是同一个网络就要指定--link 容器名 ---指定连接到那个容器



## docker部署lnmp项目

linux+nginx代理+tomcat+mysql  部署


1.先创建一个mysql的服务创建好数据库与导入相应的表，创建项目的用户

```
docker container run -dt --name mysql1 -p3306:3306 -e MYSQL_ROOT_PASSWORD=qweQWE123 -e MYSQL_DATABASE=ecshop -e MYSQL_USER=ecs -e MYSQL_PASSWORD=qweQWE123  -v /var/lib/mysql1/:/var/lib/mysql mysql:5.7
```

php的镜像

```
docker pull registry.cn-shenzhen.aliyuncs.com/king008ay/public:php-fpm5.6
```

2.创建php-fpm
docker image tag registry.cn-shenzhen.aliyuncs.com/king008ay/public:php-fpm5.6 fpm:5.6   设置镜像的名称短一些
docker image rm registry.cn-shenzhen.aliyuncs.com/king008ay/public:php-fpm5.6  删除长名称的镜像

[root@server01 ~]# docker container  cp  test:/etc/php5/fpm/php-fpm.conf   ./   主配置
[root@server01 ~]# docker container  cp  test:/etc/php5/fpm/pool.d/www.conf  ./    站点配置
docker container run -dt --name=fpm --rm -v /tmp/ecshop.max/ecshop/:/www/html/php fpm:5.6  创建fpm的容器启动   /www/html/php的是当客户访问nginx的动态资源时直接就访问fpm的/www/html/php文件
docker container run -dt --name=fpm2 --rm -v /tmp/ecshop.max/ecshop/:/www/html/php fpm:5.6  创建fpm的容器启动   建立负载均衡



docker container run -dt --name=fpm2 --rm -v /tmp/ecshop.max/ecshop/:/www/html/php  --link=mysql1  fpm:5.6 这一条是当数据库没有映射出访问的端口与不在同一网络里面配置

3.创建nginx与msyql与fpm相关连
docker container run -dt --name=web1 --link fpm --link fpm2 -p 80:80 -v /tmp/ecshop.max/ecshop/:/usr/share/nginx/html --restart=always nginx:1.20







