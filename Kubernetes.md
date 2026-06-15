# Kubernetes

kubernetes的核心组件



## kubernetes介绍

> k8s分成两部分,一部分控制平面control plane , 另一部分是工作节点node
>
> 简单来说他们的关系就是老板和打工人, 控制平面负责控制和管理各个node,而node负责运行各个服务

![img](D:\photo\5ef4812576574deeb56d9ad26cdf7d79.png)



K8s 集群分为两部分：

1. **控制平面（Control Plane）**：集群的 “大脑”，负责决策和管理（如 API 服务器、etcd 等组件）。
2. **数据平面（Data Plane）**：集群的 “工人”，负责运行应用程序，由多个 **Node（节点）** 组成。

### 基础概念

#### Pod

**Pod 是一组或一个容器的集合**

- 现实中，一个应用可能由多个密切协作的容器组成（如 Web 服务器 + 缓存服务），Pod 让这些容器作为整体被管理。
- 示例：一个 Web 服务 Pod 包含 2 个容器：
  - 容器 1：运行 Nginx 服务（处理 HTTP 请求）。
  - 容器 2：运行 Sidecar 代理（如 Istio 服务网格组件，负责流量转发）。

- **短暂性**：Pod 是临时的，故障或升级时会被重新创建。
- **IP 唯一性**：每个 Pod 有独立的 IP 地址，同一 Pod 内容器通过 [localhost](https://localhost/) 通信。

****



#### Node

**Node 是 K8s 集群中的工作节点**, 可以是物理服务器或虚拟机

> 也就是说一个node里面可以有多个pod

内部组成:

- **kubelet**：Node 的 “管家”，负责与控制平面通信，管理 Pod 的生命周期（拉取镜像、启动容器等）。
- **kube-proxy**：实现 Pod 的网络代理和负载均衡，确保服务间通信。

- **工作流程**：
  控制平面（调度器）将 Pod 分配到某个 Node，kubelet 根据指令启动容器，kube-proxy 处理网络流量。

常见的**控制器类型**

| 控制器名称      | 功能描述                                                     |
| --------------- | ------------------------------------------------------------ |
| **Deployment**  | 最常用的控制器，用于管理无状态应用（如 Web 服务），支持滚动更新、回滚和副本扩展。 |
| **StatefulSet** | 用于管理有状态应用（如数据库），确保 Pod 按顺序启动、更新，且保留持久化数据。 |
| **DaemonSet**   | 确保每个 Node 上恰好运行一个 Pod 副本，常用于监控、日志采集等系统服务。 |
| **Job/CronJob** | 用于运行一次性任务（Job）或定时任务（CronJob），如数据备份、报表生成。 |



> Pod 可能被频繁创建 / 销毁，IP 地址会变化，如何让其他服务稳定访问？

#### **Service**

**作用:** Pod 提供稳定的访问入口

**实现方式:**   **Service 是一组 Pod 的抽象层**，通过固定 IP 和端口为 Pod 提供统一访问入口。

- **示例**：
  - 创建一个 Service，将请求转发到标签为 `app=web` 的所有 Pod。
  - 即使后端 Pod 重启或扩容，Service 的 IP 和端口不变，前端服务无需修改配置。
- **类型**：
  - **ClusterIP**（默认）：仅在集群内部可访问。
  - **NodePort**：通过 Node 的端口暴露服务，允许外部流量访问。
  - **LoadBalancer**：结合云服务商的负载均衡器，实现公网访问（如 AWS ELB）。

#### **标签（Label）与选择器（Selector）**

- **标签**：
  - 是附加到资源（如 Pod、Node）上的键值对（如 `env=prod`, `app=web`），用于分类和标识。
  - **作用**：控制器（如 Deployment）通过标签筛选目标 Pod，Service 通过标签找到对应的后端 Pod。
- **选择器**：
  - 是匹配标签的规则（如 `matchLabels: {app=web}`），用于关联资源。



### kubernetes的主要功能

- **自我修复:**一旦 某个容器崩溃,自动启动一个新的容器
- **弹性收缩:**根据需要,自动对集群中正在进行的容器数量进行调整
- **服务发现:**服务恶意通过自动发现的形式找到它所依赖的服务
- **负载均衡:**如果一个服务启动了多个容器,能够自动实现负载均衡
- **版本回退:**新版本有问题,可以立即回退上一个版本
- **存储编排:**可以根据容器自身的需求自动创建存储卷



### kubernetes的网络

**总体分成四种网络:**

1. 所有 Pod 可直接通信，无需 NAT
   - 无论 Pod 运行在哪个 Node，都能通过 IP 直接访问，如同在同一个局域网内。
   - 例如：Pod A（Node1）可直接通过 Pod B 的 IP 访问，无需 Node1 做地址转换（NAT）。
2. Node 与 Pod 可直接通信
   - Node 的 IP 与 Pod 的 IP 处于同一网络平面，Node 可直接访问 Pod，反之亦然。
3. 集群内部使用统一的 IP 地址空间
   - 所有 Pod 和服务的 IP 地址在集群内唯一，避免地址冲突。
4. 服务通过稳定的虚拟 IP 暴露
   - 服务（Service）提供固定的虚拟 IP 和端口，后端 Pod 动态变化时，前端访问地址不变。



#### **1. Pod 网络：共享网络命名空间**

- **每个 Pod 有独立的网络命名空间**（包括 IP、端口、路由表等）。
- 同一 Pod 内的容器共享网络：
  - 容器之间通过 `localhost` 直接通信（如端口 80 访问 Nginx 容器）。
  - 示例：Pod 包含 A（Web 服务，端口 80）和 B（日志收集器，端口 9000），A 可通过 `http://localhost:9000` 访问 B。
- Pod 的 IP 地址：
  - 由所在 Node 的网络插件分配（如 Flannel、Calico），通常属于某个虚拟子网（如 10.244.0.0/16）。



#### **2. Node 网络：承载 Pod 的通信枢纽**

- **Node 的物理 / 虚拟网卡**：连接到集群底层网络（如 VPC、数据中心网络）。
- 网络插件的核心作用：
  - 在 Node 上创建虚拟网络设备（如 VXLAN 隧道、IPIP 隧道），实现跨 Node 的 Pod 通信。
  - 示例：Node1 的 Pod A（IP 10.244.1.2）与 Node2 的 Pod B（IP 10.244.2.3）通信时，网络插件会将数据包封装在 Node1 和 Node2 的物理 IP 之间传输，解密后到达目标 Pod。



#### **3. 服务（Service）网络：虚拟 IP 与负载均衡**

- Service 的虚拟 IP（Cluster IP）：
  - 是一个集群内的虚拟地址，无法被物理网卡接收，由 K8s 网络组件（如 kube-proxy）处理流量转发。
  - 示例：Service IP 为 10.96.0.1，端口 80，关联标签为 `app=web` 的 Pod。

- kube-proxy 的工作模式：
  - **userspace**（传统模式）：通过 iptables 规则将流量从 Service IP 转发到后端 Pod 的 IP。
  - **iptables**（默认模式）：基于内核态的 iptables 规则，性能更高。
  - **ipvs**（高性能模式）：使用 Linux IPVS 实现负载均衡，支持更复杂的调度算法（如轮询、最少连接）。
- 负载均衡策略：
  - **轮询（Round Robin）**：依次将请求转发到每个后端 Pod。
  - **会话亲和性（Session Affinity）**：基于客户端 IP 地址，将同一客户端的请求始终转发到同一 Pod（通过 `service.spec.sessionAffinity: ClientIP` 配置）。



#### **4. 网络插件：实现跨 Node 通信**

K8s 本身不提供网络实现，需依赖第三方插件，常见插件包括：



| 插件名称    | 核心机制                                                     | 特点                                                         |
| ----------- | ------------------------------------------------------------ | ------------------------------------------------------------ |
| **Flannel** | 通过 VXLAN 或 UDP 隧道封装 Pod 流量，实现跨 Node 通信。      | 简单轻量，适合中小型集群，性能中等。                         |
| **Calico**  | 基于 BGP 路由或 IPIP 隧道，结合网络策略（NetworkPolicy）实现细粒度流量控制。 | 支持三层路由和网络策略，适合对安全要求高的场景，性能较好。   |
| **Canal**   | Flannel（网络） + Calico（策略）的组合方案。                 | 兼顾网络连通性和安全策略，部署复杂度中等。                   |
| **Cilium**  | 基于 eBPF 技术，实现高性能网络和服务网格功能。               | 支持 Kubernetes 服务网格、负载均衡、可观测性，适合大规模集群。 |





## kubernetes的集群安装部署

**==在每一台机器上执行==**

### 环境准备

#### **配置 A 记录**

```bash
vim /etc/hosts
```

#### **配置 /etc/yum.repos.d/**

```bash
#基础源
wget -O /etc/yum.repos.d/CentOS-Base.repo https://mirrors.aliyun.com/repo/Centos-7.repo

#epel源
wget -O /etc/yum.repos.d/epel.repo https://mirrors.aliyun.com/repo/epel-7.repo

#Docker-ce源
wget -O /etc/yum.repos.d/docker-ce.repo https://mirrors.aliyun.com/docker-ce/linux/centos/docker-ce.repo

#kubernetes源
cat <<EOF | tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://mirrors.aliyun.com/kubernetes-new/core/stable/v1.28/rpm/
enabled=1
gpgcheck=1
gpgkey=https://mirrors.aliyun.com/kubernetes-new/core/stable/v1.28/rpm/repodata/repomd.xml.key
EOF
```

```bash
yum clean all
yum makecache fast
```



#### **基础环境**

```bash
#设置同步集群节点时间 和 语言环境
localectl set-locale LANG=en_US.utf8
timedatectl set-timezone Asia/Shanghai
yum install -y ntpdate
timedatectl set-local-rtc 0 
```

```bash
echo '01 */6 * * *  ntpdate   npt.aliyun.com'  | crontab  -

systemctl  restart crond.service
```

```bash
iptables -F #清理防火墙配置
systemctl  stop firewalld #关闭防火墙
systemctl disable firewalld #关闭开机自启防火墙

setenforce  0 #关闭selinux
sed -i  '/SELINUX=/c\SELINUX=disabled/'  /etc/selinux/config #永久生效selinux

swapoff -a #关闭交换分区
sed   -i '/swap/s/.*/#&/'  /etc/fstab #永久生效
```

设置内核,并加载网络模块

```bash
yum install -y ipvsadm  ipset
modprobe   br_netfilter
modprobe  overlay
modprobe  ip_vs_sh
modprobe  ip_vs_wrr
modprobe  ip_vs_rr
modprobe  ip_vs
```

永久生效

```bash
cat <<EOF | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
ip_vs_sh
ip_vs_wrr
ip_vs_rr
ip_vs
EOF
```

#### **内核优化**

```bash
cat <<EOF |  tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
net.ipv4.tcp_tw_recycle=0
vm.swappiness=0
vm.overcommit_memory=1
vm.panic_on_oom=0
fs.inotify.max_user_instances=8192
fs.inotify.max_user_watches=1048576
fs.file-max=52706963
fs.nr_open=52706963
net.ipv6.conf.all.disable_ipv6=1
net.netfilter.nf_conntrack_max=2310720
EOF
```

生效加载

```bash
sysctl -p /etc/sysctl.d/k8s.conf
```

### 安装

#### **安装Docker-ce**

Docker依赖

```bash
yum install -y yum-utils device-mapper-persistent-data lvm2
```

```bash
yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

启动并设置开机自启

```bash
systemctl start docker
```

```bash
systemctl enable docker
```

#### **安装cri-docker**

下载地址

```http
https://github.com/Mirantis/cri-dockerd
```

**安装依赖**

```bash
yum install -y go git
```

```bash
tar xf  cri-dockerd.tar.gz
```

```bash
cd  cri-dockerd
```

```bash
make cri-dockerd  #构建对象
```

**拷贝应用程序**

```bash
install -o root -g docker -m 0755 cri-dockerd /usr/bin/cri-dockerd
```

**编写systemd service控制文件**

```bash
--pod-infra-container-image=registry.k8s.io/pause:3.9 #注意此选项要能够使用
```

```http
#阿里的公共镜像
registry.aliyuncs.com/google_containers
```

#仓库地址

```http
https://hub.docker.com/r/google/pause/tags
```



```bash
cat > /usr/lib/systemd/system/cri-docker.service << EOF               
[Unit]
Description=CRI Interface for Docker Application Container Engine
Documentation=https://docs.mirantis.com
After=network-online.target firewalld.service docker.service
Wants=network-online.target
Requires=cri-docker.socket
[Service]
Type=notify
ExecStart=/usr/bin/cri-dockerd --container-runtime-endpoint fd:// --network-plugin=cni --cni-bin-dir=/opt/cni/bin --cni-cache-dir=/var/lib/cni/cache --cni-conf-dir=/etc/cni/net.d --pod-infra-container-image=registry.aliyuncs.com/google_containers/pause:3.9
ExecReload=/bin/kill -s HUP 
TimeoutSec=0
RestartSec=2
Restart=always
StartLimitBurst=3
StartLimitInterval=60s
LimitNOFILE=infinity
LimitNPROC=infinity
LimitCORE=infinity
TasksMax=infinity
Delegate=yes
KillMode=process
[Install]
WantedBy=multi-user.target
EOF
```

```bash
cat > /usr/lib/systemd/system/cri-docker.socket  << EOF 
[Unit]
Description=CRI Docker Socket for the API
PartOf=cri-docker.service

[Socket]
ListenStream=%t/cri-dockerd.sock
SocketMode=0660
SocketUser=root
SocketGroup=docker

[Install]
WantedBy=sockets.target
EOF
```

```bash
systemctl  daemon-reload
systemctl  start cri-docker.service
systemctl  enable cri-docker.service
```

#### 安装kubeadm

如果已经存在则先到

```bash
kubeadm version --short #确定需要安装的对应版本
```

```bash
yum install -y --nogpgcheck  kubelet-1.27.16  kubectl-1.27.16  kubeadm-1.27.16
```

****

==**以下操作均在主节点上操作**==

**查看初始集群所需要的镜像**

```bash
kubeadm config images list
```

**初始化kubernetes的主节点**

```bash
kubeadm init \
  --apiserver-advertise-address=192.168.50.11 \
  --kubernetes-version=v1.27.16 \
  --image-repository registry.aliyuncs.com/google_containers \
  --cri-socket unix:///var/run/cri-dockerd.sock \
  --service-cidr=10.1.0.0/16 \
  --pod-network-cidr=10.2.0.0/16 \
  --token-ttl=0

```

参数说明:

```ini
--apiserver-advertise-address=192.168.50.11
指定 API Server 向集群其他组件公开的 IP 地址
通常是 Master 节点的 IP，Worker 节点将通过此 IP 连接到 API Server
--kubernetes-version=v1.27.16
指定要安装的 Kubernetes 版本
必须与节点上已安装的 kubeadm、kubelet 版本兼容
--image-repository registry.aliyuncs.com/google_containers
指定拉取 Kubernetes 组件镜像的仓库

国内环境常用阿里云镜像仓库替代官方的 registry.k8s.io
--cri-socket unix:///var/run/cri-dockerd.sock
指定容器运行时接口 (CRI) 的套接字路径
使用 cri-dockerd 作为 Docker 的 CRI 实现时的默认路径
--service-cidr=10.1.0.0/16
指定 Kubernetes Service 的 IP 地址范围
集群内部的 Services 将从这个网段分配 IP
不能与已有网络或 Pod 网络 CIDR 重叠
--pod-network-cidr=10.2.0.0/16
指定 Pod 网络的 IP 地址范围
集群内所有 Pod 将从这个网段分配 IP
必须与所使用的网络插件兼容
--token-ttl=0
指定加入令牌 (token) 的有效期
0 表示永久有效，适合测试环境
生产环境建议使用默认值 (24 小时) 或设置合理有效期
```

初始化结束后会出现

```bash
kubeadm join 192.168.50.11:6443 --token hx1rnp.q0t9jz97zsktcv7g \
	--discovery-token-ca-cert-hash sha256:f3790df287527082034d0a93dc4642815c5dd2c9ab03282f5f2c507d44695385 
```

创建集群配置文件夹

```bash
mkdir -p $HOME/.kube
cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
chown $(id -u):$(id -g) $HOME/.kube/config
export KUBECONFIG=/etc/kubernetes/admin.conf
```

**PS:如果初始集群错误，可以清除尝试重新初始化**

```bash
rm -rf    /etc/kubernetes/*

rm -rf   ~/.kube/*

rm -rf    /var/lib/etcd/*

kubeadm reset  --cri-socket   unix:///var/run/cri-dockerd.sock
```



==**从节点加入集群**==

```bash
kubeadm join 192.168.50.11:6443 --token hx1rnp.q0t9jz97zsktcv7g \
	--discovery-token-ca-cert-hash sha256:f3790df287527082034d0a93dc4642815c5dd2c9ab03282f5f2c507d44695385  --cri-socket       unix:///var/run/cri-dockerd.sock
```

自动补全

```bash
yum install -y  bash-com*
kubectl completion bash | sudo tee /etc/bash_completion.d/kubectl > /dev/null
chmod a+r /etc/bash_completion.d/kubectl
echo 'alias k=kubectl' >>~/.bashrc
echo 'complete -o default -F __start_kubectl k' >>~/.bashrc
```



## kubernetes的集群升级

官方文档

```http
https://kubernetes.io/zh-cn/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/
```

### 升级的基本流程

1. 升级主控制平面节点
2. 升级其他控制平面节点
3. 升级工作节点



### 注意事项

- 务必仔细阅读发行版本说明
- 集群应使用静态的控制平面和etcd Pod或者外部etcd
- 务必备份所有重要组件，丽日存储在数据库中应用层面的状态。`kubeadm upgrade`不会影响你的工作负载，只会涉及kubernetes内部组件，但是最好还是备份
- 必须禁用交换分区

**如果要对任意的kubelet进行小版本的升级，需要先腾空节点**

- Kubernetes 项目推荐你使用版本匹配的 kubelet 和 kubeadm。 但你也可以使用比 kubeadm 版本更低的 kubelet 版本，前提是该版本仍处于支持的版本范围内。 欲了解更多信息，请访问 [kubeadm 与 kubelet 的版本差异](https://kubernetes.io/zh-cn/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/#kubeadm-s-skew-against-the-kubelet)。
- 升级后，因为容器规约的哈希值已更改，所有容器都会被重新启动。

- 要验证 kubelet 服务在升级后是否成功重启，可以执行 `systemctl status kubelet` 或 `journalctl -xeu kubelet` 查看服务日志。
- `kubeadm upgrade` 支持 `--config` 和 [`UpgradeConfiguration` API 类型](https://kubernetes.io/zh-cn/docs/reference/config-api/kubeadm-config.v1beta4) 可用于配置升级过程。
- `kubeadm upgrade` 不支持重新配置现有集群。 请按照[重新配置 kubeadm 集群](https://kubernetes.io/zh-cn/docs/tasks/administer-cluster/kubeadm/kubeadm-reconfigure)中的步骤来进行。

#### 腾空节点（安全地清空一个节点）







## 节点的扩容与缩容

### **1. 查看当前节点**

```bash
kubectl get nodes
```

```bash
kubectl describe nodes nodename
```

### **2. 驱逐节点pod**

```bash
kubectl drain node1 --delete-local-data --foce --ignore-daemonsets
```

### **3. 删除这个node节点**

```bash
kubectl delete nodes nodename
```

**在清理的节点上清除**

```bash
kubeadm reset --cri-socket unix:/var/run/cri-dockerd.sock
systemctl stop kubelet
systemctl stop docker
systemctl stop cri-docker
```

```bash
rm -rf  /var/lib/cni/
rm -rf  /var/lib/kubelet/*
rm -rf  /etc/cni/
ifconfig cni0  down
ifconfig flannel.1  down
ifconfig docker0   down
ip link delete cni0
ip link delete flannel.1
```

### 开始加入节点

```bash
kubectl version --short
```

```bash
kubeadm join  <集群主的ip>:<集群的主的端口> --token <token>  --discovery-token-ca-cert-hash sha256:<hash>
```

```bash
#查看token
kubeadm token list
```

运行后可以看到

```bash
TOKEN                     TTL         EXPIRES   USAGES                   DESCRIPTION                                                EXTRA GROUPS
hx1rnp.q0t9jz97zsktcv7g   <forever>   <never>   authentication,signing   The default bootstrap token generated by 'kubeadm init'.   system:bootstrappers:kubeadm:default-node-token
```

- hx1rnp.q0t9jz97zsktcv7g 这个就是token名

```bash
openssl x509 -pubkey -in /etc/kubernetes/pki/ca.crt | openssl rsa -pubin -outform der 2>/dev/null | openssl dgst -sha256 -hex | sed 's/^.* //'
```

运行后可以看到sha256:<hash>应该填写的hash值

```bash
f3790df287527082034d0a93dc4642815c5dd2c9ab03282f5f2c507d44695385
```

### 加入集群的命令

```bash
kubeadm join  192.168.50.11:6443 --token  hx1rnp.q0t9jz97zsktcv7g --discovery-token-ca-cert-hash sha256:f3790df287527082034d0a93dc4642815c5dd2c9ab03282f5f2c507d44695385 --cri-socket unix:///var/run/cri-dockerd.sock 
```









## kubernetes基础命令

### 集群管理命令

#### 查看集群状态

```bash
kubectl cluster-info
# 输出示例：
#Kubernetes control plane is running at https://192.168.50.11:6443
#CoreDNS is running at https://192.168.50.11:6443/api/v1/namespaces/kube-system/services/kube-dns:dns/proxy

#To further debug and diagnose cluster problems, use 'kubectl cluster-info dump'.
```

#### 查看集群节点列表及状态

```bash
kubectl get nodes -o wide
# 输出示例：
NAME       STATUS   ROLES           AGE     VERSION   INTERNAL-IP   OS-IMAGE             KERNEL-VERSION
node1      Ready    control-plane   2d      v1.28.0   192.168.0.2   Ubuntu 22.04.3 LTS   5.15.0-71-generic
node2      Ready    <none>          2d      v1.28.0   192.168.0.3   Ubuntu 22.04.3 LTS   5.15.0-71-generic
```

- `-o wide`：显示节点 IP、操作系统、K8s 版本等详细信息。
- `--show-labels`：显示节点标签。

```bash
kubectl describe node <node-name>
#查看单个节点的详细信息（如资源配置、标签、污点、事件等）。
```

### **资源管理核心命令**

基础语法:

**`kubectl <操作> <资源类型> <资源名称> [参数]`**

#### kubectl get

```bash
kubectl get 查看资源
```

- `-n <namespace>`：指定命名空间（默认查看 `default` 命名空间）。
- `-A` 或 `--all-namespaces`：查看所有命名空间。
- `-o <格式>`：指定输出格式（如 `yaml`、`json`、自定义列）。
- `--watch` 或 `-w`：实时监控资源变化。

```bash
kubectl get pods -A
#查看所有命名空间的pod
```

```bash
kubectl get deployment nginx-deploy -o yaml
#以yaml格式查看单个Deployment
```

```bash
kubectl get pods -o custom-columns=NAME:.metadata.name,IP:.status.podIP,NODE:.spec.nodeName
#自定义列显示Pod的IP和所属节点
```

```bash
kubectl get pods -l app=nginx*  # 匹配标签以 nginx 开头的 Pod
```

```bash
kubectl get pods -A | grep CrashLoopBackOff  # 过滤状态异常的 Pod
kubectl get pods -o jsonpath='{range .items[?(@.status.phase=="Failed")]}{.metadata.name}{"\n"}{end}'  # JSONPath 过滤失败的 Pod
```



**查看服务**

```bash
kubectl get services
# 输出示例（ClusterIP 类型）：
NAME         TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
nginx-svc    ClusterIP   10.96.152.123   <none>        80/TCP    2d
# 输出示例（NodePort 类型）：
web-svc      NodePort    10.96.245.67    <none>        80:30080/TCP   2d
```

- `ClusterIP`：仅集群内部可访问。
- `NodePort`：通过节点随机端口暴露服务（如 `30080`）。
- `LoadBalancer`：云服务商提供的负载均衡器（需平台支持）。

**查看 Ingress 规则**

```bash
kubectl get ingress
# 输出示例：
NAME         CLASS    HOSTS             ADDRESS          PORTS   AGE
web-ingress  nginx    app.example.com   192.168.0.100    80      2d
```





#### kubectl describe

```bash
kubectl describe #查看资源的详细描述（包括配置、状态、事件等），用于故障排查。
```

```bash
kubectl describe pod nginx-pod-6668856885-abcde
```



#### kubectl apply

根据 YAML/JSON 配置文件创建或更新资源（推荐使用，支持声明式管理）。

```bash
kubectl apply -f deployment.yaml --record
# 输出：deployment.apps/nginx-deploy created（首次创建）或 updated（更新）
```

- `-f <文件路径>`：指定配置文件（支持单个文件或目录）。
- `--record`：记录操作历史（方便回滚）。



#### kubectl delete

```bash
#按名称删除：kubectl delete <资源类型> <名称>
kubectl delete pod nginx-pod
```

```bash
#按标签删除：kubectl delete <资源类型> -l <标签键=值>
kubectl delete pods -l app=nginx
```

```bash
#按配置文件删除：kubectl delete -f <文件路径>
kubectl delete -f deployment.yaml
```

**强制删除（紧急情况）**：

```bash
kubectl delete pod stuck-pod --grace-period=0 --force
```



#### kubectl exec

```bash
kubectl exec -it nginx-pod -- /bin/bash  # 进入默认容器的 bash 终端

kubectl exec -it multi-container-pod --container sidecar -- ls /data  # 查看 sidecar 容器的 /data 目录
```

- `-it`：开启交互式终端（`-i` 输入，`-t` 终端）。
- `--container <容器名>`：多容器 Pod 需指定容器名（默认第一个容器）。



#### kubectl logs

```bash
kubectl logs nginx-pod -f  # 实时查看日志

kubectl logs nginx-pod --since=1h  # 查看近 1 小时的日志
```

- `-f`：实时追踪日志（类似 `tail -f`）。
- `--since <时间>`：查看指定时间内的日志（如 `--since=2h`）。
- `--container <容器名>`：多容器场景指定容器。



#### kubectl port-forward

```bash
kubectl port-forward pod/nginx-pod 8080:80  # 将本地 8080 端口转发到 Pod 的 80 端口
# 访问 http://localhost:8080 即可访问 Pod 内的服务
```

> 将本地端口转发到 Pod 内部端口，用于本地访问 Pod 服务（如调试 Web 应用）。



#### kubectl scale

**缩放副本数**

```bash
kubectl scale deployment nginx-deploy --replicas=5  # 扩展到 5 个副本

kubectl scale statefulset mysql --replicas=3        # 调整 StatefulSet 副本数
```

>调整 Deployment/StatefulSet 的副本数量。



#### kubectl rollout

**更新操作**：

```bash
kubectl set image deployment/nginx-deploy nginx=nginx:1.25.1  # 更新容器镜像

kubectl rollout status deployment/nginx-deploy                # 查看更新状态
```

**回滚到历史版本**：

```bash
kubectl rollout history deployment/nginx-deploy #查看历史版本

kubectl rollout undo deployment/nginx-deploy --to-revision=2 #回滚到指定版本
```



#### kubectl patch

三种不同的打补丁方式

- **strategic类型的打补丁**

```bash
kubectl patch deployment nginx --patch '{"spec":{"replicas":3}}'
```

- **merge类型的打补丁**

```bash
kubectl patch pod my-pod --type=merge -p '{"spec":{"containers":[{"name":"nginx","image":"nginx:1.24"}]}}'
```

- **json类型的打补丁**

```bash
kubectl patch service my-svc --type=json -p '[{"op":"replace","path":"/spec/type","value":"LoadBalancer"}]'
```



常用的打补丁操作

1. 修改deployment副本数量

```bash
kubectl patch deployment my-app --type=merge -p '{"spec":{"replicas":5}}'
```

2. 更新容器镜像的版本

```bash
kubectl patch deployment my-app --type=json -p '[
  {
    "op": "replace",
    "path": "/spec/template/spec/containers/0/image",
    "value": "my-app:v2.0.0"
  }
]'
```

3. 添加环境变量

```bash
kubectl patch deployment my-app --type=json -p '[
  {
    "op": "add",
    "path": "/spec/template/spec/containers/0/env/-",
    "value": {
      "name": "NEW_ENV_VAR",
      "value": "hello"
    }
  }
]'
```

**写成文件后的打补丁**

```bash
# 创建 patch.json
cat <<EOF > patch.json
[
  {
    "op": "add",
    "path": "/spec/template/spec/containers/0/resources/requests",
    "value": {
      "memory": "256Mi",
      "cpu": "100m"
    }
  }
]
EOF

# 应用补丁
kubectl patch deployment my-app --type=json --patch-file patch.json
```





#### **创建 ConfigMap**

**从文件创建**：

```bash
kubectl create configmap app-config --from-file=config.properties --from-file=env.yaml
```

**从字面值创建**：

```bash
kubectl create configmap app-config --from-literal=APP_ENV=prod --from-literal=DB_HOST=mysql
```



#### **创建 Secret（敏感数据）**

**创建 Docker 认证 Secret（用于拉取私有镜像）**

```bash
kubectl create secret docker-registry regcred --docker-server=myregistry.io --docker-username=user --docker-password=pass --docker-email=email@example.com
```

**从文件创建（文件内容需为 Base64 编码）**：

```bash
echo -n "admin" | base64 > username.txt
echo -n "password123" | base64 > password.txt
kubectl create secret generic db-secret --from-file=username.txt --from-file=password.txt
```



#### **创建命名空间**：

```bash
kubectl create namespace dev
#kubectl get namespaces
```

```bash
kubectl get resourcequota -n dev
#查看命名空间内的资源配额（如 CPU、内存限制）。
```

#### kubectl clean

```bash
kubectl krew install clean  # 通过 krew 安装插件

kubectl clean all -n dev    # 清理 dev 命名空间的无用资源
```

**作用**：删除未使用的镜像、PVC 等资源（需先安装 `kubectl-clean` 插件）。







## kubernetes资源

### Pod YAML 文件基础结构

```yaml
apiVersion: v1          # API 版本 (Pod 使用 v1)
kind: Pod               # 资源类型
metadata:               # 元数据
  name: my-pod          # Pod 名称 (必须唯一)
  namespace: default    # 命名空间 (默认 default)
  labels:               # 标签 (用于选择器和分类)
    app: web-server
    env: dev
  annotations:          # 注解 (用于存储非标识性元数据)
    description: "示例 Pod"
spec:                   # Pod 规格
  enableServiceLinks: true # 是否允许service 网络链接到当前pod 默认是开启
  #nodeName: server02     # 直接指定调度某个节点
  restartPolicy: Always # 重启策略 Always Never OnFailure
  schedulerName: default-scheduler #指定使用哪个调度器
  terminationGracePeriodSeconds: 10 
  #优雅的终止pod, 当pod接收终止信号时，允许在10s内退出而不是立即退出
  #tolerations: server01 # 配置容忍污点
  # 创建数据卷
  volumes:
  - name: code
    hostPath:
      path: /var/www/html #主机的内容
      type: DirectoryOrCreate
  
  containers:           # 容器定义 (至少一个)
  - name: nginx         # 容器名称
    image: nginx:1.23   # 镜像名称
    imagePullPolicy: Always #镜像拉取方式 Always, Never, IfNotPresent
    volumeMounts: #数据卷挂载
    - name: code  #刚刚创建的数据卷的名称
      mountPath: /usr/share/nginx/html #要映射到容器内的路径
      readOnly: false #是否只读
    ports:              # 容器端口
    - containerPort: 80
      protocol: TCP
    resources:          # 资源请求与限制
      requests:
        memory: "64Mi"
        cpu: "250m"     # 250 millicpu (0.25 CPU)
      limits:
        memory: "128Mi"
        cpu: "500m"
```

#### `metadata` 字段

| 字段名        | 描述                                                  |
| ------------- | ----------------------------------------------------- |
| `name`        | Pod 名称 (必须符合 DNS 子域名规范，如 `my-pod-1`)     |
| `namespace`   | Pod 所属命名空间 (默认 `default`)                     |
| `labels`      | 键值对标签 (用于 Service 选择器、Deployment 管理等)   |
| `annotations` | 非标识性元数据 (如版本信息、构建时间、第三方工具配置) |

```yaml
metadata:
  name: api-gateway
  namespace: production #名空间
  labels: #键值对标签
    app: api-gateway
    tier: backend
    env: production
  annotations:
    kubernetes.io/description: "API 网关服务"
    prometheus.io/scrape: "true"  # 用于 Prometheus 监控
```

#### `spec.containers` 字段

定义 Pod 内的容器配置，支持多容器模式（如 Sidecar 模式）。



| 字段名            | 描述                                             |
| ----------------- | ------------------------------------------------ |
| `name`            | 容器名称 (必须唯一)                              |
| `image`           | 容器镜像 (格式：`[仓库地址]/[镜像名]:[标签]`)    |
| `imagePullPolicy` | 镜像拉取策略 (`Always`, `Never`, `IfNotPresent`) |
| `ports`           | 容器暴露的端口                                   |
| `command`         | 替代容器默认的启动命令                           |
| `args`            | 传递给启动命令的参数                             |
| `env`             | 环境变量配置                                     |
| `resources`       | 资源请求与限制 (CPU/Memory)                      |
| `volumeMounts`    | 挂载卷配置                                       |
| `livenessProbe`   | 存活探针 (检查容器是否健康)                      |
| `readinessProbe`  | 就绪探针 (检查容器是否准备好接收流量)            |

```yaml
containers:
- name: main-app
  image: my-app:v1.0.0
  imagePullPolicy: Always
  ports:
  - containerPort: 8080
    name: http
    protocol: TCP
  command: ["/app/start.sh"]  # 替代默认命令
  args: ["--config", "/config.yaml"]  # 传递参数
  env:
  - name: DB_HOST
    value: "mysql-server"
  - name: DB_PASSWORD
    valueFrom:
      secretKeyRef:
        name: db-secret
        key: password
  resources:
    requests:
      memory: "256Mi"
      cpu: "500m"
    limits:
      memory: "512Mi"
      cpu: "1"
  livenessProbe:  ####存货探针
    httpGet:
      path: /healthz
      port: 8080
    initialDelaySeconds: 30
    periodSeconds: 10
  readinessProbe:  ###就绪探针
    tcpSocket:
      port: 8080
    initialDelaySeconds: 10
    periodSeconds: 5
```

#### 存储卷配置 (`spec.volumes`)

用于挂载存储到容器内，支持多种卷类型：

```yaml
spec:
  containers:
  - name: app
    volumeMounts:
    - name: config-volume  # 必须与 volumes 中的 name 匹配
      mountPath: /etc/config
    - name: data-volume
      mountPath: /data
  
  
  volumes:
  - name: config-volume    # 卷名称
    configMap:
      name: app-config     # 引用 ConfigMap
  - name: data-volume
    emptyDir: {}           # 临时存储，随 Pod 销毁
  - name: host-volume
    hostPath:              # 挂载宿主机目录
      path: /var/log/app
      type: Directory
```

#### 网络配置

```yaml
spec:
  hostNetwork: true        # 是否使用宿主机网络 (慎用)
  dnsPolicy: ClusterFirst  # DNS 策略
  containers:
  - name: app
    ports:
    - containerPort: 8080
      hostPort: 8080       # 映射到宿主机端口 (慎用)
      protocol: TCP
```

#### Pod 调度与亲和性

```yaml
spec:
  nodeSelector:            # 节点选择器 (调度到匹配标签的节点)
    disktype: ssd
  affinity:                # 亲和性规则
    nodeAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
        - matchExpressions:
          - key: env
            operator: In
            values:
            - production
  tolerations:             # 容忍度 (允许调度到有污点的节点)
  - key: "node-role.kubernetes.io/master"
    operator: "Exists"
    effect: "NoSchedule"
```

#### 生命周期钩子

```yaml
containers:
- name: app
  lifecycle:
    postStart:             # 容器启动后执行
      exec:
        command: ["/bin/sh", "-c", "echo Hello from the postStart handler > /log"]
    preStop:               # 容器终止前执行 (优雅关闭)
      exec:
        command: ["/usr/sbin/nginx", "-s", "quit"]
```

#### 安全上下文

```yaml
spec:
  securityContext:         # Pod 级安全上下文
    runAsUser: 1000
    fsGroup: 2000
  containers:
  - name: app
    securityContext:       # 容器级安全上下文
      allowPrivilegeEscalation: false
      capabilities:
        drop: ["ALL"]
        add: ["NET_BIND_SERVICE"]
```

#### 语法检查

```bash
kubectl create --dry-run=client -f pod.yaml -o yaml
```



#### 探针

在 Kubernetes 中，**探针（Probes）** 是 kubelet 对容器执行的定期诊断，用于确定容器的健康状态。探针有三种主要类型：



1. **存活探针（Liveness Probe）**：判断容器是否正在运行。如果失败，kubelet 将根据重启策略重启容器。
2. **就绪探针（Readiness Probe）**：判断容器是否已准备好接收流量。如果失败，端点控制器将从服务的端点中排除该容器。
3. **启动探针（Startup Probe）**：判断容器内应用是否已启动。如果配置了启动探针，其他探针将在启动探针成功后才开始执行。

##### HTTP 探针

```yaml
livenessProbe:
  httpGet:
    path: /healthz
    port: 8080
    httpHeaders:
    - name: X-Custom-Header
      value: Awesome
  initialDelaySeconds: 30  # 容器启动后等待30秒再执行第一次探针
  periodSeconds: 10        # 每10秒执行一次探针
  timeoutSeconds: 5        # 探针超时时间
  successThreshold: 1      # 失败后需要连续成功多少次才被认为成功
  failureThreshold: 3      # 连续失败多少次才被认为失败
```

##### TCP 探针

```yaml
readinessProbe:
  tcpSocket:
    port: 3306
  initialDelaySeconds: 15
  periodSeconds: 5
```

##### 命令执行探针

```yaml
startupProbe:
  exec:
    command:
    - cat
    - /tmp/healthy
  failureThreshold: 30
  periodSeconds: 10
```

##### 探针参数详解

| 参数                  | 描述                                                         |
| --------------------- | ------------------------------------------------------------ |
| `initialDelaySeconds` | 容器启动后等待多久开始执行探针（秒）                         |
| `periodSeconds`       | 探针执行的频率（秒），默认 10 秒                             |
| `timeoutSeconds`      | 探针执行超时时间（秒），默认 1 秒                            |
| `successThreshold`    | 失败后需要连续成功多少次才被认为成功，默认 1 次              |
| `failureThreshold`    | 连续失败多少次才被认为失败，存活探针默认 3 次，就绪探针默认 3 次 |



### ReplicaSet

**一般不使用rs来部署我们的pod**, 因为有更高级的deployment来代替, replicaset和deployment的对比如下:

| **对比项**   | **ReplicaSet**                  | **Deployment**                      |
| ------------ | ------------------------------- | ----------------------------------- |
| **定义**     | 确保指定数量的 Pod 副本始终运行 | 管理 ReplicaSet 并提供声明式更新    |
| **层级关系** | 直接控制 Pod                    | 间接控制 Pod（通过管理 ReplicaSet） |
| **主要用途** | 纯副本管理                      | 应用部署、滚动更新、回滚            |

| **功能**        | **ReplicaSet**   | **Deployment**                           |
| --------------- | ---------------- | ---------------------------------------- |
| **滚动更新**    | ❌ 不支持         | ✅ 原生支持（`spec.strategy`）            |
| **版本历史**    | ❌ 不记录         | ✅ 保留历史版本（`revisionHistoryLimit`） |
| **回滚能力**    | ❌ 需手动操作     | ✅ 一键回滚（`kubectl rollout undo`）     |
| **暂停 / 恢复** | ❌ 不支持         | ✅ 支持（`kubectl rollout pause/resume`） |
| **状态查看**    | 仅显示当前副本数 | 提供详细的部署状态（进度、可用副本等）   |

示例:

```yaml
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: nginx-rs
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.14
```

使用场景:

| **场景**            | **推荐使用 ReplicaSet**     | **推荐使用 Deployment**                 |
| ------------------- | --------------------------- | --------------------------------------- |
| **静态副本管理**    | ✅ 直接控制副本数量          | ❌ 间接控制（通过 ReplicaSet）           |
| **滚动更新 / 回滚** | ❌ 需手动操作多个 ReplicaSet | ✅ 内置支持，简化操作                    |
| **金丝雀发布**      | ❌ 需手动协调多个 ReplicaSet | ✅ 通过 `maxSurge`/`maxUnavailable` 控制 |
| **声明式配置**      | ❌ 缺乏版本管理              | ✅ 完整的版本历史和回滚能力              |



### Daemonset

**DaemonSet** 是 Kubernetes 提供的一种资源类型，用于确保在集群中的每个节点（或指定节点）上都运行一个相同的 Pod 实例。当有新节点加入集群时，DaemonSet 会自动在上面创建 Pod；当节点被移除时，这些 Pod 也会被自动回收。

#### **filebeat使用案例**

```bash
vim filebeat.yaml #制作filebeat的配置文件
```

```bash
filebeat.inputs:
- type: log
  enabled: true
  paths:
    - /var/log/messages*

output.console:
  pretty: true
```

```bash
kubectl create configmap filebeat.conf --from-file=./filebeat.yaml  #制作filebeat的configmap映射
```

**编写daemonset的配置文件**

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: filebeat-daemonset  # DaemonSet 名称
  labels:
    app: filebeat  # DaemonSet 标签
spec:
  minReadySeconds: 3  # 新 Pod 创建后至少3秒保持就绪状态才认为部署成功
  revisionHistoryLimit: 5  # 保留的历史版本数量
  selector:
    matchLabels:
      app: filebeat  # 标签选择器，匹配具有相同标签的 Pod
  updateStrategy:  # 更新策略
    type: RollingUpdate  # 滚动更新
    rollingUpdate:
      maxSurge: "10%"  # 滚动更新期间允许的最大额外 Pod 数量
      maxUnavailable: 0  # 滚动更新期间允许的不可用 Pod 数量上限
  template:  # Pod 模板
    metadata:
      labels:
        app: filebeat  # Pod 标签，必须与 selector 匹配
    spec:
      tolerations:  # 容忍度配置，允许在特定污点的节点上调度
      - key: node-role.kubernetes.io/master
        effect: NoSchedule  # 允许在 master 节点上运行
      volumes:  # 卷配置
      - name: test  # 配置文件卷
        configMap:
          name: filebeat.conf  # 引用的 ConfigMap 名称
          items:
          - key: filebeat.yaml  # ConfigMap 中的键
            mode: 0644  # 文件权限
            path: filebeat.yaml  # 挂载路径
      - name: varlog  # 主机日志目录卷
        hostPath:
          path: /var/log  # 主机路径
          type: Directory  # 路径类型为目录
      containers:
      - name: filebeat  # 容器名称
        image: docker.elastic.co/beats/filebeat:8.18.1  # 使用的镜像
        args: [  # 容器启动参数
          "-c","/etc/filebeat.yaml",  # 指定配置文件
          "-e"  # 输出日志到标准输出
        ]
        volumeMounts:  # 卷挂载配置
        - name: varlog  # 挂载主机日志目录
          mountPath: /var/log  # 容器内挂载路径
          readOnly: true  # 只读模式
```





### Deployment

**Deployment** 是 Kubernetes 中最常用的资源类型之一，用于管理无状态应用的多个副本。它提供了声明式的应用部署、更新和回滚机制，让你可以轻松地管理应用的生命周期。



```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  labels:
    app: nginx
spec:
  replicas: 3  # 期望的 Pod 副本数
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.18
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "200m"
```

#### 更新镜像版本：

```bash
kubectl set image deployment/nginx-deployment nginx=nginx:1.25.0
# 或直接编辑 Deployment
kubectl edit deployment/nginx-deployment
```

#### 查看更新状态：

```bash
kubectl rollout status deployment/nginx-deployment
```

#### 回滚到之前版本：

```bash
kubectl rollout undo deployment/nginx-deployment
# 回滚到指定版本
kubectl rollout undo deployment/nginx-deployment --to-revision=2
```

#### 手动扩缩容：

```bash
kubectl scale deployment/nginx-deployment --replicas=5
```

deploymentNginx.yaml

部署deployNginx, nginx服务配置

```yaml
# Nginx 服务配置
apiVersion: v1
kind: Service
metadata: 
  name: nginx  # 服务名称，集群内唯一
  labels:
    app: nginx  # 服务标签，用于分类和选择
spec:
  ports:
  - name: nginx  # 端口名称，用于标识
    port: 80  # 服务端口，集群内访问地址
    protocol: TCP  # 协议类型
  selector:
    app: nginx  # 标签选择器，匹配 app=nginx 的 Pod

---
# Nginx Deployment 配置
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment  # Deployment 名称
  labels:
    app: nginx  # Deployment 标签
spec:
  replicas: 3  # 期望的 Pod 副本数
  selector:
    matchLabels:
      app: nginx  # 标签选择器，用于管理匹配的 Pod
  template:  # Pod 模板
    metadata:
      labels:
        app: nginx  # Pod 标签，需与 selector 匹配
    spec:
      containers:
      - name: nginx  # 容器名称
        image: nginx:1.18  # 容器镜像
        ports:
        - containerPort: 80  # 容器内部端口
        resources:  # 资源请求与限制
          requests:  # 容器运行所需最小资源
            memory: "64Mi"  # 内存请求
            cpu: "100m"  # CPU 请求 (100 millicpu = 0.1 CPU)
          limits:  # 容器最大可用资源
            memory: "128Mi"  # 内存限制
            cpu: "200m"  # CPU 限制
```





### StatefulSet

**StatefulSet** 是 Kubernetes 中用于管理有状态应用的工作负载资源，它为每个 Pod 提供稳定的网络标识和持久存储，确保应用在扩缩容、升级过程中保持状态的一致性。与 Deployment 相比，StatefulSet 主要解决以下问题：

- 稳定的网络标识（Pod 名称和主机名）
- 有序的部署、扩展和终止
- 持久化存储的保留和重新挂载

#### StatefulSet 核心组件

StatefulSet 依赖 **Headless Service** 来为 Pod 提供稳定的网络标识：

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql-hs
  labels:
    app: mysql
spec:
  ports:
  - port: 3306
    name: mysql
  clusterIP: None  # 声明为 Headless Service
  selector:
    app: mysql
```

#### StatefulSet 定义

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  serviceName: "mysql-hs"  # 引用 Headless Service
  replicas: 3 #副本数量
  selector:
    matchLabels:
      app: mysql
  template:
    metadata:
      labels:
        app: mysql
    spec:
      containers:
      - name: mysql
        image: mysql:8.0
        ports:
        - containerPort: 3306
          name: mysql
        volumeMounts:
        - name: mysql-persistent-storage
          mountPath: /var/lib/mysql
  volumeClaimTemplates:  # PVC 模板
  - metadata:
      name: mysql-persistent-storage
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 10Gi
```

#### Statefulset部署mysql

```yaml
# 持久卷(PersistentVolume)配置 - 为MySQL提供存储
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mysql  # PV名称，全局唯一
  labels:
    release: stable  # 标签，用于PV分类和选择
spec:
  capacity:  # 存储容量
    storage: 1Gi
  accessModes:  # 访问模式
  - ReadWriteOnce  # 单节点读写
  persistentVolumeReclaimPolicy: Recycle  # 回收策略：删除数据后可重新使用
  hostPath:  # 使用宿主机路径作为存储（仅适用于单节点测试）
    path: /var/lib/mysql-web  # 宿主机目录

---
# 无头服务(Headless Service)配置 - 为StatefulSet提供稳定网络标识
apiVersion: v1
kind: Service
metadata:
  name: mysql-web  # 服务名称，用于DNS解析
  labels:
    app: mysql-web  # 服务标签
spec:
  ports:
  - name: mysql-web  # 端口名称
    port: 3306  # 服务端口
    protocol: TCP  # 协议类型
    targetPort: 3306  # 容器端口
  clusterIP: None  # 无头服务，不分配ClusterIP
  selector:
    app: mysql-web  # 选择标签为app=mysql-web的Pod

---
# StatefulSet配置 - 管理有状态的MySQL应用
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql-web  # StatefulSet名称
  labels: 
    app: mysql-web  # 标签，用于资源分类
spec:
  minReadySeconds: 3  # 新Pod创建后至少3秒保持就绪状态才认为部署成功
  revisionHistoryLimit: 5  # 保留的历史版本数量
  serviceName: mysql-web  # 指定关联的无头服务名称，用于生成Pod域名
  selector:
    matchLabels:
      app: mysql-web  # 选择器，匹配具有相同标签的Pod
  template:  # Pod模板
    metadata:
      labels:
        app: mysql-web  # Pod标签，必须与selector匹配
        role: statefulset  # 额外标签，用于标识角色
    spec:
      containers:
      - name: mysql  # 容器名称
        image: mysql:5.7  # 使用MySQL 5.7镜像
        env:  # 环境变量配置
        - name: MYSQL_ROOT_PASSWORD
          value: "Jnutter12_"  # root密码（生产环境应使用Secret）
        - name: MYSQL_DATABASE
          value: "mydb"  # 初始化数据库名称
        - name: MYSQL_USER
          value: "abc"  # 创建的用户
        - name: MYSQL_PASSWORD
          value: "Jnutter12_"  # 用户密码
        ports:
        - containerPort: 3306  # MySQL服务端口
        volumeMounts:  # 挂载持久卷
        - name: mysql  # 与volumeClaimTemplates名称匹配
          mountPath: /var/lib/mysql  # 容器内挂载路径
          readOnly: false  # 读写模式
        readinessProbe:  # 就绪探针，确保服务准备好接收流量
          exec:
            command: ["sh","-c","mysql -uroot -pJnutter12_ -e 'select user()'"]  # 执行SQL检查
          successThreshold: 1  # 连续1次成功视为就绪
          failureThreshold: 1  # 连续1次失败视为未就绪
          initialDelaySeconds: 15  # 启动后15秒开始探测
          periodSeconds: 15  # 每15秒探测一次
          timeoutSeconds: 5  # 超时时间5秒

  volumeClaimTemplates:  # PVC模板，自动创建PV绑定
  - metadata:
      name: mysql  # PVC名称
    spec:
      accessModes: [ "ReadWriteOnce" ]  # 访问模式，与PV匹配
      resources:
        requests:
          storage: 50Gi  # 请求的存储容量
```



#### StatefulSet 更新策略

##### 1. RollingUpdate（默认）

```yaml
updateStrategy:
  type: RollingUpdate
  rollingUpdate:
    partition: 2  # 从序号 >= 2 的 Pod 开始更新
    #当想要停下整个服务更新时可以设置为
```

##### 2. OnDelete

```yaml
updateStrategy:
  type: OnDelete  # 需要手动删除 Pod 触发更新
```

#### 手动扩缩容：

```yaml
kubectl scale statefulset mysql --replicas=5
```

#### 自动扩缩容（需要 HorizontalPodAutoscaler 支持）：

```yaml
# MySQL 有状态应用的水平 Pod 自动扩缩配置
apiVersion: autoscaling/v2  # 使用 autoscaling API 版本 v2（支持更丰富的指标）
kind: HorizontalPodAutoscaler
metadata:
  name: mysql-hpa  # HPA 资源名称
spec:
  scaleTargetRef:  # 指定要自动扩缩的目标资源
    apiVersion: apps/v1
    kind: StatefulSet
    name: mysql  # 对应 MySQL StatefulSet 的名称
  minReplicas: 3  # 最小副本数，维持至少 3 个 Pod
  maxReplicas: 5  # 最大副本数，自动扩缩时不超过 5 个 Pod
  metrics:  # 定义触发扩缩容的指标规则
  - type: Resource  # 基于资源指标（CPU 或内存）
    resource:
      name: cpu  # 基于 CPU 利用率进行扩缩容
      target:
        type: Utilization  # 目标类型为 "利用率"
        averageUtilization: 70  # 平均 CPU 利用率目标值（70%）
        # 当 Pod 平均 CPU 利用率超过 70% 时扩容，低于 70% 时缩容
```

### Job和CronJob

主要用于一次性执行任务,或者计划执行任务使用

**经典使用场景:**

#### 使用job进行数据备份

```yaml
apiVersion: batch/v1
kind: Job
metedata:
  name: mysql-backup
spec:
  template:
    spec:
      containers:
      - name: backup
        image: mysql:8.0
        command: ["sh","-c","mysqldump -uroot -pJnutter12_ --all-databases --single-transaction > full_backup.sql"]
```

#### 每周日定时凌晨2点清理日志

```yaml
apiVersion: batch/v1beta1
kind: CronJob
metadata:
  name: log-cleanup
spec:
  schedule: "0 2 * * 0"  # 每周日凌晨 2:00
  timezone: "Asia/Shanghai"
  startingDeadlineSeconds: 1800  # 任务启动延迟不超过 30 分钟
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: cleaner
            image: busybox:1.36
            command: ["/bin/sh", "-c"]
            args:
            - |
              # 删除 7 天前的日志文件
              find /var/log/app/ -type f -mtime +7 -exec rm -f {} \;
              # 压缩 3 天前的日志文件
              find /var/log/app/ -type f -mtime +3 -exec gzip {} \;
            volumeMounts:
            - name: log-volume
              mountPath: /var/log/
          restartPolicy: Never
          volumes:
          - name: log-volume
            hostPath:
              path: /var/log/  # 直接挂载主机日志目录
              type: Directory
```

####  **定时数据同步（每小时从 Redis 导出数据到 MySQL）**

```yaml
apiVersion: batch/v1beta1
kind: CronJob
metadata:
  name: redis-to-mysql
spec:
  schedule: "0 * * * *"  # 每小时执行一次
  timezone: "Asia/Shanghai"
  concurrencyPolicy: Replace  # 如果上次任务未完成，则替换
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: sync
            image: data-sync:v1
            env:
            - name: REDIS_HOST
              value: "redis-server"
            - name: REDIS_PORT
              value: "6379"
            - name: MYSQL_HOST
              value: "mysql-server"
            - name: MYSQL_USER
              valueFrom:
                secretKeyRef:
                  name: mysql-credentials
                  key: username
            - name: MYSQL_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: mysql-credentials
                  key: password
            command: ["/bin/sh", "-c"]
            args:
            - |
              # 从 Redis 获取数据并同步到 MySQL
              python sync.py --redis-key "user_sessions" --mysql-table "session_history"
          restartPolicy: OnFailure
```

#### **资源监控告警（每 15 分钟检查节点负载）**

```yaml
apiVersion: batch/v1beta1
kind: CronJob
metadata:
  name: node-monitor
spec:
  timezone: "Asia/Shanghai"
  schedule: "*/15 * * * *"  # 每 15 分钟执行一次
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: monitor
            image: prometheus-operator/kube-prometheus:v0.12.0
            command: ["/bin/sh", "-c"]
            args:
            - |
              # 查询 Prometheus 获取节点 CPU 使用率
              CPU_USAGE=$(curl -s "http://prometheus-server:9090/api/v1/query?query=100-(avg by (instance)(irate(node_cpu_seconds_total{mode=\"idle\"}[5m]))*100)" | jq '.data.result[0].value[1]')
              
              # 如果 CPU 使用率超过 80%，发送告警
              if (( $(echo "$CPU_USAGE > 80" | bc -l) )); then
                curl -X POST "https://alertmanager:9093/api/v1/alerts" \
                  -H "Content-Type: application/json" \
                  -d '[{"labels":{"alertname":"HighCPU","severity":"warning"},"annotations":{"summary":"节点 CPU 使用率过高"}}]'
              fi
          restartPolicy: Never
```



## pod的调度

### 资源限制

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web
spec:
  containers:
  - name: web
    image: nginx:1.18
    resources: 
    #k8s会根据requests的值去寻找有足够的资源的node来调度此node
      requests:
        memory: "64Mi"
        cpu: "250m" #这个值用作于动态部署时的资源监控的分母
      limits:
        memory: "128Mi"
        cpu: "500m" #在工作中设置为容器的崩溃界限,保障pod永不崩溃
    #两者一个是最低需求,一个为最大限制,也因此request必须小于limit,并且request配置一般低于limit的20%-30%
    #如果没有节点能够满足request的基本需求,则pod将处于pending状态,所以request不能随便设置,但是limit资源超出节点的限制也可以部署在node节点上
    
```

### nodeName

```yaml
#直接在pod的配置文件中指定nodeName
apiVersion: v1
kind: Pod
metadata:
  name: test
spec:
  nodeName: server02
  containers:
  - name: test
    image: nginx:1.18
```

### nodeSelector

```bash
kubectl get nodes --show-labels
#查看标签
kubectl label nodes/docker-32 disk=ssd
#打上标签
```

```yaml
#使用主机标签选择器,决定pod在那个主机运行
apiVersion: v1
kind: Pod
metadata:
  name: my-pod3
  namespace: default
  labels:
    L1: v1
    L2: v2
spec:
  nodeSelector:
    disk: "ssd"
```

### 节点亲和

#### 节点亲和类型

**1. 硬亲和性**

Pod必须调度到满足所有节点指定规规则的节点,否则调度失败

一般用于资源的强绑定(比如在运行时要指定有GPU,SSD或特定硬件的节点)

给节点打上标签

```bash
kubectl label nodes node-ssd disk=ssd
```

pod定义

```yaml
apiVersion: v1
kind : Pod
metadata:
  name: ssd-pod
spec:
  containers:
  - name: app
    image: nginx
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
      - matchExpressions:
        - key: disk
          operator: In #In、NotIn、Exists、DoesNotExist
          values: ["ssd"]  # 必须匹配disk=ssd的节点
```





**2. 软亲和性**

Pod会优先调度到满足条件的节点,但允许调度都按不满足条件的节点

尽力的满足调度需求(有限使用特定区域的节点)

打上标签

```bash
kubectl label nodes node-uswest region=us-west
```

pod定义

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: preferred-pod
spec:
  containers:
  - name: app
    image: nginx
  # 软亲和性配置（权重100）
  nodeAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
    - weight: 100  # 权重越高，优先级越高
      preference:
        matchExpressions:
        - key: region
          operator: In
          values: ["us-west"]
```







### 污点与容忍

#### **污点（Taints）**

- **作用**：给节点打 “污点标签”，使节点拒绝调度不符合条件的 Pod（除非 Pod 明确声明 “容忍” 该污点）。
- **语法**：通过 `kubectl taint` 命令或 YAML 配置为节点添加污点，格式为：

```yaml
key=value:effect
```

- **`key`**：污点的键（必填）。
- **`value`**：污点的值（可选，若未指定则为 `key:`）。
- `effect`：污点的效果，可选值：
  - `NoSchedule`：**严格禁止** Pod 调度到该节点（常用）。
  - `PreferNoSchedule`：**尽量避免** Pod 调度到该节点（柔性策略）。
  - `NoExecute`：不仅禁止新 Pod 调度，还会驱逐已存在的不满足容忍条件的 Pod（用于节点维护）。



#### **容忍（Tolerations）**

- **作用**：Pod 通过声明 “容忍” 某个污点，允许被调度到带有该污点的节点。
- **语法**：在 Pod 的 YAML 配置中通过 `tolerations` 字段声明容忍规则，格式为：

```yaml
tolerations:
- key: "key"
  operator: "Equal" # 匹配方式，可选 Equal（等值）或 Exists（存在即可，忽略 value）
  value: "value"    # 当 operator 为 Equal 时必填
  effect: "effect"   # 需与污点的 effect 一致（如 NoSchedule、NoExecute）
  tolerationSeconds: 3600 # 仅对 NoExecute 有效，指定 Pod 可在节点上保留的时间（秒）
```

#### 给节点增加污点

写在pod里面 可以写在pod里面

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mysql-deploy
spec:
  replicas: 2
  template:
    spec:
      tolerations:
      - key: "node-role.kubernetes.io/db"
        operator: "Equal"  #模式Exists 不包含 这个key值为yes,也就是不匹配的打上污点
                           #模式Equal  对应的节点的
        value: "yes"
        effect: "NoSchedule"
      containers:
      - name: mysql
        image: mysql:8.0
```

```yaml
spec:
  tolerations:
  - key: key1
    operator: Equal
    value: aa #容忍 key1 value 为aa 的NoExecute污点,但是30秒后会被驱逐
    effect: NoExecute #禁止新 Pod 调度，还会驱逐已存在的不满足容忍条件的 Pod
    tolerationSeconds: 30
    
  - key: key1
    operator: Exists
    effect: NoSchedule
    #容忍 任意key 任意value的值, 并且污点为NoSchedule的
    
  - operator: Exists
    effect: NoExecute
    #容忍任意key 任意value,污点为NoExecute的污点
    
  - key: key1
    operator: Exists
    #容忍key为key1的所有类型的污点
    
  - key: key1
    operator: Equal
    value: aa
    #容忍key1 value为aa的所有类型的污点
    
```



```yaml
# kubectl get nodes
NAME       STATUS   ROLES           AGE     VERSION
server01   Ready    control-plane   5d23h   v1.27.16
server02   Ready    <none>          5d23h   v1.27.16
server03   Ready    <none>          5d23h   v1.27.16
```

通过命令的方式打污点

```bash
kubectl taint nodes server02 node-role.kubernetes.io/db=yes:NoSchedule
```

解除污点

```bash
kubectl taint nodes server02 node-role.kubernetes.io/db=yes:NoSchedule-
```

在后面加一个`-`就可以了



#### 给节点添加容忍

写在pod文件里面 写在容器里面

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mysql-deploy
spec:
  replicas: 2
  template:
    spec:
      tolerations:
      - key: "node-role.kubernetes.io/db"
        operator: "Equal"
        value: "yes"
        effect: "NoSchedule"
      containers:
      - name: mysql
        image: mysql:8.0
```









## kubernetes服务Service

### 服务类型

#### **1. ClusterIP**（默认）

- **特点**：仅集群内部可访问，分配集群内部 IP。
- **应用场景**：集群内服务间通信（如 Web 应用 → 数据库）。

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql-service
spec:
  type: ClusterIP
  selector:
    app: mysql          # 匹配标签为 app=mysql 的 Pod
  ports:
  - protocol: TCP
    port: 3306          # 服务端口
    targetPort: 3306    # Pod 端口
```

##### **无头服务**（ClusterIP=None）

```yaml
spec:
  clusterIP: None  # 无头服务
  selector:
    app: etcd
```



#### 2. **NodePort**

- **特点**：在每个节点上开放固定端口（默认范围 30000-32767），通过 `NodeIP:NodePort` 访问。
- **应用场景**：外部客户端直接访问集群内服务（测试环境）。

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql-service
spec:
  type: NodePort
  selector:
    app: mysql          # 匹配标签为 app=mysql 的 Pod
  ports:
  - port: 80            # 服务端口
    nodePort: 30080     # 节点端口（手动指定或自动分配）
```

示例:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nginx-service
spec:
  type: NodePort
  selector:
    app: nginx
  ports:
  - protocol: TCP
    port: 80
    targetPort: 80
    nodePort: 30080
```



#### 3. **LoadBalancer**

- **特点**：依赖云厂商负载均衡器（如 AWS ELB、GCP LoadBalancer），自动分配外部 IP。
- **应用场景**：生产环境暴露服务到公网。

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql-service
spec:
  selector:
    app: mysql          # 匹配标签为 app=mysql 的 Pod
  type: LoadBalancer
  externalTrafficPolicy: Local  # 可选：保留客户端 IP
```

#### 4. **ExternalName**

- **特点**：将服务映射到外部域名（如 `mysql.example.com`），不创建实际端点。
- **应用场景**：访问集群外服务（如第三方 API）。

```yaml
spec:
  type: ExternalName
  externalName: api.example.com  # 外部域名
```

这个服务一般用于公司的迁移云上服务



## PV与PVC

### hostPath实现PV持久化存储

创建pv

```yaml
apiVersion: v1
kind: PersistenVolume
metadata:
  name: db1
  labels:
    release: stable
spec:
  capacity:
    storage: 1Gi #指定了该 PV 提供的存储容量为 1GB
    accessModes:
    - ReadWriteOnce #ReadOnlyMany (多个节点只读) 和 ReadWriteMany (多个节点读写)
    persistentVolumeReclaimPolicy: Recycle
    #Recycle: 回收卷的内容以便再次使用 (已弃用，推荐使用 Retain 或 Delete)
    hostPath:
      type: DirectoryOrCreate
      path: /var/lib/mysql-PV #节点上实际存储的路径
```

- **Retain**（保留）是一种资源删除策略，当对资源执行删除操作时，K8s 会将资源标记为删除状态，但不会立即从存储中移除其数据。
- 该策略允许用户在资源 “删除” 后仍能查看其配置和状态，便于故障排查或数据恢复。

- **Delete**（删除）是默认策略，指资源被删除后，K8s 会立即或按指定规则清除其数据和关联资源。
- 该策略用于彻底移除资源，释放集群资源（如 Pod、Service、PVC 等）。



### NFS动态PV(内部)

git地址

```http
https://github.com/kubernetes-sigs/nfs-ganesha-server-and-external-provisioner
```

路径地址

deploy/kubernetes/rbac.yaml

```bash
vim rbac.yaml
```

```yaml
kind: ClusterRole
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: nfs-provisioner-runner
rules:
  - apiGroups: [""]
    resources: ["persistentvolumes"]
    verbs: ["get", "list", "watch", "create", "delete"]
  - apiGroups: [""]
    resources: ["persistentvolumeclaims"]
    verbs: ["get", "list", "watch", "update"]
  - apiGroups: ["storage.k8s.io"]
    resources: ["storageclasses"]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: ["events"]
    verbs: ["create", "update", "patch"]
  - apiGroups: [""]
    resources: ["services", "endpoints"]
    verbs: ["get"]
  - apiGroups: ["extensions"]
    resources: ["podsecuritypolicies"]
    resourceNames: ["nfs-provisioner"]
    verbs: ["use"]
---
kind: ClusterRoleBinding
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: run-nfs-provisioner
subjects:
  - kind: ServiceAccount
    name: nfs-provisioner
     # replace with namespace where provisioner is deployed
    namespace: default
roleRef:
  kind: ClusterRole
  name: nfs-provisioner-runner
  apiGroup: rbac.authorization.k8s.io
---
kind: Role
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: leader-locking-nfs-provisioner
rules:
  - apiGroups: [""]
    resources: ["endpoints"]
    verbs: ["get", "list", "watch", "create", "update", "patch"]
---
kind: RoleBinding
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: leader-locking-nfs-provisioner
subjects:
  - kind: ServiceAccount
    name: nfs-provisioner
    # replace with namespace where provisioner is deployed
    namespace: default
roleRef:
  kind: Role
  name: leader-locking-nfs-provisioner
  apiGroup: rbac.authorization.k8s.io
```

路径地址

deploy/kubernetes/deployment.yaml

```bash
vim deployment.yaml
```

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: nfs-provisioner
---
kind: Service
apiVersion: v1
metadata:
  name: nfs-provisioner
  labels:
    app: nfs-provisioner
spec:
  ports:
    - name: nfs
      port: 2049
    - name: nfs-udp
      port: 2049
      protocol: UDP
    - name: nlockmgr
      port: 32803
    - name: nlockmgr-udp
      port: 32803
      protocol: UDP
    - name: mountd
      port: 20048
    - name: mountd-udp
      port: 20048
      protocol: UDP
    - name: rquotad
      port: 875
    - name: rquotad-udp
      port: 875
      protocol: UDP
    - name: rpcbind
      port: 111
    - name: rpcbind-udp
      port: 111
      protocol: UDP
    - name: statd
      port: 662
    - name: statd-udp
      port: 662
      protocol: UDP
  selector:
    app: nfs-provisioner
---
kind: StatefulSet
apiVersion: apps/v1
metadata:
  name: nfs-provisioner
spec:
  selector:
    matchLabels:
      app: nfs-provisioner
  serviceName: "nfs-provisioner"
  replicas: 1
  template:
    metadata:
      labels:
        app: nfs-provisioner
    spec:
      serviceAccount: nfs-provisioner
      terminationGracePeriodSeconds: 10
      containers:
        - name: nfs-provisioner
          image: registry.k8s.io/sig-storage/nfs-provisioner:v4.0.8
          ports:
            - name: nfs
              containerPort: 2049
            - name: nfs-udp
              containerPort: 2049
              protocol: UDP
            - name: nlockmgr
              containerPort: 32803
            - name: nlockmgr-udp
              containerPort: 32803
              protocol: UDP
            - name: mountd
              containerPort: 20048
            - name: mountd-udp
              containerPort: 20048
              protocol: UDP
            - name: rquotad
              containerPort: 875
            - name: rquotad-udp
              containerPort: 875
              protocol: UDP
            - name: rpcbind
              containerPort: 111
            - name: rpcbind-udp
              containerPort: 111
              protocol: UDP
            - name: statd
              containerPort: 662
            - name: statd-udp
              containerPort: 662
              protocol: UDP
          securityContext:
            capabilities:
              add:
                - DAC_READ_SEARCH
                - SYS_RESOURCE
          args:
            - "-provisioner=k8s.my.io/nfs"  # nfs  制备的器名称，需要在 pvc 中调用
          env:
            - name: POD_IP
              valueFrom:
                fieldRef:
                  fieldPath: status.podIP
            - name: SERVICE_NAME
              value: nfs-provisioner
            - name: POD_NAMESPACE
              valueFrom:
                fieldRef:
                  fieldPath: metadata.namespace
          imagePullPolicy: "IfNotPresent"
          volumeMounts:
            - name: export-volume
              mountPath: /export
      volumes:
        - name: export-volume
          hostPath:
            path: /srv
```

路径地址

deploy/kubernetes/class.yaml

```bash
vim class.yaml
```

```yaml
kind: StorageClass
apiVersion: storage.k8s.io/v1
metadata:
  name:  my-nfs
provisioner: k8s.my.io/nfs #跟上面的一样
mountOptions:
  - vers=4.1
# 资源回收策略  Retain / Delete(默认)
reclaimPolicy: Retain
```

开始制备

**注意： 必须在 制备插件调度的节点 安装 nfs-utils 以支持nfs文件系统**

```bash
kubectl apply -f rbac.yaml
kubectl apply -f deployment.yaml
kubectl apply -f class.yaml
```

### NFS动态PV(外部)

git官网地址

```http
https://github.com/kubernetes-sigs/nfs-subdir-external-provisioner/tree/master
```

class.yaml

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: nfs-client
provisioner: k8s-sigs.io/nfs-subdir-external-provisioner # or choose another name, must match deployment's env PROVISIONER_NAME'
parameters:
  #archiveOnDelete: "false" 则清除目录   “true” 保留目录
  #如果onDelete存在忽略archiveOnDelete字段  onDelete: "delete" 释放时清理 onDelete: "retain" 释放时保留
  archiveOnDelete: "true"
```

nfs-provisioner.yaml

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nfs-client-provisioner
  labels:
    app: nfs-client-provisioner
  # replace with namespace where provisioner is deployed
  namespace: default
spec:
  replicas: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app: nfs-client-provisioner
  template:
    metadata:
      labels:
        app: nfs-client-provisioner
    spec:
      serviceAccountName: nfs-client-provisioner
      containers:
        - name: nfs-client-provisioner
          # 制备器的 镜像
          image: registry.cn-shenzhen.aliyuncs.com/king008ay/k8s:nfs-subdir-external-provisioner-v4.0.2
          volumeMounts:
            - name: nfs-client-root
              mountPath: /persistentvolumes
          env:
            - name: PROVISIONER_NAME
              value: k8s-sigs.io/nfs-subdir-external-provisioner # 制备器名称
            - name: NFS_SERVER
              value: 192.168.50.30 # nfs 服务地址
            - name: NFS_PATH
              value: /var/share #nfs  共享目录
      volumes:
        - name: nfs-client-root
          nfs:
            server: 192.168.50.30 # nfs 服务地址
            path: /var/share # nfs 共享目录

```

rbac.yaml

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: nfs-client-provisioner
  # replace with namespace where provisioner is deployed
  namespace: default
---
kind: ClusterRole
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: nfs-client-provisioner-runner
rules:
  - apiGroups: [""]
    resources: ["nodes"]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: ["persistentvolumes"]
    verbs: ["get", "list", "watch", "create", "delete"]
  - apiGroups: [""]
    resources: ["persistentvolumeclaims"]
    verbs: ["get", "list", "watch", "update"]
  - apiGroups: ["storage.k8s.io"]
    resources: ["storageclasses"]
    verbs: ["get", "list", "watch"]
  - apiGroups: [""]
    resources: ["events"]
    verbs: ["create", "update", "patch"]
---
kind: ClusterRoleBinding
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: run-nfs-client-provisioner
subjects:
  - kind: ServiceAccount
    name: nfs-client-provisioner
    # replace with namespace where provisioner is deployed
    namespace: default
roleRef:
  kind: ClusterRole
  name: nfs-client-provisioner-runner
  apiGroup: rbac.authorization.k8s.io
---
kind: Role
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: leader-locking-nfs-client-provisioner
  # replace with namespace where provisioner is deployed
  namespace: default
rules:
  - apiGroups: [""]
    resources: ["endpoints"]
    verbs: ["get", "list", "watch", "create", "update", "patch"]
---
kind: RoleBinding
apiVersion: rbac.authorization.k8s.io/v1
metadata:
  name: leader-locking-nfs-client-provisioner
  # replace with namespace where provisioner is deployed
  namespace: default
subjects:
  - kind: ServiceAccount
    name: nfs-client-provisioner
    # replace with namespace where provisioner is deployed
    namespace: default
roleRef:
  kind: Role
  name: leader-locking-nfs-client-provisioner
  apiGroup: rbac.authorization.k8s.io

```









## configmap和secret

### **ConfigMap：明文配置管理**

直接定义明文数据

```bash
# 假设当前目录有一个名为 app.properties 的文件
kubectl create configmap nginx-conf --from-file=/tmp/nginx.conf
# /tmp/nginx.conf提前订
```

当作环境使用

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: test
spec:
  containers:
  - name: test
    image: nginx
    envFrom:
    - configMapRef:
        name: nginx-conf
```

作为文件挂载

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: example-pod
spec:
  containers:
  - name: test
    image: nginx
    volumeMounts:
    - name: config-volume
      mountPath: /etc/config
  volumes:
  - name: config-volume
    configMap:
      name: nginx-conf
```

### secret密文配置管理

```bash
kubectl create secret generic my-secret --from-literal=password=mysecretpassword
```

```bash
kubectl create secret generic my-secret --from-file=password=./password.txt
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-pod
spec:
  containers:
  - name: app-container
    image: nginx
    volumeMounts:
    - name: secret-volume
      mountPath: /etc/secret
  volumes:
  - name: secret-volume
    secret:
      secretName: my-secret

```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-pod
spec:
  containers:
  - name: app-container
    image: nginx
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: my-secret
          key: password

```





## 用户管理

Kubernetes 使用证书来认证和验证用户（或 ServiceAccount）的身份。可以通过 **X.509 证书**、**Kubeconfig 文件** 或 **Bearer Token** 来进行认证。

#### **生成证书签名请求（CSR）**

首先，生成开发人员的私钥和证书签名请求：

```bash
openssl genrsa -out dev-user.key 2048
openssl req -new -key dev-user.key -out dev-user.csr -subj "/CN=dev-user/O=dev-team"
```

#### **签署证书**

```bash
# 使用 Kubernetes CA 进行签名
openssl x509 -req -in dev-user.csr -CA /etc/kubernetes/pki/ca.crt -CAkey /etc/kubernetes/pki/ca.key -CAcreateserial -out dev-user.crt -days 365
```

### **配置 kubeconfig 文件**

为了让开发人员能够访问集群，`kubeconfig` 文件是必须的。这个文件包含了集群的认证信息、API 服务器的地址、以及用户的身份验证凭证。





## kubernetes的MySQL迁移上云

Dockerfile

```bash
FROM        alpine:3.10
WORKDIR   /code
COPY      target/myweb-v1.jar   ./
```

原始endpoint的链接本地数据库

```yaml
apiVersion: v1
kind: Endpoints
metadata:
  name: mysql-web
subsets:
- addresses:
  - ip: 192.168.50.13
  ports:
   - port: 3306
     name: mysql-web
---
apiVersion: v1
kind: Service
metadata:
  name: mysql-web
  labels:
    app: mysql-web
spec:
  type: ClusterIP
  ports:
  - name: mysql-web
    port: 3306
    protocol: TCP
    targetPort: 3306
```

```yaml
# cat web.yaml
apiVersion: v1
kind: Service
metadata:
  name: ngx-svc
  labels:
    app: ngx-svc
spec:
  type: NodePort
  selector:
    app: jar
  ports:
  - name: http
    port: 80
    targetPort: 8080
    nodePort: 30080
    protocol: TCP
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: jar-deployment
  labels:
    app: jar
spec:
  minReadySeconds: 3
  revisionHistoryLimit: 5
  replicas: 1
  selector:
    matchLabels:
      app: jar
  template:
    metadata:
      labels:
        app: jar
    spec:
      enableServiceLinks: true
      restartPolicy: Always
      schedulerName: default-scheduler
      terminationGracePeriodSeconds: 10

      volumes:
      - name: share-code
        emptyDir: {}

      initContainers:
      - name: init-code
        image: crpi-09odj37qmvod4dnv.cn-shenzhen.personal.cr.aliyuncs.com/orgies/jar:v1
        imagePullPolicy: IfNotPresent
        command: ["sh","-c","cp /code/myweb-v1.jar  /tmp"]
        volumeMounts:
        - name: share-code
          mountPath: /tmp

      containers:
      - name: jdk
        image: openjdk:8-jre-alpine
        imagePullPolicy: IfNotPresent
        command: ["java"]
        args: ["-jar", "/app/myweb-v1.jar"]
        ports:
        - containerPort: 8080
          protocol: TCP
        resources:
          limits:
            cpu: 1
            memory: 1Gi
          requests:
            cpu: 500m
            memory: 500Mi
        terminationMessagePath: /dev/termination-log
        terminationMessagePolicy: File
        volumeMounts:
        - name: share-code
          mountPath: /app
        livenessProbe:
          tcpSocket:
            port: 8080
          initialDelaySeconds: 30  # 延长启动检查时间
          periodSeconds: 5
          failureThreshold: 3
```

迁移上云

```yaml
# cat yun.mysql.yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: mysql
  labels:
    release: stable
spec:
  capacity:
    storage: 1Gi
  accessModes:
  - ReadWriteOnce
  persistentVolumeReclaimPolicy: Recycle
  hostPath:
    path: /var/lib/mysql-web
---

apiVersion: v1
kind: Service
metadata:
  name: mysql-web
  labels:
    app: mysql-web
spec:
  ports:
  - name: mysql-web
    port: 3306
    protocol: TCP
    targetPort: 3306
  clusterIP: None
  selector:
    app: mysql-web

---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql-web
  labels:
    app: mysql-web

spec:
  minReadySeconds: 3
  revisionHistoryLimit: 5
  serviceName: mysql-web
  selector:
    matchLabels:
      app: mysql-web
  template:
    metadata:
      labels:
        app: mysql-web
        role: statefulset
    spec:
      containers:
      - name: mysql
        image: mysql:5.7
        env:
        - name: MYSQL_ROOT_PASSWORD
          value: "Jnutter12_"
        - name: MYSQL_DATABASE
          value: "mydb"
        - name: MYSQL_USER
          value: "abc"
        - name: MYSQL_PASSWORD
          value: "Uplooking_123"
        ports:
        - containerPort: 3306

        volumeMounts:
        - name: mysql
          mountPath: /var/lib/mysql
          readOnly: false
        readinessProbe:
          exec:
            command: ["sh","-c","mysql -uroot -pJnutter12_ -e 'select user()'"]
          successThreshold: 1
          failureThreshold: 1
          initialDelaySeconds: 15
          periodSeconds: 15
          timeoutSeconds: 5


  volumeClaimTemplates:
  - metadata:
      name: mysql
    spec:
      accessModes: [ "ReadWriteOnce" ]
      resources:
        requests:
          storage: 1Gi

```

## kubernetes部署ruoyi

### 下载若依微服务包,并且修改内容

```bash
```



