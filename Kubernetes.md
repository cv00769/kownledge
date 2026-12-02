# Kubernetes

kubernetes的核心组件



## Kubernetes 介绍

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

#### Service

**作用:** Pod 提供稳定的访问入口

**实现方式:**   **Service 是一组 Pod 的抽象层**，通过固定 IP 和端口为 Pod 提供统一访问入口。

- **示例**：
  - 创建一个 Service，将请求转发到标签为 `app=web` 的所有 Pod。
  - 即使后端 Pod 重启或扩容，Service 的 IP 和端口不变，前端服务无需修改配置。
- **类型**：
  - **ClusterIP**（默认）：仅在集群内部可访问。
  - **NodePort**：通过 Node 的端口暴露服务，允许外部流量访问。
  - **LoadBalancer**：结合云服务商的负载均衡器，实现公网访问（如 AWS ELB）。

#### 标签（Label）与选择器（Selector）

- **标签**：
  - 是附加到资源（如 Pod、Node）上的键值对（如 `env=prod`, `app=web`），用于分类和标识。
  - **作用**：控制器（如 Deployment）通过标签筛选目标 Pod，Service 通过标签找到对应的后端 Pod。
- **选择器**：
  - 是匹配标签的规则（如 `matchLabels: {app=web}`），用于关联资源。

### 控制平面核心组件详解

控制平面是 Kubernetes 集群的大脑，负责整个集群的管理工作。以下是各个核心组件的详细说明：

#### 1. kube-apiserver

**位置**：控制平面（通常部署在 Master 节点）

**核心职责**：
- Kubernetes API 的唯一入口，所有组件都通过它进行通信
- 处理 RESTful API 请求（GET、POST、PUT、DELETE）
- 数据持久化到 etcd
- 是唯一与 etcd 直接交互的组件

**关键特性**：
| 特性 | 说明 |
|------|------|
| 认证授权 | 支持多种认证方式（Token、CA证书、OIDC等） |
| 准入控制 | 支持多级准入控制器进行请求拦截和修改 |
| 限流保护 | 支持 API 限流，防止系统过载 |
| 高可用 | 支持多实例部署，通过选举机制保证一致性 |

**工作流程示例**：

```
用户 kubectl → kube-apiserver → etcd（存储）
                     ↓
              调度器/控制器管理器/其他组件
```

---

#### 2. etcd

**位置**：控制平面（高可用集群通常3-5个节点）

**核心职责**：
- 分布式键值存储，保存整个集群的所有状态数据
- 采用 Raft 一致性算法保证数据一致性
- 提供可靠的 Watch 机制供其他组件监听变化

**存储内容**：
- Pod、Service、Deployment、ConfigMap 等资源对象
- 集群节点信息
- API Server 的配置信息
- 调度决策信息

**架构特点**：
```
┌─────────────────────────────────────────┐
│              etcd 集群                    │
│  ┌─────┐   ┌─────┐   ┌─────┐           │
│  │etcd1│───│etcd2│───│etcd3│           │
│  └─────┘   └─────┘   └─────┘           │
│       (Raft 共识协议)                    │
└─────────────────────────────────────────┘
```

---

#### 3. kube-scheduler

**位置**：控制平面

**核心职责**：
- 负责 Pod 的调度，将未分配的 Pod 分配到合适的 Node
- 监听 kube-apiserver，当有新 Pod 创建且无指定节点时进行调度

**调度流程（调度算法）**：

**第一步：预选（Predicates）**
- 过滤不符合条件的节点
- 检查项：资源是否足够、端口是否冲突、标签是否匹配等

**第二步：优先级（Priorities）**
- 对通过预选的节点进行打分
- 打分因素：
  - 资源利用率（越低分数越高）
  - 亲和性/反亲和性规则
  - 数据局部性（优先调度到有数据的节点）
  - 污点和容忍度匹配度

**第三步：选择（Select）**
- 选择得分最高的节点
- 如有多个节点得分相同，随机选择

**调度示例**：

```yaml
# Pod 调度约束示例
apiVersion: v1
kind: Pod
spec:
  nodeSelector:           # 节点选择器
    disktype: ssd
  affinity:               # 亲和性
    nodeAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 80
        preference:
          matchExpressions:
          - key: zone
            operator: In
            values:
            - zone-a
  tolerations:           # 容忍度
  - key: "gpu"
    operator: "Exists"
    effect: "NoSchedule"
```

---

#### 4. kube-controller-manager

**位置**：控制平面

**核心职责**：
- 运行各种控制器，确保集群期望状态与实际状态一致
- 通过 kube-apiserver 监控集群状态，发现偏差后自动修复

**主要控制器**：

| 控制器 | 作用 |
|--------|------|
| Node Controller | 监控节点状态，标记不可用节点 |
| Replication Controller | 确保 Pod 副本数与期望一致（已被 ReplicaSet 替代） |
| Deployment Controller | 管理 Deployment 的部署和更新 |
| ReplicaSet Controller | 确保指定数量的 Pod 副本运行 |
| StatefulSet Controller | 管理有状态应用 |
| DaemonSet Controller | 确保每个节点运行一个 Pod |
| Job Controller | 管理一次性任务 |
| CronJob Controller | 管理定时任务 |
| Endpoint Controller | 维护 Service 与 Pod 的关联 |
| Service Account Controller | 管理 Service Account |
| Namespace Controller | 管理命名空间生命周期 |
| PersistentVolume Controller | 管理 PV 和 PVC 的绑定 |

**工作原理（控制循环）**：

```
┌─────────────┐    观察    ┌─────────────┐
│  期望状态    │ ────────→ │  实际状态    │
│  (Spec)     │ ←──────── │  (Status)   │
└─────────────┘   比较修复  └─────────────┘
       ↑                              │
       │                              │
       └────────── Controller ────────┘
```

---

#### 5. cloud-controller-manager（云厂商控制器）

**位置**：控制平面（仅在云环境中使用）

**核心职责**：
- 与云平台 API 交互，管理云资源
- 让 Kubernetes 可以在不同云厂商之间移植

**主要模块**：

| 模块 | 作用 |
|------|------|
| Node Controller | 从云平台获取节点信息，标记不可用节点 |
| Route Controller | 在云平台上配置容器网络路由 |
| Service Controller | 创建、删除、更新云平台的负载均衡器 |
| Volume Controller | 管理云存储卷的挂载和卸载 |

---

### Node 节点组件详解

Node 是 Kubernetes 集群中的工作节点，负责运行 Pod。以下是 Node 上的核心组件：

#### 1. kubelet

**位置**：每个 Node 节点

**核心职责**：
- Node 的"代言人"，是唯一运行在 Node 上的控制平面组件
- 与 kube-apiserver 通信，报告节点和 Pod 状态
- 根据调度结果，在本节点启动、停止、监控容器

**主要功能**：

| 功能 | 说明 |
|------|------|
| Pod 管理 | 通过 CRI 与容器运行时交互，创建/删除 Pod |
| 镜像管理 | 预热和清理容器镜像 |
| 健康检查 | 执行存活探针、就绪探针、启动探针 |
| 资源报告 | 定期向 kube-apiserver 报告节点资源使用情况 |
| 存储挂载 | 挂载 Volume 到容器 |
| 日志收集 | 收集容器日志供 kubectl logs 使用 |

**kubelet 工作流程**：

```
kube-apiserver（调度决策）
        ↓
    kubelet（接收 Pod Spec）
        ↓
    CRI（容器运行时接口）→ containerd/docker
        ↓
    创建 Pause 容器 + 业务容器
        ↓
    监控容器状态 → 上报给 kube-apiserver
```

---

#### 2. kube-proxy

**位置**：每个 Node 节点

**核心职责**：
- 维护 Node 上的网络规则，实现 Service 的负载均衡
- 监听 kube-apiserver 中 Service 和 Endpoint 的变化
- 转发到 Service 的流量到后端 Pod

**工作模式演进**：

**userspace 模式（早期）**
- kube-proxy 在用户态监听 Service IP
- 流量经过 kube-proxy 转发
- 性能较差，已不推荐使用

**iptables 模式（默认）**
- kube-proxy 直接写入 iptables 规则
- 内核态处理，性能较好
- 缺点：规则多时性能下降，不支持复杂负载均衡策略

**ipvs 模式（推荐）**
- kube-proxy 使用 Linux IPVS（IP Virtual Server）
- 支持更多负载均衡算法
- 性能优于 iptables
- 支持：rr（轮询）、lc（最少连接）、sh（源哈希）等

**iptables 规则示例**：

```bash
# 查看 kube-proxy 创建的 iptables 规则
iptables -t nat -L KUBE-SERVICES
iptables -t nat -L KUBE-NODEPORTS
iptables -t nat -L KUBE-POSTROUTING
```

---

#### 3. 容器运行时（Container Runtime）

**位置**：每个 Node 节点

**常见选择**：

| 运行时 | 说明 |
|--------|------|
| containerd | CNCF 毕业项目，轻量、稳定 |
| Docker | 早期使用，通过 cri-dockerd 适配 |
| CRI-O | 专注于 OCI 标准，K8s 友好 |
| Podman | 无守护进程，更安全 |

**CRI（Container Runtime Interface）**：
- Kubernetes 定义的容器运行时接口标准
- 让 Kubernetes 可以使用任何符合 CRI 的运行时
- 不再依赖 Docker 的原生 API

**容器运行时组件关系**：

```
┌─────────────────────────────────────────────────┐
│                     kubelet                      │
│  ┌───────────────────────────────────────────┐  │
│  │          CRI (Container Runtime Interface) │  │
│  └───────────────────────────────────────────┘  │
│         ↓                    ↓                    │
│  ┌──────────────┐    ┌──────────────────┐       │
│  │   containerd  │    │  cri-dockerd      │       │
│  │   (原生CRI)    │    │  (Docker适配器)    │       │
│  └──────────────┘    └──────────────────┘       │
│         ↓                    ↓                    │
│  ┌────────────────────────────────────────────┐  │
│  │              OCI (Open Container Initiative) │  │
│  │   ┌─────────┐  ┌─────────┐  ┌─────────┐   │  │
│  │   │  runc   │  │  crun   │  │ youki   │   │  │
│  │   └─────────┘  └─────────┘  └─────────┘   │  │
│  └────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────┘
```

---

#### 4. crictl 工具

**位置**：Node 节点命令行工具

**核心职责**：
- Kubernetes 容器运行时命令行工具
- 用于调试和排查容器运行时问题
- 直接与 CRI 交互

**常用命令**：

```bash
# 查看运行中的容器
crictl ps

# 查看镜像列表
crictl images

# 查看日志
crictl logs <container_id>

# 进入容器
crictl exec -it <container_id> sh

# 强制删除容器
crictl rm <container_id>

# 拉取镜像
crictl pull nginx:1.25
```

---

### Pod 创建完整流程

Pod 是 Kubernetes 的基本调度单元，理解 Pod 的创建流程对于深入掌握 Kubernetes 至关重要。

#### 整体流程图

```
┌─────────────────────────────────────────────────────────────────────┐
│                          Pod 创建完整流程                             │
└─────────────────────────────────────────────────────────────────────┘

    1. 用户提交请求
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                    kube-apiserver                            │
    │  • 认证(authentication)                                      │
    │  • 授权(authorization)                                       │
    │  • 准入控制(admission control)                                │
    │  • 数据验证                                                  │
    │  • 持久化到 etcd                                             │
    └────────────────────────────────────────────────────────────┘
         ↓
    2. 控制器响应
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │              kube-controller-manager                        │
    │  • Deployment Controller 创建 ReplicaSet                     │
    │  • ReplicaSet Controller 创建 Pod 对象                       │
    │  • Pod 状态更新为 Pending                                    │
    └────────────────────────────────────────────────────────────┘
         ↓
    3. 调度阶段
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                    kube-scheduler                           │
    │                                                              │
    │  ┌──────────────────────────────────────────────────────┐  │
    │  │              调度算法 (Filter → Score → Select)      │  │
    │  │                                                        │  │
    │  │  Predicates (预选):                                    │  │
    │  │  • PodFitsResources    - 资源是否满足                   │  │
    │  │  • PodFitsHostPorts    - 端口是否冲突                   │  │
    │  │  • HostName            - 节点名称匹配                   │  │
    │  │  • MatchNodeSelector    - 节点选择器                    │  │
    │  │  • NoDiskConflict       - 存储卷无冲突                   │  │
    │  │  • GeneralPredicates    - 亲和性/反亲和性                │  │
    │  │                                                        │  │
    │  │  Priorities (优先级):                                   │  │
    │  │  • SelectorSpreadPriority  - 分散同类 Pod               │  │
    │  │  • LeastRequestedPriority - 资源最空闲                  │  │
    │  │  • BalancedResourceAllocation - 资源均衡               │  │
    │  │  • NodeAffinityPriority   - 节点亲和性                  │  │
    │  │  • ImageLocalityPriority  - 镜像已存在                  │  │
    │  └──────────────────────────────────────────────────────┘  │
    │                                                              │
    │  • 绑定 NodeName 到 Pod 对象                                 │
    └────────────────────────────────────────────────────────────┘
         ↓
    4. kubelet 响应
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                      kubelet                               │
    │                                                              │
    │  ┌──────────────────────────────────────────────────────┐  │
    │  │                    Pod 同步循环                        │  │
    │  │                                                        │  │
    │  │  1. 获取 Pod 清单 (从 kube-apiserver)                 │  │
    │  │  2. 生成 Pod 状态与期望状态对比                         │  │
    │  │  3. 调用 CRI 创建容器                                  │  │
    │  │  4. 挂载存储卷                                         │  │
    │  │  5. 配置网络                                           │  │
    │  │  6. 启动探针                                           │  │
    │  │  7. 监控并上报状态                                     │  │
    │  └──────────────────────────────────────────────────────┘  │
    └────────────────────────────────────────────────────────────┘
         ↓
    5. 容器运行时创建容器
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                   containerd / Docker                       │
    │                                                              │
    │  ┌──────────────────────────────────────────────────────┐  │
    │  │                    容器创建                            │  │
    │  │                                                        │  │
    │  │  1. 拉取镜像 (pause + 业务容器镜像)                   │  │
    │  │  2. 创建 pause 容器 (根容器/基础设施容器)              │  │
    │  │     - 持有网络命名空间                                │  │
    │  │     - 持有 IP 地址                                    │  │
    │  │  3. 创建业务容器并加入 pause 容器的网络命名空间        │  │
    │  │  4. 挂载存储卷到业务容器                               │  │
    │  │  5. 启动容器进程                                       │  │
    │  │  6. 配置网络 (通过 CNI 插件)                          │  │
    │  └──────────────────────────────────────────────────────┘  │
    └────────────────────────────────────────────────────────────┘
         ↓
    6. Pod 运行
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                      Pod Running                           │
    │                                                              │
    │  ┌──────────────────────────────────────────────────────┐  │
    │  │  ┌─────────┐  ┌─────────┐  ┌─────────┐              │  │
    │  │  │ pause   │  │nginx    │  │  log    │              │  │
    │  │  │容器     │  │容器     │  │collector│              │  │
    │  │  │(根容器) │←→│(业务)   │←→│(Sidecar)│              │  │
    │  │  └─────────┘  └─────────┘  └─────────┘              │  │
    │  │         ↓                                              │  │
    │  │  [共享网络命名空间 - localhost 互通]                   │  │
    │  └──────────────────────────────────────────────────────┘  │
    │                                                              │
    │  ┌──────────────────────────────────────────────────────┐  │
    │  │  ┌─────────────────────────────────────────────┐     │  │
    │  │  │           网络命名空间 (netns)              │     │  │
    │  │  │  • eth0@ifXX (虚拟网卡)                    │     │  │
    │  │  │  • IP: 10.244.1.5                         │     │  │
    │  │  │  • Port: 80, 8080                          │     │  │
    │  │  └─────────────────────────────────────────────┘     │  │
    │  └──────────────────────────────────────────────────────┘  │
    └────────────────────────────────────────────────────────────┘
         ↓
    7. 状态上报
         ↓
    ┌────────────────────────────────────────────────────────────┐
    │                    kube-apiserver                           │
    │                                                              │
    │  kubelet → 上报 Pod 状态 (status: Running)                 │
    │  Endpoint Controller → 更新 Service Endpoints               │
    │  状态持久化到 etcd                                           │
    └────────────────────────────────────────────────────────────┘
```

#### 详细步骤说明

**Step 1: 用户提交请求**

```bash
# 方式一：通过 kubectl
kubectl apply -f pod.yaml

# 方式二：直接调用 API
curl -X POST https://kubernetes/api/v1/namespaces/default/pods
```

**Step 2: kube-apiserver 处理**

```
请求流程：
1. Authentication（认证）
   - 验证用户身份（证书/Token/Config）
   
2. Authorization（授权）
   - RBAC 检查用户权限
   
3. Admission Control（准入控制）
   - LimitRanger：检查资源限制
   - ResourceQuota：检查配额
   - DefaultStorageClass：设置默认存储类
   - PodSecurityPolicy：安全策略检查
   
4. Validation（数据验证）
   - Schema 验证
   
5. 持久化到 etcd
   - 创建 Pod 对象，status.phase = Pending
```

**Step 3: 调度器调度**

```go
// 调度决策伪代码
func SchedulePod(pod *v1.Pod, nodes []*v1.Node) *v1.Node {
    // 1. 预选：过滤不符合条件的节点
    eligibleNodes := filterNodes(nodes, pod)
    
    // 2. 优先级：计算每个节点的得分
    scoredNodes := scoreNodes(eligibleNodes, pod)
    
    // 3. 选择：返回得分最高的节点
    return selectTopNode(scoredNodes)
}
```

**Step 4: kubelet 创建容器**

```go
// kubelet 创建 Pod 的简化流程
func (kb *Kubelet) syncPod(pod *v1.Pod) {
    // 1. 创建 Pod 沙盒（Pause 容器）
    sandboxConfig := &PodSandboxConfig{}
    sandbox, err := kb.runtimeService.RunPodSandbox(sandboxConfig)
    
    // 2. 拉取镜像
    for _, container := range pod.Spec.Containers {
        kb.pullImage(container.Image)
    }
    
    // 3. 创建容器配置
    containerConfig := &ContainerConfig{
        Image: container.Image,
        Command: container.Command,
        Env: container.Env,
    }
    
    // 4. 启动容器（加入沙盒的网络和 IPC 命名空间）
    containerId, err := kb.runtimeService.CreateContainer(
        sandbox, containerConfig, pod.Spec
    )
    
    // 5. 启动容器进程
    kb.runtimeService.StartContainer(containerId)
    
    // 6. 执行 postStart 钩子
    kb.execPostStartHook(container)
}
```

---

### 调度机制详解

#### 调度框架

Kubernetes 调度器采用插件化架构，支持自定义调度策略：

```
┌─────────────────────────────────────────────────────────────────┐
│                     kube-scheduler                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐    ┌─────────┐      │
│  │ Queue   │───→│ Filter  │───→│ Score   │───→│ Bind    │      │
│  │ Sort    │    │         │    │         │    │         │      │
│  └─────────┘    └─────────┘    └─────────┘    └─────────┘      │
│                                                                  │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐                     │
│  │ PreFilter│   │ PostFilter│   │ Reserve │                     │
│  └─────────┘    └─────────┘    └─────────┘                     │
│                                                                  │
│  ┌─────────┐    ┌─────────┐    ┌─────────┐                     │
│  │ Permit  │    │ PreBind │    │ PostBind│                     │
│  └─────────┘    └─────────┘    └─────────┘                     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

#### 常用调度策略

**1. 节点亲和性（Node Affinity）**

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: with-node-affinity
spec:
  affinity:
    nodeAffinity:
      # 必须满足的条件
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
        - matchExpressions:
          - key: topology.kubernetes.io/zone
            operator: In
            values:
            - zone-a
            - zone-b
      # 优先满足的条件
      preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 1
        preference:
          matchExpressions:
          - key: disktype
            operator: In
            values:
            - ssd
```

**2. Pod 亲和性与反亲和性**

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: with-pod-affinity
spec:
  affinity:
    # Pod 反亲和性：不与现有 Web 服务器部署在同一节点
    podAntiAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchExpressions:
          - key: app
            operator: In
            values:
            - web-server
        topologyKey: kubernetes.io/hostname
    containers:
    - name: app-cache
      image: redis
```

**3. 污点与容忍（Taints & Tolerations）**

```
污点 (Taint)：节点的"排斥"属性
容忍 (Toleration)：Pod 的"愿意接受"属性

关系：只有 Pod 的容忍匹配节点的污点，Pod 才能调度到该节点

污点效果 (Effect)：
├── NoSchedule      - 不会调度新的 Pod（不影响已有的）
├── PreferNoSchedule - 尽量不调度（软限制）
└── NoExecute       - 不会调度，并且会驱逐已有的 Pod
```

```yaml
# 节点设置污点
kubectl taint nodes node1 key=value:NoSchedule

# 节点设置污点（防止非 Web 应用调度）
kubectl taint nodes node1 app=frontend:NoExecute

# Pod 添加容忍
apiVersion: v1
kind: Pod
spec:
  tolerations:
  # 容忍所有污点
  - operator: Exists
  
  # 容忍特定污点
  - key: "app"
    operator: "Equal"
    value: "frontend"
    effect: "NoExecute"
    tolerationSeconds: 3600  # 1小时后驱逐
```

**4. 优先级与抢占（Priority & Preemption）**

```yaml
# 定义优先级类
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 100000
globalDefault: false
description: "高优先级，用于关键业务"

---
# Pod 使用优先级
apiVersion: v1
kind: Pod
spec:
  priorityClassName: high-priority
  containers:
  - name: critical-app
    image: nginx
```

**5. 资源请求与限制**

```yaml
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: app
    resources:
      requests:        # 请求资源（调度依据）
        memory: "64Mi"
        cpu: "250m"
      limits:          # 限制资源（硬限制）
        memory: "128Mi"
        cpu: "500m"
```

---

### 核心概念补充

#### Namespace（命名空间）

**作用**：
- 资源隔离和分组
- 资源配额管理
- 访问权限控制

**系统命名空间**：

| 命名空间 | 作用 |
|----------|------|
| default | 默认命名空间，用户资源 |
| kube-system | 系统组件（DNS、Dashboard等） |
| kube-public | 公共资源 |
| kube-node-lease | 节点心跳 |

```bash
# 创建命名空间
kubectl create namespace my-namespace

# 在指定命名空间操作
kubectl get pods -n my-namespace

# 设置默认命名空间
kubectl config set-context --current --namespace=my-namespace
```

#### ResourceQuota（资源配额）

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: my-quota
spec:
  hard:
    requests.cpu: "4"
    requests.memory: 8Gi
    limits.cpu: "8"
    limits.memory: 16Gi
    pods: "20"
    services: "10"
```

#### LimitRange（资源限制）

```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: my-limits
spec:
  limits:
  - max:
      cpu: "2"
      memory: 1Gi
    min:
      cpu: "100m"
      memory: 64Mi
    default:
      cpu: "200m"
      memory: 256Mi
    defaultRequest:
      cpu: "100m"
      memory: 128Mi
    type: Container
```

#### ServiceAccount

**概念**：
- Pod 访问 kube-apiserver 的身份凭证
- 每个 Pod 都有关联的 ServiceAccount
- 默认使用 default ServiceAccount

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-app-sa
secrets:
- name: my-app-token-xxxxx

---
# Pod 使用 ServiceAccount
apiVersion: v1
kind: Pod
spec:
  serviceAccountName: my-app-sa
  containers:
  - name: app
    image: my-app
```

#### RBAC（基于角色的访问控制）

RBAC 是 Kubernetes 中最核心的权限控制机制，通过角色（Role/ClusterRole）和角色绑定（RoleBinding/ClusterRoleBinding）来控制用户或 ServiceAccount 对集群资源的访问权限。

##### RBAC 核心概念

```
┌─────────────────────────────────────────────────────────────────────┐
│                        RBAC 权限模型                                  │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────┐         ┌─────────────┐         ┌─────────────┐  │
│  │   Subject    │ ──────→ │  RoleBinding │ ←────── │    Role     │  │
│  │  (主体)      │         │  (角色绑定)   │         │  (角色)      │  │
│  └─────────────┘         └─────────────┘         └─────────────┘  │
│         ↑                                                   ↓        │
│         │                                                   │        │
│  ┌──────┴──────┐                                    ┌───────┴────┐  │
│  │ • User     │                                    │   rules    │  │
│  │ • Group    │                                    │  (规则)    │  │
│  │ • SA       │                                    │           │  │
│  └─────────────┘                                    │ • apiGroups│  │
│                                                    │ • resources│  │
│                                                    │ • verbs    │  │
│                                                    └───────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

**四种资源类型**：

| 资源类型 | 作用范围 | 适用场景 |
|----------|----------|----------|
| Role | 单个命名空间 | 限制用户只能操作特定命名空间的资源 |
| RoleBinding | 单个命名空间 | 绑定同一命名空间内的权限 |
| ClusterRole | 整个集群 | 集群级别资源、跨命名空间资源、非资源类型 URL |
| ClusterRoleBinding | 整个集群 | 批量授权集群管理员、节点、API 访问等 |

**支持的 verbs（操作类型）**：

| Verb | 含义 | 对应 HTTP 方法 |
|------|------|---------------|
| get | 获取单个资源 | GET |
| list | 列出资源列表 | GET |
| watch | 监听资源变化 | GET (WebSocket) |
| create | 创建资源 | POST |
| update | 更新资源 | PUT |
| patch | 部分更新资源 | PATCH |
| delete | 删除资源 | DELETE |
| deletecollection | 批量删除 | DELETE |
| use | 使用 Pod 安全策略（已废弃） | - |

##### Role 与 ClusterRole 详解

```yaml
# Role 示例：只读权限（命名空间内）
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: production
  name: pod-reader
rules:
# 读取 pods
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list", "watch"]
# 读取 pod 日志
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get", "list"]
# 读取 deployments
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "watch"]
```

```yaml
# ClusterRole 示例：集群管理员
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: cluster-admin-viewer
rules:
# 集群级别资源
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["persistentvolumes"]
  verbs: ["get", "list", "watch"]
# 跨命名空间的 pods
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list", "watch"]
# 非资源类型 URL
- nonResourceURLs: ["/api", "/api/*", "/healthz", "/version"]
  verbs: ["get"]
# 允许使用特定子资源
- apiGroups: [""]
  resources: ["pods/status"]
  verbs: ["get"]
# 使用 pod exec、log 等
- apiGroups: [""]
  resources: ["pods/exec", "pods/attach", "pods/portforward"]
  verbs: ["create"]
```

```yaml
# ClusterRole 示例：授予只能读取特定命名空间的权限
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: read-pods-all-namespaces
rules:
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list", "watch"]
```

##### RoleBinding 与 ClusterRoleBinding 详解

```yaml
# RoleBinding：绑定用户到 Role
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: development  # 绑定到此命名空间
subjects:  # 被授权的主体
- kind: User
  name: alice
  apiGroup: rbac.authorization.k8s.io
- kind: Group
  name: developers
  apiGroup: rbac.authorization.k8s.io
roleRef:  # 引用的角色
  kind: Role
  name: developer-role
  apiGroup: rbac.authorization.k8s.io
```

```yaml
# RoleBinding：直接授予权限（不引用 Role）
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: direct-permission
  namespace: default
subjects:
- kind: ServiceAccount
  name: my-app-sa
  namespace: default
roleRef:
  kind: ClusterRole
  name: view  # 引用 ClusterRole，直接授予查看权限
  apiGroup: rbac.authorization.k8s.io
```

```yaml
# ClusterRoleBinding：授予用户集群级别权限
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: ops-cluster-binding
subjects:
# 多个主体
- kind: User
  name: bob
  apiGroup: rbac.authorization.k8s.io
- kind: Group
  name: operations-team
  apiGroup: rbac.authorization.k8s.io
- kind: ServiceAccount
  name: monitoring-sa
  namespace: monitoring
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
```

##### Subject 主体类型详解

```yaml
subjects:
# 1. User（用户）- 外部用户，通过证书或 OIDC 认证
- kind: User
  name: "admin@example.com"
  apiGroup: rbac.authorization.k8s.io

# 2. Group（用户组）- 多个用户的集合
- kind: Group
  name: "developers"
  apiGroup: rbac.authorization.k8s.io
# 内置组：
# • system:masters - 超级管理员
# • system:authenticated - 所有认证用户
# • system:unauthenticated - 所有未认证用户
# • system:serviceaccounts:<namespace> - 某命名空间的所有 SA

# 3. ServiceAccount（服务账户）- Pod 访问 API 的身份
- kind: ServiceAccount
  name: my-app-sa
  namespace: production
```

##### 常用内置 ClusterRole

Kubernetes 提供了一组预定义的 ClusterRole：

| ClusterRole | 说明 |
|-------------|------|
| `cluster-admin` | 超级管理员，拥有所有权限 |
| `admin` | 命名空间管理员，拥有命名空间内所有权限 |
| `edit` | 命名空间编辑者，可修改命名空间内资源 |
| `view` | 命名空间查看者，仅读取权限 |

```bash
# 查看内置 ClusterRole
kubectl get clusterroles

# 查看 cluster-admin 的权限
kubectl describe clusterrole cluster-admin

# 查看 edit 的权限
kubectl describe clusterrole edit
```

##### 业务场景实战

**场景 1：开发人员只能操作特定命名空间**

```yaml
# 1. 创建命名空间
apiVersion: v1
kind: Namespace
metadata:
  name: dev-team-a

---
# 2. 创建开发人员角色（允许 CRUD）
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: dev-role
  namespace: dev-team-a
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "secrets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]

---
# 3. 绑定角色
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: dev-binding
  namespace: dev-team-a
subjects:
- kind: User
  name: developer-a
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: dev-role
  apiGroup: rbac.authorization.k8s.io
```

**场景 2：CI/CD 机器人需要部署权限**

```yaml
# 1. 创建 CI/CD 专用的 ServiceAccount
apiVersion: v1
kind: ServiceAccount
metadata:
  name: cicd-robot
  namespace: production

---
# 2. 创建部署角色
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: cicd-deploy-role
  namespace: production
rules:
# 允许部署应用
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "watch", "update", "patch"]
# 允许滚动更新
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
# 允许查看和创建事件
- apiGroups: [""]
  resources: ["events"]
  verbs: ["get", "list", "watch", "create"]

---
# 3. 绑定到 CI/CD 账号
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: cicd-binding
  namespace: production
subjects:
- kind: ServiceAccount
  name: cicd-robot
  namespace: production
roleRef:
  kind: Role
  name: cicd-deploy-role
  apiGroup: rbac.authorization.k8s.io
```

**场景 3：监控组件需要读取集群指标**

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: monitoring-reader
rules:
# 读取节点指标
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["get", "list"]
- apiGroups: [""]
  resources: ["nodes/metrics"]
  verbs: ["get", "list"]
# 读取 Pod 指标
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "list"]
# 读取 HPA 状态
- apiGroups: ["autoscaling"]
  resources: ["horizontalpodautoscalers"]
  verbs: ["get", "list", "watch"]
# 读取 PV/PVC
- apiGroups: [""]
  resources: ["persistentvolumes", "persistentvolumeclaims"]
  verbs: ["get", "list"]

---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: monitoring-reader-binding
subjects:
- kind: ServiceAccount
  name: prometheus
  namespace: monitoring
roleRef:
  kind: ClusterRole
  name: monitoring-reader
  apiGroup: rbac.authorization.k8s.io
```

**场景 4：运维团队需要管理所有命名空间**

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: ops-manager
rules:
# 管理所有命名空间
- apiGroups: [""]
  resources: ["namespaces"]
  verbs: ["get", "list", "watch"]
# 管理命名空间内资源
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["*"]
# 非资源 URL
- nonResourceURLs: ["/healthz", "/version"]
  verbs: ["get"]

---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: ops-team-binding
subjects:
- kind: Group
  name: operations
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: ops-manager
  apiGroup: rbac.authorization.k8s.io
```

**场景 5：授予特定资源类型的权限**

```yaml
# 允许查看和修改所有命名空间的 Ingress
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: ingress-manager
rules:
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses/status"]
  verbs: ["get", "update", "patch"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingressclasses"]
  verbs: ["get", "list", "watch"]

---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: ingress-admin-binding
subjects:
- kind: User
  name: devops@example.com
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: ingress-manager
  apiGroup: rbac.authorization.k8s.io
```

##### RBAC 调试与排查

```bash
# 1. 查看用户权限
kubectl auth can-i --list --as=alice
kubectl auth can-i get pods --as=alice
kubectl auth can-i create pods --as=alice -n production

# 2. 查看 ServiceAccount 的权限
kubectl auth can-i --list --as=system:serviceaccount:production:cicd-robot

# 3. 查看角色绑定的详细信息
kubectl get rolebinding -A -o wide
kubectl describe rolebinding <name> -n <namespace>

# 4. 查看 ClusterRoleBinding
kubectl get clusterrolebinding -A
kubectl describe clusterrolebinding <name>

# 5. 检查缺少的权限
kubectl auth can-i get pods --as=alice -n production
# 输出：no - RBAC denied

# 6. 查看谁有权限访问某个资源
kubectl auth can-i get pods --as=system:anonymous
```

##### 常见问题

**Q：Role 和 ClusterRole 有什么区别？**
- Role 限制在单个命名空间内
- ClusterRole 可作用于整个集群，或跨命名空间的资源

**Q：如何限制 ServiceAccount 只能访问特定 API？**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: restricted-sa
  namespace: app

---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: api-access
  namespace: app
rules:
# 只能访问特定的 API 路径
- nonResourceURLs: ["/api/v1/namespaces/app/pods"]
  verbs: ["get", "list", "watch"]
```

**Q：如何批量给组内用户授权？**
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: team-leads-binding
subjects:
- kind: Group
  name: team-leads  # 一次授权给整个组
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: admin
  apiGroup: rbac.authorization.k8s.io
```

---

#### PodDisruptionBudget（Pod 中断预算）

PodDisruptionBudget（PDB）用于限制同时自愿中断的 Pod 数量，保证业务高可用。

**业务场景**：
- 升级应用时，不想同时重启太多 Pod
- 节点维护期间，限制 Pod 被驱逐的数量

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: web-pdb
spec:
  # 最小可用数量（与 maxUnavailable 二选一）
  minAvailable: 2
  # 或最大不可用数量
  # maxUnavailable: 1
  
  # 选择器，指定哪些 Pod 受保护
  selector:
    matchLabels:
      app: web-server
```

**三种可用性策略**：

| 策略 | 示例 | 说明 |
|------|------|------|
| `minAvailable` | `minAvailable: 2` | 至少保持 2 个 Pod 可用 |
| `maxUnavailable` | `maxUnavailable: 1` | 最多有 1 个 Pod 不可用 |
| `maxUnavailable: 50%` | 百分比形式 | 最多 50% 的 Pod 不可用 |

**使用示例**：

```yaml
# 场景：数据库主从，确保至少有 1 个从库可用
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: mysql-pdb
spec:
  minAvailable: 1
  selector:
    matchLabels:
      app: mysql
      role: replica

---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  serviceName: mysql
  replicas: 3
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
      # 标记角色
      initContainers:
      - name: init
        command:
        - bash
        - -c
        - |
          if [ $HOSTNAME == "mysql-0" ]; then
            kubectl label pod $HOSTNAME role=master
          else
            kubectl label pod $HOSTNAME role=replica
          fi
```

**kubectl 运维命令**：

```bash
# 查看 PDB 状态
kubectl get pdb

# 描述 PDB
kubectl describe pdb web-pdb

# 模拟驱逐测试
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data

# 查看允许的驱逐数量
kubectl get pdb -o jsonpath='{range .items[*]}{.metadata.name}: {.status.disruptionsAllowed}{"\n"}{end}'
```

---

#### Eviction（驱逐）与节点维护

**自愿驱逐 vs 非自愿驱逐**：

| 类型 | 说明 | 示例 |
|------|------|------|
| **自愿驱逐** | 可控的、主动的行为 | kubectl drain、PDB 控制 |
| **非自愿驱逐** | 不可控、被动的行为 | 节点宕机、资源不足 |

**kubectl drain 命令详解**：

```bash
# 基础用法：安全驱逐节点上的 Pod
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data --force

# 参数说明：
# --ignore-daemonsets    忽略 DaemonSet Pod（它们会自动在其他节点创建）
# --delete-emptydir-data 删除使用 emptyDir 的 Pod
# --force                强制删除不受 ReplicationController 管理的 Pod
# --grace-period         优雅终止时间（秒）
# --timeout              等待 Pod 终止的超时时间
# --disable-eviction     使用 delete 替代 evict（API 级别）
```

**节点维护流程**：

```bash
# 1. 查看节点状态
kubectl get nodes

# 2. 查看节点上的 Pod
kubectl get pods -o wide | grep <node-name>

# 3. 设置节点为不可调度（可选，drain 已自动处理）
kubectl cordon <node-name>

# 4. 驱逐 Pod
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data

# 5. 执行维护操作
# ... 升级内核、安装驱动等 ...

# 6. 维护完成后，重新上线节点
kubectl uncordon <node-name>

# 7. 验证 Pod 重新分布
kubectl get pods -o wide | grep <node-name>
```

**直接使用 Eviction API**：

```bash
# 直接驱逐单个 Pod
kubectl evict pod <pod-name> --namespace=<namespace>

# 带条件驱逐（内存不足时）
kubectl evict pod <pod-name> \
  --grace-period=30 \
  --ignore-all-terminal-pods \
  -l app=my-app
```

---

#### 认证与授权完整流程

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Kubernetes 访问控制流程                           │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌──────────┐     ┌──────────────┐     ┌──────────────┐          │
│  │  Request  │ ──→ │   API Server  │ ──→ │     etcd     │          │
│  └──────────┘     └──────────────┘     └──────────────┘          │
│       ↑                  ↓                                       │
│       │            ┌──────────────┐                              │
│       │            │ Authentication│ ←─ 第一步：认证              │
│       │            │  (身份验证)    │                              │
│       │            └──────────────┘                              │
│       │                  ↓                                       │
│       │            ┌──────────────┐                              │
│       │            │ Authorization │ ←─ 第二步：授权              │
│       │            │  (权限检查)    │                              │
│       │            └──────────────┘                              │
│       │                  ↓                                       │
│       │            ┌──────────────┐                              │
│       │            │   Admission   │ ←─ 第三步：准入控制           │
│       │            │   Controllers │                              │
│       │            └──────────────┘                              │
│       │                  ↓                                       │
│       │            ┌──────────────┐                              │
│       │            │   Validation  │ ←─ 第四步：数据校验           │
│       │            └──────────────┘                              │
│       │                  ↓                                       │
│       │            ┌──────────────┐                              │
│       │            │    Persist   │ ←─ 第五步：持久化             │
│       └─────────── │     to etcd   │                              │
│                     └──────────────┘                              │
└─────────────────────────────────────────────────────────────────────┘
```

**认证方式**：

| 认证方式 | 说明 | 使用场景 |
|----------|------|----------|
| X.509 证书 | CN 字段为用户名，O 字段为组 | 管理员、用户 |
| Bearer Token | 静态 Token 或 ServiceAccount Token | ServiceAccount、静态 Token 用户 |
| OIDC | 外部身份提供商 | SSO 单点登录 |
| Webhook | 第三方认证服务 | 企业身份集成 |

**用户类型**：

| 类型 | 说明 | 示例 |
|------|------|------|
| 普通用户 | 人类用户，不存在于 K8s API | 管理员、开发人员 |
| ServiceAccount | Pod 访问 API 的身份 | 应用、CI/CD 机器人 |
| 内置用户 | 系统组件 | kubelet、kube-proxy、scheduler |

```yaml
# 查看 ServiceAccount 的 Token（用于 API 访问）
apiVersion: v1
kind: Secret
metadata:
  name: my-sa-token
  annotations:
    kubernetes.io/service-account.name: my-app-sa
type: kubernetes.io/service-account-token
```

---

#### 污点（Taints）与容忍（Tolerations）业务场景

**常见业务场景**：

**场景 1：专用 GPU 节点**

```bash
# 1. 给 GPU 节点打污点
kubectl taint nodes gpu-node-1 gpu=true:NoSchedule

# 2. 只有需要 GPU 的 Pod 才能调度
apiVersion: v1
kind: Pod
spec:
  nodeSelector:
    nvidia.com/gpu: "true"
  tolerations:
  - key: "gpu"
    operator: "Exists"
    effect: "NoSchedule"
  containers:
  - name: ml-training
    image: pytorch-training:latest
    resources:
      limits:
        nvidia.com/gpu: 1
```

**场景 2：Master 节点隔离**

```bash
# 默认污点（Kubernetes 自动设置）
kubectl describe node master-node | grep Taints
# Output: node-role.kubernetes.io/master:NoSchedule
```

**场景 3：节点维护期间保留关键 Pod**

```yaml
# 给关键 Pod 打上容忍（即使节点被 drain 也不会驱逐）
apiVersion: v1
kind: Pod
spec:
  tolerations:
  - key: "node.kubernetes.io/not-ready"
    operator: "Exists"
    effect: "NoExecute"
    tolerationSeconds: 300  # 节点故障后 5 分钟才驱逐
  - key: "node.kubernetes.io/unreachable"
    operator: "Exists"
    effect: "NoExecute"
    tolerationSeconds: 300
```

**场景 4：临时容忍用于调试**

```yaml
# 临时禁用调度限制，允许 Pod 调度到任何节点
apiVersion: v1
kind: Pod
spec:
  tolerations:
  - operator: Exists  # 容忍所有污点
  nodeName: <debug-node>  # 指定节点
```

**场景 5：按节点标签选择性容忍**

```bash
# 节点有多个污点
kubectl taint nodes node1 environment=dev:NoSchedule
kubectl taint nodes node1 disk=ssd:NoSchedule
kubectl taint nodes node1 gpu=available:NoSchedule

# Pod 可以容忍任意一个或多个
apiVersion: v1
kind: Pod
spec:
  tolerations:
  - key: "disk"
    operator: "Equal"
    value: "ssd"
    effect: "NoSchedule"
  - key: "gpu"
    operator: "Exists"
    effect: "NoSchedule"
```

**污点管理命令**：

```bash
# 查看节点污点
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}: {.spec.taints}[{"end"}]'

# 添加污点
kubectl taint nodes <node> key=value:Effect

# 移除污点
kubectl taint nodes <node> key=value:Effect-
kubectl taint nodes <node> key:NoSchedule-  # 移除所有 NoSchedule 污点

# 查看容忍效果
kubectl taint nodes node1 | grep -v Unschedulable
```

---

#### ResourceQuota 与 LimitRange 业务场景

**ResourceQuota（资源配额）场景**：

```yaml
# 场景：限制 production 命名空间的资源使用
apiVersion: v1
kind: ResourceQuota
metadata:
  name: production-quota
spec:
  hard:
    # 计算资源
    requests.cpu: "20"
    requests.memory: 40Gi
    limits.cpu: "40"
    limits.memory: 80Gi
    # 对象数量
    pods: "100"
    services: "20"
    services.loadbalancers: "2"
    configmaps: "50"
    secrets: "50"
    persistentvolumeclaims: "20"
    # 存储资源
    requests.storage: 100Gi
    # 限定特定存储类
    gold.storageclass.storage.k8s.io/requests.storage: 50Gi
    silver.storageclass.storage.k8s.io/requests.storage: 100Gi
```

```yaml
# 场景：限制高优先级 Pod 的资源
apiVersion: v1
kind: ResourceQuota
metadata:
  name: high-priority-quota
spec:
  scopeSelector:
    matchExpressions:
    - operator: In
      scopeName: PriorityClass
      values: ["high-priority", "critical"]
  hard:
    pods: "50"
    requests.cpu: "10"
    requests.memory: 20Gi
```

**LimitRange（资源限制）场景**：

```yaml
# 场景：防止单个容器耗尽资源
apiVersion: v1
kind: LimitRange
metadata:
  name: default-limits
spec:
  limits:
  # 容器级别限制
  - type: Container
    default:
      cpu: "200m"
      memory: 256Mi
    defaultRequest:
      cpu: "100m"
      memory: 128Mi
    max:
      cpu: "2"
      memory: 1Gi
    min:
      cpu: "50m"
      memory: 64Mi
    maxLimitRequestRatio:
      cpu: "10"  # limits/requests 比例不超过 10
      memory: "4"
```

```yaml
# 场景：为不同类型的 Pod 设置不同限制
apiVersion: v1
kind: LimitRange
metadata:
  name: multi-tier-limits
spec:
  limits:
  # 前端服务限制
  - type: Pod
    max:
      cpu: "4"
      memory: 4Gi
    min:
      cpu: "100m"
      memory: 128Mi
  # PVC 限制
  - type: PersistentVolumeClaim
    max:
      storage: 100Gi
    min:
      storage: 1Gi
```

**查询配额使用情况**：

```bash
# 查看命名空间资源使用
kubectl describe resourcequota -n production

# 查看 LimitRange
kubectl describe limitrange -n production

# 计算剩余配额
kubectl get resourcequota -n production -o jsonpath='{.items[*].status}' | jq
```

---

### Ingress 与网络策略

#### Ingress（入口网关）

**概念**：
- HTTP/HTTPS 入口到集群内部服务的路由
- 提供 SSL 终止、基于域名的虚拟主机、负载均衡

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - host: app.example.com
    http:
      paths:
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: api-service
            port:
              number: 80
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web-service
            port:
              number: 80
  tls:
  - hosts:
    - app.example.com
    secretName: app-tls-secret
```

#### NetworkPolicy（网络策略）

**概念**：
- 声明式的 Pod 级别网络防火墙
- 控制 Pod 之间、Pod 与外部的网络流量

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: api-network-policy
spec:
  podSelector:
    matchLabels:
      app: api
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 8080
  egress:
  - to:
    - podSelector:
        matchLabels:
          app: database
    ports:
    - protocol: TCP
      port: 3306
```



### Kubernetes 主要功能

- **自我修复:**一旦 某个容器崩溃,自动启动一个新的容器
- **弹性收缩:**根据需要,自动对集群中正在进行的容器数量进行调整
- **服务发现:**服务恶意通过自动发现的形式找到它所依赖的服务
- **负载均衡:**如果一个服务启动了多个容器,能够自动实现负载均衡
- **版本回退:**新版本有问题,可以立即回退上一个版本
- **存储编排:**可以根据容器自身的需求自动创建存储卷



### Kubernetes 网络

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



#### 1. Pod 网络：共享网络命名空间

- **每个 Pod 有独立的网络命名空间**（包括 IP、端口、路由表等）。
- 同一 Pod 内的容器共享网络：
  - 容器之间通过 `localhost` 直接通信（如端口 80 访问 Nginx 容器）。
  - 示例：Pod 包含 A（Web 服务，端口 80）和 B（日志收集器，端口 9000），A 可通过 `http://localhost:9000` 访问 B。
- Pod 的 IP 地址：
  - 由所在 Node 的网络插件分配（如 Flannel、Calico），通常属于某个虚拟子网（如 10.244.0.0/16）。



#### 2. Node 网络：承载 Pod 的通信枢纽

- **Node 的物理 / 虚拟网卡**：连接到集群底层网络（如 VPC、数据中心网络）。
- 网络插件的核心作用：
  - 在 Node 上创建虚拟网络设备（如 VXLAN 隧道、IPIP 隧道），实现跨 Node 的 Pod 通信。
  - 示例：Node1 的 Pod A（IP 10.244.1.2）与 Node2 的 Pod B（IP 10.244.2.3）通信时，网络插件会将数据包封装在 Node1 和 Node2 的物理 IP 之间传输，解密后到达目标 Pod。



#### 3. 服务（Service）网络：虚拟 IP 与负载均衡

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



#### 4. 网络插件：实现跨 Node 通信

K8s 本身不提供网络实现，需依赖第三方插件，常见插件包括：

| 插件名称    | 核心机制                                                     | 特点                                                         |
| ----------- | ------------------------------------------------------------ | ------------------------------------------------------------ |
| **Flannel** | 通过 VXLAN 或 UDP 隧道封装 Pod 流量，实现跨 Node 通信。      | 简单轻量，适合中小型集群，性能中等。                         |
| **Calico**  | 基于 BGP 路由或 IPIP 隧道，结合网络策略（NetworkPolicy）实现细粒度流量控制。 | 支持三层路由和网络策略，适合对安全要求高的场景，性能较好。   |
| **Canal**   | Flannel（网络） + Calico（策略）的组合方案。                 | 兼顾网络连通性和安全策略，部署复杂度中等。                   |
| **Cilium**  | 基于 eBPF 技术，实现高性能网络和服务网格功能。               | 支持 Kubernetes 服务网格、负载均衡、可观测性，适合大规模集群。 |





### Kubernetes 集群安装部署

**==在每一台机器上执行==**

### 环境准备

#### 配置 A 记录

```bash
vim /etc/hosts
```

#### 配置 /etc/yum.repos.d/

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



#### 基础环境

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

#### 内核优化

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

#### 安装Docker-ce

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

#### 安装cri-docker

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



### Kubernetes 集群升级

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







## Kubernetes 节点管理

### 1. 查看当前节点

```bash
kubectl get nodes
```

```bash
kubectl describe nodes nodename
```

### 2. 驱逐节点 Pod

```bash
kubectl drain node1 --delete-local-data --foce --ignore-daemonsets
```

### 3. 删除这个 Node 节点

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









### Kubernetes 基础命令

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

### 资源管理核心命令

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
kubectl scale deployment nginx-deploy --re

plicas=5  # 扩展到 5 个副本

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





#### 创建 ConfigMap

**从文件创建**：

```bash
kubectl create configmap app-config --from-file=config.properties --from-file=env.yaml
```

**从字面值创建**：

```bash
kubectl create configmap app-config --from-literal=APP_ENV=prod --from-literal=DB_HOST=mysql
```



#### 创建 Secret（敏感数据）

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



#### 创建命名空间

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


### Crictl 容器运行时排障命令
`crictl` 是 Kubernetes 官方提供的 **CRI（容器运行时接口）命令行客户端**，用于在节点上直接与容器运行时（containerd/cri-o/cri-dockerd）交互，是节点级排障的核心工具：
- 当 `kubectl` 无法正常工作（如 API Server 异常、kubelet 故障）时，可直接在节点上排查容器/Pod 问题
- 相比 `docker` 命令，`crictl` 原生兼容 CRI 标准，不会出现 Docker 命令与 kubelet 状态不一致的问题
- 仅用于排障，不推荐作为日常容器管理工具（避免手动修改底层容器状态导致集群异常）

#### 基础配置
crictl 通过配置文件指定容器运行时 socket 路径，配置文件默认路径 `/etc/crictl.yaml`：
```yaml
# 使用cri-dockerd（Docker作为运行时，本集群使用的配置）
runtime-endpoint: unix:///var/run/cri-dockerd.sock
image-endpoint: unix:///var/run/cri-dockerd.sock
timeout: 10
debug: false
# 使用containerd作为运行时
# runtime-endpoint: unix:///run/containerd/containerd.sock
# image-endpoint: unix:///run/containerd/containerd.sock
```

#### 常用命令分类
##### 1. 基础信息命令
```bash
crictl version  # 查看crictl和容器运行时版本
crictl info     # 查看容器运行时详细状态（排查运行时故障首选）
```

##### 2. Pod 相关命令
```bash
crictl pods             # 列出当前节点所有运行中的Pod（等价于kubectl get pods在本节点的过滤结果）
crictl pods -a          # 列出所有Pod（包括已停止/退出的）
crictl pods --name <pod-name>  # 按名称过滤Pod
crictl pods --namespace <ns>   # 按命名空间过滤Pod
crictl inspectp <pod-id>       # 查看Pod的详细配置和状态（排查Pod沙箱创建失败首选）
crictl stopp <pod-id>          # 停止Pod沙箱
crictl rmp <pod-id>            # 删除Pod沙箱
```

##### 3. 容器相关命令
```bash
crictl ps               # 列出当前节点所有运行中的容器
crictl ps -a            # 列出所有容器（包括已退出/崩溃的，排查CrashLoopBackOff首选）
crictl ps -p <pod-id>   # 列出指定Pod下的所有容器
crictl inspect <container-id>  # 查看容器详细信息（启动命令、环境变量、挂载、退出码等）
crictl logs <container-id>     # 查看容器标准输出日志（等价于kubectl logs，但不需要经过API Server）
crictl logs -f <container-id>  # 实时跟踪容器日志
crictl logs --tail=100 <container-id>  # 查看最后100行日志
crictl exec -it <container-id> -- /bin/bash  # 进入容器终端（等价于kubectl exec）
crictl stats            # 查看所有容器的CPU/内存/磁盘资源使用情况
crictl stats <container-id>  # 查看指定容器资源使用
crictl start/stop/rm <container-id>  # 启动/停止/删除容器（排障时谨慎使用）
```

##### 4. 镜像相关命令
```bash
crictl images           # 列出节点本地所有镜像
crictl images | grep <image-name>  # 过滤指定镜像
crictl pull <image-name>:<tag>     # 手动拉取镜像（排查镜像拉取失败时测试用）
crictl rmi <image-id>   # 删除本地镜像
crictl inspecti <image-id>        # 查看镜像详细信息
```

#### Docker 命令对照表（快速迁移）
| Docker 命令          | crictl 命令                     | 作用说明                     |
|----------------------|---------------------------------|------------------------------|
| `docker ps`          | `crictl ps`                     | 查看运行中的容器             |
| `docker ps -a`       | `crictl ps -a`                  | 查看所有容器（含已退出）     |
| `docker images`      | `crictl images`                 | 查看本地镜像列表             |
| `docker pull`        | `crictl pull`                   | 拉取镜像                     |
| `docker rmi`         | `crictl rmi`                    | 删除镜像                     |
| `docker exec -it`    | `crictl exec -it`               | 进入容器终端                 |
| `docker logs`        | `crictl logs`                   | 查看容器日志                 |
| `docker logs -f`     | `crictl logs -f`                | 实时跟踪日志                 |
| `docker inspect`     | `crictl inspect`                | 查看容器详情                 |
| `docker stats`       | `crictl stats`                  | 查看容器资源使用             |
| `docker info`        | `crictl info`                   | 查看运行时信息               |
| ❌ 无对应命令         | `crictl pods`                   | 查看Pod沙箱列表（CRI特有）   |
| ❌ 无对应命令         | `crictl inspectp`               | 查看Pod沙箱详情（CRI特有）   |

#### 常见排障场景
1. **Pod 一直处于 ContainerCreating 状态**
   ```bash
   crictl pods --name <pod-name>  # 找到Pod的ID
   crictl inspectp <pod-id>       # 查看沙箱创建失败原因（通常是镜像拉取、CNI网络、存储挂载问题）
   ```

2. **Pod 处于 CrashLoopBackOff 状态**
   ```bash
   crictl ps -a | grep <pod-name> # 找到已退出的容器ID
   crictl logs <container-id>     # 查看容器退出前的日志
   crictl inspect <container-id> | grep exitCode -A 5  # 查看容器退出码和退出原因
   ```

3. **镜像拉取失败（ImagePullBackOff）**
   ```bash
   crictl pull <镜像地址>  # 手动在节点上拉取镜像，直接查看拉取报错（如认证失败、网络不通、镜像不存在）
   ```

4. **kubelet 启动异常，无法连接容器运行时**
   ```bash
   crictl info  # 直接测试crictl能否连接到容器运行时socket，如果报错说明运行时本身故障，而非kubelet问题
   ```

5. **节点磁盘满，清理无用镜像**
   ```bash
   crictl rmi --prune  # 清理节点上所有未被使用的镜像，快速释放磁盘空间
   ```

> 注意：`crictl` 不支持 `docker build`、`docker commit`、`docker compose` 等Docker特有功能，仅用于容器运行时的排障和基础管理。





## Kubernetes 资源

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

| 参数 | 默认值 | 说明 | 注意事项 |
|------|--------|------|----------|
| `initialDelaySeconds` | 0 | 容器启动后多久开始探测 | 必须大于应用启动时间 |
| `periodSeconds` | 10 | 探测频率 | 太频繁会增加负载，太稀疏可能延误故障发现 |
| `timeoutSeconds` | 1 | 单次探测超时时间 | 建议小于 `periodSeconds` |
| `successThreshold` | 1 | 连续成功多少次视为健康 | liveness 必须为 1 |
| `failureThreshold` | 3 | 连续失败多少次视为不健康 | liveness 默认 3，就绪默认 2 |

##### 三种探针详解

| 探针类型 | 作用 | 失败后果 | 适用场景 |
|----------|------|----------|----------|
| **Liveness Probe** | 检查容器是否存活 | kubelet 重启容器 | 应用僵死、死锁、OOM |
| **Readiness Probe** | 检查容器是否就绪 | 从 Service 移除，不接收流量 | 依赖外部资源、预热逻辑 |
| **Startup Probe** | 检查应用是否启动完成 | 在启动期间禁用其他探针 | 启动时间长的应用 |

##### 探针对 Pod 生命周期的影响

```
Pod 创建 → Startup Probe → Readiness Probe → Liveness Probe
Startup 失败 → 重启容器
Readiness 失败 → Pod NotReady，从 Service 移除
Liveness 失败 → 重启容器
```

##### 业务场景实战

**场景 1：Java Spring Boot 应用**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: spring-boot-app
spec:
  template:
    spec:
      containers:
      - name: app
        image: spring-boot:3.0
        ports:
        - containerPort: 8080
        livenessProbe:
          httpGet:
            path: /actuator/health/liveness
            port: 8080
          initialDelaySeconds: 60
          periodSeconds: 10
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /actuator/health/readiness
            port: 8080
          initialDelaySeconds: 30
          periodSeconds: 5
          failureThreshold: 2
```

**场景 2：数据库主从切换**

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  template:
    spec:
      containers:
      - name: mysql
        image: mysql:8.0
        startupProbe:
          exec:
            command:
            - sh
            - -c
            - mysqladmin ping -h localhost -u root -p${MYSQL_ROOT_PASSWORD} --silent
          failureThreshold: 30
          periodSeconds: 10
        readinessProbe:
          exec:
            command:
            - sh
            - -c
            - mysql -u root -p${MYSQL_ROOT_PASSWORD} -e "SHOW SLAVE STATUS\G" | grep -c "Yes"
          initialDelaySeconds: 30
          periodSeconds: 10
          failureThreshold: 5
```

**场景 3：Node.js 微服务（启动时间不确定）**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nodejs-service
spec:
  template:
    spec:
      containers:
      - name: nodejs
        image: nodejs-service:v2
        ports:
        - containerPort: 3000
        startupProbe:
          httpGet:
            path: /health/startup
            port: 3000
          failureThreshold: 60
          periodSeconds: 5
        livenessProbe:
          httpGet:
            path: /health/live
            port: 3000
          initialDelaySeconds: 10
          periodSeconds: 15
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /health/ready
            port: 3000
          initialDelaySeconds: 5
          periodSeconds: 10
          failureThreshold: 3
```

**场景 4：前端 Nginx 应用**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-frontend
spec:
  template:
    spec:
      containers:
      - name: nginx
        image: nginx:alpine
        ports:
        - containerPort: 80
        livenessProbe:
          httpGet:
            path: /healthz
            port: 80
          initialDelaySeconds: 10
          periodSeconds: 10
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /ready.html
            port: 80
          initialDelaySeconds: 5
          periodSeconds: 5
          failureThreshold: 2
```

**场景 5：Python Flask 应用**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: flask-api
spec:
  template:
    spec:
      containers:
      - name: flask
        image: flask-api:v1
        ports:
        - containerPort: 5000
        livenessProbe:
          httpGet:
            path: /health
            port: 5000
          initialDelaySeconds: 15
          periodSeconds: 10
          failureThreshold: 3
        readinessProbe:
          exec:
            command:
            - python
            - -c
            - |
              import sys
              try:
                  import sqlite3
                  conn = sqlite3.connect('/data/app.db')
                  conn.close()
                  sys.exit(0)
              except Exception:
                  sys.exit(1)
          initialDelaySeconds: 10
          periodSeconds: 5
          failureThreshold: 3
```

##### 探针端点设计示例

```javascript
// Node.js/Express 健康检查端点设计

app.get('/health/live', (req, res) => {
  res.json({ status: 'ok', timestamp: Date.now() });
});

app.get('/health/ready', async (req, res) => {
  try {
    await db.query('SELECT 1');
    await redis.ping();
    res.json({ status: 'ready', dependencies: 'ok' });
  } catch (error) {
    res.status(503).json({ status: 'not_ready', error: error.message });
  }
});

app.get('/health/startup', (req, res) => {
  if (global.appInitialized) {
    res.json({ status: 'ok' });
  } else {
    res.status(503).json({ status: 'starting' });
  }
});
```

##### 最佳实践

**就绪探针 vs 存活探针的选择**

| 场景 | 存活探针 | 就绪探针 | 说明 |
|------|----------|----------|------|
| 应用僵死 | 是 | 否 | 进程还在但无法响应，用存活探针重启 |
| 启动中 | 否 | 是 | 用就绪探针暂时移除，待启动完成后再加入 |
| 依赖数据库不可用 | 否 | 是 | 数据库断开时不应接收请求，用就绪探针 |
| 内存泄漏 | 是 | 否 | 存活探针检测，触发重启 |
| 外部服务不可用 | 否 | 是 | 移除流量但保留 Pod |

**常见错误：initialDelaySeconds 设置过短**

问题：应用启动需要 30 秒，但 initialDelaySeconds 设置为 10，结果存活探针在应用未就绪时就开始探测，立即失败并重启。

正确做法：了解应用的平均启动时间，使用 startupProbe 替代 long initialDelaySeconds。

##### 探针问题排查

```bash
# 1. 查看 Pod 事件中的探针失败原因
kubectl describe pod <pod-name>

# 2. 直接测试探针端点
kubectl exec -it <pod-name> -- curl http://localhost:8080/healthz
kubectl exec -it <pod-name> -- nc -zv localhost 8080

# 3. 查看容器日志
kubectl logs <pod-name> --previous

# 4. 查看 kubelet 日志
journalctl -u kubelet -f | grep probe
```

##### 常见探针错误

| 错误 | 原因 | 解决方案 |
|------|------|----------|
| `Connection refused` | 应用未启动或端口错误 | 增加 `initialDelaySeconds`，检查端口 |
| `Connection timeout` | 探针超时或应用响应慢 | 增加 `timeoutSeconds`，优化应用 |
| `HTTP 503` | 应用就绪检查失败 | 检查依赖服务，增加 `failureThreshold` |
| `HTTP 404` | 探针路径不存在 | 检查 `/healthz`、`/ready` 等端点 |
| `Container is not running` | 容器已退出 | 查看日志，检查应用启动命令 |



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

#### filebeat使用案例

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

#### 资源监控告警（每 15 分钟检查节点负载）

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



restartPolicy: Never
```


## 扩缩容（Autoscaling）

Kubernetes 提供多层次的扩缩容机制，从 Pod 到 Node，再到集群整体。

### 扩缩容的三种类型

| 类型 | 作用对象 | 说明 |
|------|---------|------|
| **HPA** | Pod 副本数 | Horizontal Pod Autoscaler，水平扩缩容 |
| **VPA** | Pod 资源（CPU/内存） | Vertical Pod Autoscaler，垂直扩缩容 |
| **CA** | Node 数量 | Cluster Autoscaler，集群节点扩缩容 |

### 一、HPA（Horizontal Pod Autoscaler）水平 Pod 自动扩缩

HPA 是最常用的扩缩容方式，基于 CPU、内存或自定义指标，自动调整 Deployment / StatefulSet / ReplicaSet 的 Pod 副本数。

#### 1. HPA 工作原理

```
┌────────────┐    查询指标    ┌─────────────────┐
│  Metrics   │◄──────────────│  Metrics Server │
│  Adapter   │               │  / Prometheus   │
└────────────┘               └────────┬────────┘
       │                              │
       │  指标值                       │
       ▼                              │
┌──────────────────────────────┐      │
│   HPA Controller              │──────┘
│  - 每 15s 检查一次            │
│  - 计算目标副本数             │
│  - 更新 Deployment replicas   │
└──────────────┬────────────────┘
               │
               ▼
       ┌───────────────┐
       │  Deployment   │
       │  replicas: N  │
       └───────────────┘
```

#### 2. 前置条件：安装 Metrics Server

HPA 默认从 Metrics Server 获取 CPU/内存数据：

```bash
# 下载 metrics-server 组件
wget https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# 修改 components.yaml，添加 --kubelet-insecure-tls 参数
# 在 spec.template.spec.containers.args 中增加：
# - --kubelet-insecure-tls

# 部署
kubectl apply -f components.yaml

# 验证
kubectl top node
kubectl top pod
```

#### 3. 基于 CPU 利用率的 HPA（最常用）

```yaml
apiVersion: autoscaling/v2  # 推荐使用 v2，支持自定义指标
kind: HorizontalPodAutoscaler
metadata:
  name: nginx-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: nginx-deployment
  minReplicas: 2      # 最小副本数
  maxReplicas: 10     # 最大副本数
  metrics:
  - type: Resource    # 基于资源指标
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50  # CPU 平均使用率超过 50% 时扩容
```

#### 4. 基于内存利用率的 HPA

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: web
  minReplicas: 2
  maxReplicas: 8
  metrics:
  - type: Resource
    resource:
      name: memory
      target:
        type: AverageValue
        averageValue: 500Mi  # 平均内存使用超过 500Mi 时扩容
```

#### 5. 多指标同时监控

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web-multi-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: web
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
  # 取所有指标计算结果的最大值作为最终副本数
```

#### 6. 基于自定义指标（如 QPS、请求数）

需要先部署 Prometheus + Prometheus Adapter：

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-service
  minReplicas: 3
  maxReplicas: 20
  metrics:
  - type: Pods              # 基于 Pod 维度的指标
    pods:
      metric:
        name: http_requests_per_second  # 来自 Prometheus 的指标名
      target:
        type: AverageValue
        averageValue: "1000"  # 单 Pod 平均 QPS 超过 1000 扩容
```

#### 7. HPA 常用命令

```bash
# 创建 HPA（命令行方式）
kubectl autoscale deployment nginx --cpu-percent=50 --min=2 --max=10

# 查看 HPA 列表
kubectl get hpa
# 或
kubectl get horizontalpodautoscaler

# 查看 HPA 详细信息（包括指标和事件）
kubectl describe hpa nginx-hpa

# 查看实时指标值
kubectl get hpa nginx-hpa -o yaml

# 删除 HPA
kubectl delete hpa nginx-hpa
```

#### 8. HPA 算法公式

```
期望副本数 = ceil[ 当前副本数 × (当前指标值 / 目标指标值) ]

例：
  当前 replicas = 4
  当前 CPU 利用率 = 80%
  目标 CPU 利用率 = 50%
  期望 = ceil(4 × 80/50) = ceil(6.4) = 7 个 Pod
```

#### 9. HPA 调优参数

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: nginx-hpa
spec:
  behavior:
    scaleDown:           # 缩容策略
      stabilizationWindowSeconds: 300   # 缩容冷却时间 5 分钟
      policies:
      - type: Percent
        value: 50          # 每次最多缩容 50%
        periodSeconds: 60  # 每 60s 检查一次
    scaleUp:             # 扩容策略
      stabilizationWindowSeconds: 0     # 扩容立即触发
      policies:
      - type: Percent
        value: 100         # 每次最多扩容 100%（翻倍）
        periodSeconds: 30
      - type: Pods
        value: 4           # 或每次加 4 个 Pod，取较大者
        periodSeconds: 30
      selectPolicy: Max    # 取所有策略中扩容最多的那个
```

### 二、VPA（Vertical Pod Autoscaler）垂直 Pod 自动扩缩

VPA 自动调整 Pod 中容器的 CPU 和内存 requests/limits，适合资源使用不均衡的场景。

#### 1. VPA 组件

```
┌──────────────────┐
│  VPA Recommender │  分析历史使用，给出推荐值
└──────────────────┘
┌──────────────────┐
│   VPA Updater    │  重启 Pod 以应用新配置
└──────────────────┘
┌──────────────────┐
│ VPA Admission    │  在 Pod 创建时注入资源
│   Controller     │
└──────────────────┘
```

#### 2. VPA 示例

```yaml
apiVersion: autoscaling.k8s.io/v1
kind: VerticalPodAutoscaler
metadata:
  name: my-app-vpa
spec:
  targetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: my-app
  updatePolicy:
    updateMode: "Auto"   # 可选：Off（仅推荐）/ Initial（仅创建时）/ Auto（自动）
  resourcePolicy:
    containerPolicies:
    - containerName: '*'
      minAllowed:
        cpu: 100m
        memory: 128Mi
      maxAllowed:
        cpu: 2
        memory: 4Gi
```

> ⚠️ **注意**：VPA 与 HPA 不能同时用于 CPU/内存指标（会冲突）。如需同时使用，建议 VPA 只管内存，HPA 只管 CPU。

### 三、Cluster Autoscaler（CA）集群节点扩缩

当 Pod 因资源不足无法调度时，CA 自动增加 Node；Node 长时间空闲时自动减少。

#### 1. 工作原理

```
1. Pod Pending（资源不足）
       ↓
2. CA 检测到有 Pod 无法调度
       ↓
3. 调用云厂商 API 创建新节点
       ↓
4. 新节点加入集群，Pod 调度成功
```

#### 2. CA 部署示例（以阿里云 ACK 为例）

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cluster-autoscaler
  namespace: kube-system
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cluster-autoscaler
  template:
    metadata:
      labels:
        app: cluster-autoscaler
    spec:
      containers:
      - image: registry.cn-hangzhou.aliyuncs.com/acs/cluster-autoscaler:v1.20.0
        name: cluster-autoscaler
        command:
        - ./cluster-autoscaler
        - --v=4
        - --cloud-provider=alicloud
        - --nodes=2:10:<node-pool-id>   # 最小:最大:节点池
        - --scale-down-enabled=true
```

### 四、手动扩缩容（kubectl scale）

在某些场景下仍然需要手动调整副本数：

```bash
# 扩容到指定副本数
kubectl scale deployment nginx-deployment --replicas=5

# StatefulSet 扩容
kubectl scale statefulset mysql --replicas=5

# 通过配置文件扩容（推荐，会更新 YAML）
kubectl scale --current-replicas=3 --replicas=5 deployment/nginx

# 同时扩容多个资源
kubectl scale --replicas=5 deploy/web deploy/api
```

### 五、扩缩容策略选择建议

| 场景 | 推荐方案 |
|------|---------|
| **Web 服务，流量波动大** | HPA + CA |
| **批处理任务，资源需求不确定** | VPA |
| **数据库等有状态服务** | 谨慎使用 HPA（注意数据一致性） |
| **定时任务（每天早晚高峰）** | HPA + 定时策略 |
| **微服务 API 网关** | HPA（基于 QPS） |
| **长时间运行的稳定服务** | 手动 + HPA 保底 |

### 六、常见问题排查

```bash
# 1. HPA 显示 <unknown>/50%，通常是 metrics-server 没装
kubectl describe hpa nginx-hpa
# 报错：failed to get cpu utilization: unable to get metrics

# 2. HPA 始终不扩容
kubectl get hpa -w                # 观察实时变化
kubectl describe hpa nginx-hpa    # 查看 Events 字段

# 3. Pod 配置的 requests 必须设置，否则 HPA 无法计算
spec:
  containers:
  - name: nginx
    resources:
      requests:                  # 必须有 requests！
        cpu: 100m
        memory: 128Mi

# 4. 检查 metrics-server 是否正常工作
kubectl get apiservices | grep metrics
kubectl top pod
```

> 💡 **核心要点**：HPA 是 K8S 中最常用、最重要的扩缩容机制，建议深入掌握其 v2 API 的配置方式（支持自定义指标）和调优参数（behavior 字段）。



## Pod 调度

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

### NodeName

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

### NodeSelector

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

#### 污点（Taints）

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



#### 容忍（Tolerations）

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







## Kubernetes 服务 Service

### 服务类型

#### 1. ClusterIP（默认）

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



## PV 与 PVC

### HostPath 实现 PV 持久化存储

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







## ConfigMap 和 Secret

### ConfigMap：明文配置管理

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

### ConfigMap 和 Secret 密文配置管理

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

#### 生成证书签名请求（CSR）

首先，生成开发人员的私钥和证书签名请求：

```bash
openssl genrsa -out dev-user.key 2048
openssl req -new -key dev-user.key -out dev-user.csr -subj "/CN=dev-user/O=dev-team"
```

#### 签署证书

```bash
# 使用 Kubernetes CA 进行签名
openssl x509 -req -in dev-user.csr -CA /etc/kubernetes/pki/ca.crt -CAkey /etc/kubernetes/pki/ca.key -CAcreateserial -out dev-user.crt -days 365
```

### 配置 kubeconfig 文件

为了让开发人员能够访问集群，`kubeconfig` 文件是必须的。这个文件包含了集群的认证信息、API 服务器的地址、以及用户的身份验证凭证。





## Kubernetes MySQL 迁移上云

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



---

## Kubernetes 排障指南

### 一、节点层错误

#### 1.1 Node NotReady（节点不可用）      

**错误表现**：
```bash
kubectl get nodes
NAME       STATUS     ROLES    AGE   VERSION
node1      NotReady   master   10d   v1.27.16
```

**原因分析**：

- kubelet 进程异常或未启动
- 节点磁盘空间不足（DiskPressure）
- 节点内存不足（MemoryPressure）
- 节点网络异常
- kubelet 与 API Server 通信失败

**排查步骤**：

```bash
# 1. 检查 kubelet 服务状态
systemctl status kubelet

# 2. 查看 kubelet 日志
journalctl -u kubelet -n 100 --no-pager

# 3. 检查节点资源状态
kubectl describe node <node-name> | grep -A 10 "Conditions"

# 4. 检查节点磁盘和内存
df -h /          # 磁盘空间
free -h          # 内存使用
```

**解决方案**：

```bash
# 如果 kubelet 未启动
systemctl start kubelet
systemctl enable kubelet

# 如果磁盘空间不足，清理无用镜像和日志
crictl rmi --prune
journalctl --vacuum-time=7d
rm -rf /var/log/*.log

# 如果是 kubelet 配置问题，检查配置文件
cat /var/lib/kubelet/config.yaml
```

---

#### 1.2 NodeDiskPressure（磁盘压力）

**错误表现**：
```bash
kubectl describe node node1 | grep -A 5 "Conditions"
Type    Status    Reason              Message
DiskPressure   True    KubeletHasDiskPressure   kubelet has disk pressure
```

**原因分析**：
- 镜像存储目录 `/var/lib/containerd` 或 `/var/lib/docker` 空间不足
- 节点日志文件过大
- 已删除但未清理的容器残留

**排查步骤**：

```bash
# 检查磁盘使用情况
df -h

# 检查容器镜像目录
du -sh /var/lib/containerd/* 2>/dev/null | sort -rh | head -10

# 检查是否有残留的已停止容器
crictl ps -a | grep -v Running

# 检查日志文件大小
find /var/log -name "*.log" -exec ls -lh {} \; 2>/dev/null | sort -k5 -rh | head
```

**解决方案**：

```bash
# 清理未使用的镜像
crictl rmi --prune

# 清理已停止的容器
crictl rm $(crictl ps -a -q)

# 清理 journal 日志（保留最近7天）
journalctl --vacuum-time=7d

# 清理旧的 kubelet 日志
truncate -s 0 /var/log/kubelet.log 2>/dev/null || true

# 如果持续发生，考虑扩容磁盘或调整 kubelet 镜像存储路径
```

---

#### 1.3 NodeMemoryPressure（内存压力）

**错误表现**：
```bash
kubectl describe node node1 | grep -A 5 "Conditions"
Type    Status    Reason              Message
MemoryPressure   True    KubeletHasMemoryPressure   kubelet has memory pressure
```

**原因分析**：
- 节点上运行的 Pod 消耗内存超过阈值
- 系统进程占用大量内存
- 内存泄漏

**排查步骤**：

```bash
# 检查内存使用情况
free -h

# 查看按内存使用排序的容器
crictl stats | sort -k4 -rn | head

# 查看节点上运行的 Pod 内存请求
kubectl top pods -A --sort-by=memory | head
```

**解决方案**：

```bash
# 清理无法终止的 Pod（谨慎使用）
kubectl delete pod <pod-name> --force --grace-period=0

# 如果节点内存确实不足，考虑驱逐部分 Pod
kubectl drain <node-name> --delete-local-data --ignore-daemonsets

# 检查并优化 Pod 的内存限制配置
```

---

### 二、运行时层错误

#### 2.1 kubelet 无法连接容器运行时（ CRI 错误）

**错误表现**：
```bash
# kubelet 日志报错
Failed to start ContainerManager failed to initialise runtime service: rpc error: code = Unknown desc = unable to determine runtime API version: rpc error: code = Unavailable desc = connection error: desc = "transport: Error while dialing dial unix /var/run/cri-dockerd.sock: connect: no such file or directory"
```

**原因分析**：
- 容器运行时（containerd/cri-dockerd）未启动
- CRI socket 文件不存在或权限不足
- kubelet 配置的 CRI socket 路径错误

**排查步骤**：

```bash
# 检查容器运行时状态
systemctl status docker
systemctl status containerd
systemctl status cri-docker

# 检查 socket 文件是否存在
ls -la /var/run/cri-dockerd.sock
ls -la /run/containerd/containerd.sock

# 测试 socket 连接
crictl info
```

**解决方案**：

```bash
# 启动并启用容器运行时
systemctl start docker
systemctl enable docker

systemctl start containerd
systemctl enable containerd

# 或启动 cri-dockerd
systemctl start cri-docker
systemctl enable cri-docker

# 检查 kubelet 的 CRI socket 配置
cat /var/lib/kubelet/config.yaml | grep -i socket

# 如果 socket 路径不一致，修改配置或重建集群
```

---

#### 2.2 ImagePullBackOff（镜像拉取失败）

**错误表现**：
```bash
kubectl get pods
NAME                    READY   STATUS           RESTARTS   AGE
nginx-85b9877cb-abcde   0/1     ImagePullBackOff   0          5m
```

**原因分析**：
- 镜像仓库地址错误或无法访问
- 镜像不存在或标签错误
- 认证信息缺失（私有仓库需要 Secret）
- 网络问题导致无法拉取

**排查步骤**：

```bash
# 查看详细错误信息
kubectl describe pod nginx-85b9877cb-abcde | grep -A 10 "Events:"

# 在节点上手动测试拉取镜像
crictl pull <image-url>

# 检查镜像 Secret 是否存在
kubectl get secret -A | grep docker-registry

# 检查节点的容器运行时配置
cat /etc/crictl.yaml
```

**解决方案**：

```bash
# 1. 如果镜像地址错误，修改 Deployment 配置
kubectl edit deployment <deployment-name>
# 修改 image 字段为正确的地址

# 2. 创建镜像拉取 Secret（私有仓库）
kubectl create secret docker-registry my-registry-key \
  --docker-server=https://index.docker.io/v1/ \
  --docker-username=<username> \
  --docker-password=<password> \
  --docker-email=<email>

# 3. 在 Pod/ServiceAccount 中引用 Secret
kubectl patch serviceaccount default -p '{"imagePullSecrets": [{"name": "my-registry-key"}]}'

# 4. 使用国内镜像加速器（针对 Docker Hub）
# 在 /etc/docker/daemon.json 添加镜像加速器配置

# 5. 如果网络问题，考虑使用代理或 VPN
```

---

#### 2.3 ErrImagePull（镜像拉取错误）

**错误表现**：
```bash
kubectl get pods
NAME        READY   STATUS    RESTARTS   AGE
web-pod     0/1     ErrImagePull   0        2m
```

**原因分析**：
- 镜像不存在或标签拼写错误
- 镜像仓库网络不可达
- 镜像格式不正确

**排查步骤**：

```bash
# 查看详细错误
kubectl describe pod web-pod | grep -A 5 "Events:"

# 验证镜像是否真实存在（手动在节点上拉取测试）
crictl pull <image-name>

# 检查镜像标签是否正确
crictl images | grep <image-name>
```

**解决方案**：

```bash
# 修正镜像地址或标签
kubectl set image deployment/<deployment-name> <container-name>=<correct-image>:<correct-tag>

# 如果是私有仓库，确保 Secret 配置正确
```

---

### 三、Pod 层错误

#### 3.1 CrashLoopBackOff（容器反复崩溃）

**错误表现**：
```bash
kubectl get pods
NAME                READY   STATUS              RESTARTS   AGE
myapp-abc123        0/1     CrashLoopBackOff    5          10m
```

**原因分析**：
- 应用启动命令或参数错误
- 应用依赖的服务不可用
- 配置文件错误
- 权限问题
- 健康检查（liveness probe）失败

**排查步骤**：

```bash
# 查看容器日志
kubectl logs myapp-abc123 --previous

# 查看容器详细信息
kubectl describe pod myapp-abc123

# 进入容器调试（如果容器能短暂启动）
kubectl exec -it myapp-abc123 -- /bin/sh

# 检查健康检查配置
kubectl describe pod myapp-abc123 | grep -A 10 "Liveness"
kubectl describe pod myapp-abc123 | grep -A 10 "Readiness"

# 使用 crictl 查看底层容器状态
crictl ps -a | grep <pod-name>
crictl logs $(crictl ps -a | grep <container-name> | awk '{print $1}')
```

**解决方案**：

```bash
# 1. 修正应用配置或启动命令
kubectl edit deployment <deployment-name>

# 2. 如果是健康检查问题，调整探针参数
# 示例：增加 initialDelaySeconds 避免过早检查
kubectl patch deployment <deployment-name> --type=merge -p '{
  "spec": {
    "template": {
      "spec": {
        "containers": [{
          "name": "<container-name>",
          "livenessProbe": {
            "initialDelaySeconds": 60,
            "periodSeconds": 10
          }
        }]
      }
    }
  }
}'

# 3. 检查应用依赖的服务是否可用
# 4. 检查挂载的 ConfigMap/Secret 是否正确
```

---

#### 3.2 ContainerCreating（容器创建中卡住）

**错误表现**：
```bash
kubectl get pods
NAME                READY   STATUS              RESTARTS   AGE
myapp-abc123        0/1     ContainerCreating   0          5m
```

**原因分析**：
- 存储卷（PVC）挂载失败
- CNI 网络插件初始化失败
- 节点资源不足
- 镜像拉取超时

**排查步骤**：

```bash
# 查看详细事件
kubectl describe pod myapp-abc123 | grep -A 20 "Events:"

# 检查 PVC 状态
kubectl get pvc -A

# 检查 PVC 绑定情况
kubectl describe pvc <pvc-name>

# 使用 crictl 检查 Pod 沙箱状态
crictl pods --name <pod-name>
crictl inspectp <pod-id>

# 检查 CNI 插件状态
ip link show
ip addr show
cat /etc/cni/net.d/
```

**解决方案**：

```bash
# 1. 如果 PVC 处于 Pending 状态
# 检查 StorageClass 是否存在
kubectl get storageclass

# 检查 PV 是否可用
kubectl get pv

# 如果使用 NFS，确认 NFS 服务器可达
showmount -e <nfs-server>

# 2. 如果是 CNI 问题
# 重启 CNI 插件（根据插件类型）
# Flannel:
systemctl restart flanneld
# Calico:
kubectl rollout restart daemonset -n kube-system calico-node

# 3. 检查节点资源
kubectl describe node <node-name> | grep -A 5 "Allocated resources"
```

---

#### 3.3 Pending（Pod 一直处于待调度状态）

**错误表现**：
```bash
kubectl get pods
NAME                READY   STATUS    RESTARTS   AGE
myapp-abc123        0/1     Pending   0          15m
```

**原因分析**：
- 没有节点满足 Pod 的资源请求（CPU/内存）
- 没有节点满足 Pod 的调度条件（节点亲和、标签选择器）
- 存在污点（Taints）但没有对应的容忍（Tolerations）
- 命名空间资源配额限制
- 集群整体资源不足

**排查步骤**：

```bash
# 查看 Pod 详细信息和调度原因
kubectl describe pod myapp-abc123

# 检查节点的资源分配情况
kubectl describe node | grep -A 10 "Allocated resources"

# 检查命名空间资源配额
kubectl describe resourcequota -n <namespace>

# 检查是否存在可调度节点
kubectl get nodes --show-labels

# 查看调度器日志
journalctl -u kube-scheduler -n 100 --no-pager
```

**解决方案**：

```bash
# 1. 如果是资源不足，增加节点或调整 Pod 资源请求
kubectl patch deployment <deployment-name> --type=merge -p '{
  "spec": {
    "template": {
      "spec": {
        "containers": [{
          "name": "<container-name>",
          "resources": {
            "requests": {
              "memory": "64Mi",
              "cpu": "100m"
            }
          }
        }]
      }
    }
  }
}'

# 2. 如果是节点选择器/亲和性问题
kubectl label node <node-name> <key>=<value>

# 3. 如果是污点问题，添加容忍
kubectl taint nodes <node-name> <key>=<value>:<effect>-

# 4. 如果是资源配额限制
kubectl patch namespace <namespace> -p '{
  "spec": {
    "hard": {
      "requests.cpu": "10",
      "requests.memory": "20Gi"
    }
  }
}'
```

---

#### 3.4 Terminating（Pod 无法终止）

**错误表现**：
```bash
kubectl get pods
NAME                READY   STATUS        RESTARTS   AGE
myapp-abc123        1/1     Terminating   0          30m
```

**原因分析**：
- Finalizers 配置导致资源无法删除
- 存储卷卸载失败
- 容器未正常响应终止信号
- kubelet 异常

**排查步骤**：

```bash
# 查看 Pod 详情
kubectl describe pod myapp-abc123

# 检查 finalizers
kubectl get pod myapp-abc123 -o jsonpath='{.spec.finalizers}'

# 检查挂载的卷是否正常
kubectl describe pod myapp-abc123 | grep -A 5 "Mounts"

# 检查节点 kubelet 状态
systemctl status kubelet
```

**解决方案**：

```bash
# 1. 如果有 Finalizers，强制删除（谨慎）
kubectl delete pod myapp-abc123 --grace-period=0 --force

# 2. 或者编辑资源移除 finalizers（谨慎）
kubectl patch pod myapp-abc123 --type=merge -p '{"metadata":{"finalizers":null}}'

# 3. 如果是存储卷问题，手动清理
# 在节点上执行
umount -f /var/lib/kubelet/pods/<pod-uid>/volumes/...

# 4. 如果 kubelet 问题，重启 kubelet
systemctl restart kubelet
```

---

#### 3.5 Evicted（Pod 被驱逐）

**错误表现**：
```bash
kubectl get pods
NAME                READY   STATUS      RESTARTS   AGE
myapp-abc123        0/1     Evicted     0          2h
```

**原因分析**：
- 节点资源耗尽（内存、磁盘）
- 节点压力过大被 kubelet 驱逐
- Pod 超过了其资源限制

**排查步骤**：

```bash
# 查看驱逐原因
kubectl describe pod myapp-abc123 | grep -A 10 "Events:"

# 检查节点压力
kubectl describe node <node-name> | grep -A 10 "Conditions"
```

**解决方案**：

```bash
# 1. 删除被驱逐的 Pod（如果 Deployment 会重新创建）
kubectl delete pod myapp-abc123

# 2. 增加节点资源或扩容集群
# 3. 调整 Pod 资源限制，避免资源耗尽
# 4. 清理节点磁盘/内存压力
```

---

### 四、网络层错误

#### 4.1 Service 无法访问

**错误表现**：
```bash
kubectl run test --image=busybox --rm -it --restart=Never -- sh
# 在容器内执行
wget -qO- http://nginx-svc:80
# 连接超时
```

**原因分析**：
- Service 关联的 Endpoints 不存在（没有匹配的 Pod）
- Pod 网络不通
- DNS 解析失败
- kube-proxy 工作异常

**排查步骤**：

```bash
# 检查 Service 和 Endpoints
kubectl get svc,endpoints -n <namespace>

# 检查 Pod 是否Running且Ready
kubectl get pods -n <namespace> -l app=<selector>

# 测试 DNS 解析
kubectl run dns-test --image=busybox --rm -it -- nslookup nginx-svc

# 检查 kube-proxy 是否正常运行
kubectl get pods -n kube-system -l k8s-app=kube-proxy
kubectl logs -n kube-system <kube-proxy-pod>

# 检查 kube-proxy 的 iptables/ipvs 规则
iptables -L -n -t nat | grep <service-name>
```

**解决方案**：

```bash
# 1. 确保 Pod 标签与 Service Selector 匹配
kubectl get pods --show-labels
kubectl edit svc <service-name>

# 2. 如果 kube-proxy 有问题，重启
kubectl rollout restart daemonset kube-proxy -n kube-system

# 3. 检查网络插件状态
# Flannel:
systemctl status flanneld
# Calico:
kubectl get pods -n kube-system -l k8s-app=calico-node
```

---

#### 4.2 Pod 之间网络不通

**错误表现**：
- Pod 无法 ping 通其他 Pod
- 服务之间无法通信

**排查步骤**：

```bash
# 获取 Pod IP
kubectl get pods -o wide

# 进入 Pod 测试网络
kubectl exec -it <pod-name> -- sh
ping <target-pod-ip>

# 检查 CNI 插件状态
ip link show
ip addr show cni0
ip addr show flannel.1

# 检查路由表
ip route
```

**解决方案**：

```bash
# 1. 重启网络插件
systemctl restart flanneld
# 或
kubectl rollout restart daemonset -n kube-system <cni-plugin-name>

# 2. 检查节点间网络连通性
ping <other-node-ip>

# 3. 检查防火墙规则
iptables -L -n
firewall-cmd --list-all

# 4. 如果是 Calico，检查 Bird 路由
kubectl exec -n kube-system <calico-node-pod> -- birdctl show
```

---

### 五、调度层错误

#### 5.1 调度失败（调度器异常）

**错误表现**：
- Pod 一直处于 Pending 状态
- 无法调度到任何节点

**排查步骤**：

```bash
# 查看调度失败原因
kubectl describe pod <pod-name> | grep -A 15 "Events:"

# 检查调度器状态
kubectl get pods -n kube-system -l component=kube-scheduler
kubectl logs -n kube-system kube-scheduler-<pod-name>

# 检查是否存在满足条件的节点
kubectl get nodes --show-labels
```

**解决方案**：

```bash
# 1. 如果调度器异常，重启
kubectl rollout restart deployment kube-scheduler -n kube-system

# 2. 临时绕过调度器，直接指定节点
kubectl patch pod <pod-name> -p '{"spec":{"nodeName":"<node-name>"}}'

# 3. 如果是资源问题，增加集群容量
```

---

### 六、存储层错误

#### 6.1 PVC 一直处于 Pending

**错误表现**：
```bash
kubectl get pvc
NAME      STATUS    VOLUME                                     CAPACITY   ACCESS MODES
data-pvc  Pending                                                             10Gi      RWO
```

**原因分析**：
- 没有可用的 StorageClass
- 没有满足条件的 PV
- Provisioner 异常
- NFS/存储服务器不可达

**排查步骤**：

```bash
# 查看 PVC 详情
kubectl describe pvc data-pvc

# 检查 StorageClass
kubectl get storageclass

# 检查 PV
kubectl get pv

# 检查 Storage Provisioner 是否运行
kubectl get pods -A | grep -i provision
```

**解决方案**：

```bash
# 1. 创建 StorageClass（如果不存在）
kubectl apply -f - <<EOF
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: standard
provisioner: kubernetes.io/gce-pd  # 根据环境选择
EOF

# 2. 如果使用 NFS，检查 NFS 服务器
showmount -e <nfs-server-ip>

# 3. 检查 Provisioner Pod 日志
kubectl logs -n <namespace> <provisioner-pod>

# 4. 确保所有节点安装了 nfs-utils（如果是 NFS）
yum install -y nfs-utils
```

---

#### 6.2 PV 无法挂载（Attach/Detach 问题）

**错误表现**：
- Volume 无法挂载到 Pod
- Attach 超时

**排查步骤**：

```bash
# 检查 volumeattachments
kubectl get volumeattachments

# 查看 Controller-Manager 日志
kubectl logs -n kube-system kube-controller-manager-<pod-name> | grep -i volume
```

**解决方案**：

```bash
# 1. 检查云厂商插件是否正常（如果是云环境）
kubectl get pods -n kube-system | grep -E "csi|cloud"

# 2. 重启相关插件
kubectl rollout restart daemonset -n kube-system <csi-plugin>

# 3. 如果是静态 PV，检查 PV 配置是否正确
kubectl describe pv <pv-name>
```

---

### 七、应用层错误

#### 7.1 探针检查失败

**错误表现**：
- Liveness Probe 失败导致容器重启
- Readiness Probe 失败导致 Pod 不接收流量

**排查步骤**：

```bash
# 查看探针配置
kubectl describe pod <pod-name> | grep -A 5 "Liveness"
kubectl describe pod <pod-name> | grep -A 5 "Readiness"

# 测试应用健康检查端点
kubectl exec -it <pod-name> -- curl localhost:<port>/healthz
kubectl exec -it <pod-name> -- nc -zv localhost <port>
```

**解决方案**：

```bash
# 调整探针参数
kubectl patch deployment <deployment-name> --type=merge -p '{
  "spec": {
    "template": {
      "spec": {
        "containers": [{
          "name": "<container-name>",
          "livenessProbe": {
            "httpGet": {
              "path": "/healthz",
              "port": 8080
            },
            "initialDelaySeconds": 30,
            "periodSeconds": 10,
            "failureThreshold": 3
          },
          "readinessProbe": {
            "httpGet": {
              "path": "/ready",
              "port": 8080
            },
            "initialDelaySeconds": 5,
            "periodSeconds": 5
          }
        }]
      }
    }
  }
}'
```

---

#### 7.2 ConfigMap/Secret 挂载失败

**错误表现**：
- 容器启动失败
- 配置文件不存在

**排查步骤**：

```bash
# 检查 ConfigMap/Secret 是否存在
kubectl get configmap <name>
kubectl get secret <name>

# 查看 Pod 事件
kubectl describe pod <pod-name> | grep -A 10 "Events:"

# 检查挂载路径
kubectl describe pod <pod-name> | grep -A 20 "Mounts"
```

**解决方案**：

```bash
# 重新创建 ConfigMap/Secret
kubectl create configmap <name> --from-file=<file> --dry-run=client -o yaml | kubectl apply -f -

# 删除 Pod 让其重新创建
kubectl delete pod <pod-name>
```

---

### 八、控制平面错误

#### 8.1 API Server 不可用

**错误表现**：
```bash
kubectl get pods
Unable to connect to the server: dial tcp <api-server-ip>:6443: i/o timeout
```

**排查步骤**：

```bash
# 检查 API Server Pod 状态
kubectl get pods -n kube-system kube-apiserver-<node-name>

# 检查 etcd 状态
kubectl get pods -n kube-system etcd-<node-name>

# 在 Master 节点检查 API Server 日志
journalctl -u kube-apiserver -n 50 --no-pager
```

**解决方案**：

```bash
# 重启 API Server（高可用环境需谨慎）
systemctl restart kube-apiserver

# 如果 etcd 有问题
systemctl restart etcd

# 检查证书是否过期
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -dates
```

---

#### 8.2 etcd 集群异常

**错误表现**：
- API Server 无法启动
- etcd Pod 处于 CrashLoopBackOff

**排查步骤**：

```bash
# 在 etcd 节点检查服务状态
systemctl status etcd

# 检查 etcd 日志
journalctl -u etcd -n 100 --no-pager

# 测试 etcd 连接
etcdctl --endpoints=https://127.0.0.1:2379 --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt --key=/etc/kubernetes/pki/etcd/server.key endpoint health
```

**解决方案**：

```bash
# 如果是单节点 etcd，尝试重启
systemctl restart etcd

# 如果 etcd 数据损坏，可能需要恢复
# 参考官方文档进行 etcd 数据恢复
etcdctl snapshot restore /backup/etcd-snapshot.db --data-dir=/var/lib/etcd
```

---

### 九、crictl 排障命令汇总

`crictl` 是节点级排障的核心工具，当 `kubectl` 无法工作时使用：

```bash
# 1. 检查 crictl 配置
cat /etc/crictl.yaml

# 2. 测试运行时连接
crictl info

# 3. 列出所有 Pod 沙箱
crictl pods

# 4. 列出所有容器
crictl ps -a

# 5. 查看容器日志
crictl logs <container-id>

# 6. 进入容器调试
crictl exec -it <container-id> -- /bin/sh

# 7. 查看镜像
crictl images

# 8. 手动拉取镜像测试
crictl pull <image-name>

# 9. 清理未使用镜像
crictl rmi --prune

# 10. 查看资源使用
crictl stats

# 11. 检查 Pod 沙箱详情
crictl inspectp <pod-id>
```

---

### 十、常见错误速查表

| 错误状态 | 可能原因 | 首选排查命令 |
|---------|---------|-------------|
| `ImagePullBackOff` | 镜像拉取失败 | `crictl pull <image>` |
| `CrashLoopBackOff` | 应用启动失败 | `kubectl logs <pod> --previous` |
| `ContainerCreating` | 存储/网络问题 | `kubectl describe pod` |
| `Pending` | 调度失败 | `kubectl describe pod` |
| `Terminating` | 无法删除 | `crictl rmp <pod-id>` |
| `Evicted` | 资源不足被驱逐 | `kubectl describe pod` |
| `NotReady` | kubelet/节点问题 | `systemctl status kubelet` |
| `NotSynced` | CNI 问题 | `ip link show` |
| `AttachVolume` | 存储挂载失败 | `kubectl describe pvc` |
| `FailedMount` | 卷挂载失败 | `crictl pods` |

---

> **排障最佳实践**：
> 1. 先用 `kubectl describe` 查看 Events 了解错误详情
> 2. 查看对应 Pod/资源的基础状态
> 3. 检查控制平面组件日志
> 4. 使用 `crictl` 在节点层面进一步排查
> 5. 优先处理根本原因，而非表象

---

## Kubernetes Helm 包管理

### Helm 概述

Helm 是 Kubernetes 的**包管理器**，类似于 CentOS 的 yum、Ubuntu 的 apt、Docker 镜像仓库。它通过 **Chart** 包来定义、安装和升级 Kubernetes 应用。

Helm 的核心作用：
- **模板化部署**：将 K8s 资源（Deployment、Service、ConfigMap 等）打包成可复用的模板
- **版本管理**：支持应用的安装、升级、回滚、卸载
- **参数化配置**：通过 values.yaml 实现不同环境的差异化部署
- **依赖管理**：一个 Chart 可以依赖其他 Chart，简化复杂应用部署

### Helm 的核心概念

| 概念 | 说明 |
|------|------|
| **Chart** | Helm 的包格式，包含一组 K8s 资源定义的模板 |
| **Release** | Chart 在集群中的一次运行实例，一个 Chart 可多次安装为不同 Release |
| **Repository** | Chart 仓库，用于存放和分发 Chart |
| **Values** | Chart 的参数配置文件（values.yaml），用于定制化部署 |
| **Templates** | 模板文件，通过 Go template 语法渲染最终的 K8s 资源文件 |

### Helm v3 与 v2 的区别

Helm v3 是当前主流版本，相较于 v2 主要变化：

| 特性 | Helm v2 | Helm v3 |
|------|---------|---------|
| **架构** | C/S 架构，需要 Tiller 在集群中运行 | 纯客户端，无需 Tiller |
| **安全性** | Tiller 默认拥有集群所有权限，存在安全隐患 | 使用 K8s RBAC，权限可控 |
| **Release 名称** | 全局唯一 | 同一 namespace 内唯一 |
| **存储** | 存储在 etcd2 中 | 存储在 K8s Secrets 中 |
| **升级策略** | 需手动指定 | 默认自动检测 |
| **Helm hooks** | 通过 crd-tweak-hook 实现 | 原生支持 |

### Helm 安装

#### 二进制安装

```bash
# 下载最新版 Helm
wget https://get.helm.sh/helm-v3.13.0-linux-amd64.tar.gz

# 解压
tar xf helm-v3.13.0-linux-amd64.tar.gz

# 移动到 PATH 目录
mv linux-amd64/helm /usr/local/bin/helm

# 验证安装
helm version
```

#### 使用脚本安装

```bash
curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
chmod 700 get_helm.sh
./get_helm.sh
```

#### 添加 Helm 仓库镜像（中国国内加速）

```bash
# 添加微软 Azure 中国镜像
helm repo add stable http://mirror.azure.cn/kubernetes/charts
helm repo add bitnami https://mirrors.aliyun.com/bitnami-charts/
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts

# 更新仓库索引
helm repo update

# 查看已添加的仓库
helm repo list

# 删除某个仓库
helm repo remove stable
```

### Helm 常用命令

#### 仓库管理

```bash
helm repo add <repo-name> <repo-url>     # 添加 Chart 仓库
helm repo list                            # 列出已添加的仓库
helm repo update                          # 更新本地 Chart 索引
helm repo remove <repo-name>              # 删除 Chart 仓库
helm search repo <keyword>                # 在仓库中搜索 Chart
```

#### Chart 管理

```bash
helm create <chart-name>          # 创建一个新的 Chart 骨架
helm pull <repo-name>/<chart>     # 下载 Chart 到本地
helm pull --untar <chart>         # 下载并解压 Chart
helm show values <chart>          # 查看 Chart 的默认 values
helm show chart <chart>           # 查看 Chart 的元信息
helm show all <chart>             # 查看 Chart 的所有信息
helm inspect <chart>              # 旧版命令，等价于 helm show all
helm template <release> <chart>   # 本地渲染 Chart 模板（不实际安装）
```

#### Release 管理

```bash
helm install <release> <chart>                   # 安装 Chart
helm install <release> <chart> -f values.yaml    # 使用自定义 values 安装
helm install <release> <chart> --set key=value   # 使用命令行参数安装
helm install <release> <chart> --dry-run --debug # 模拟安装并输出生成的资源

helm list                    # 列出所有 Release
helm list -A                 # 列出所有命名空间的 Release
helm list --namespace prod   # 列出指定命名空间的 Release
helm status <release>        # 查看 Release 状态
helm get all <release>       # 获取 Release 的所有资源
helm get values <release>    # 获取 Release 的 values
helm get manifest <release>  # 获取 Release 的清单

helm upgrade <release> <chart>                       # 升级 Release
helm upgrade <release> <chart> -f new-values.yaml    # 使用新 values 升级
helm upgrade --install <release> <chart>             # 不存在则安装，存在则升级

helm rollback <release> <revision>   # 回滚 Release 到指定版本
helm history <release>               # 查看 Release 的历史版本
helm uninstall <release>             # 卸载 Release
```

### Chart 目录结构

通过 `helm create mychart` 创建的 Chart 目录结构：

```
mychart/
├── .helmignore        # 类似于 .gitignore，指定打包时忽略的文件
├── Chart.yaml         # Chart 的元数据（名称、版本、依赖等）
├── values.yaml        # Chart 的默认配置值
├── charts/            # 依赖的 Chart 包目录
├── crds/              # 自定义资源定义（CRD）
├── templates/         # 模板目录，存放所有 K8s 资源模板
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── serviceaccount.yaml
│   ├── _helpers.tpl   # 模板辅助函数（通常用于定义 labels 等）
│   ├── NOTES.txt      # 安装成功后的提示信息
│   └── tests/         # 模板测试
└── README.md          # Chart 说明文档
```

### Chart.yaml 详解

```yaml
apiVersion: v2          # Chart API 版本，Helm v3 必须为 v2
name: mychart           # Chart 名称（必填）
description: |
  这是一个示例 Helm Chart，用于部署 Nginx 应用
type: application       # Chart 类型：application 或 library
version: 0.1.0          # Chart 版本（必填）
appVersion: "1.21.0"    # 应用版本

# 维护者信息
maintainers:
  - name: 张三
    email: zhangsan@example.com
    url: https://example.com

# 关键字
keywords:
  - nginx
  - web
  - proxy

# Chart 主页
home: https://example.com
sources:
  - https://github.com/example/mychart

# Chart 依赖
dependencies:
  - name: mariadb
    version: 11.0.0
    repository: https://charts.bitnami.com/bitnami
    condition: mariadb.enabled
    tags:
      - database
  - name: redis
    version: 17.0.0
    repository: https://charts.bitnami.com/bitnami
    condition: redis.enabled
```

### Values.yaml 详解

values.yaml 是 Chart 的参数配置文件，使用 YAML 格式定义各种参数：

```yaml
# 副本数
replicaCount: 3

# 容器镜像配置
image:
  repository: nginx
  tag: "1.21.0"
  pullPolicy: IfNotPresent

# 服务配置
service:
  type: ClusterIP
  port: 80

# 资源限制
resources:
  requests:
    cpu: 100m
    memory: 64Mi
  limits:
    cpu: 500m
    memory: 256Mi

# 节点选择器
nodeSelector:
  disktype: ssd

# 容忍度
tolerations: []

# 亲和性
affinity: {}

# 自动扩缩容
autoscaling:
  enabled: false
  minReplicas: 1
  maxReplicas: 100
  targetCPUUtilizationPercentage: 80

# Ingress 配置
ingress:
  enabled: false
  className: nginx
  annotations: {}
  hosts:
    - host: chart-example.local
      paths:
        - path: /
          pathType: Implementation
  tls: []
```

### 模板语法

Helm 模板使用 Go template 语法，配合 Sprig 函数库使用。

#### 基本语法

```yaml
# 引用 values 中的值
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Values.appName }}
spec:
  replicas: {{ .Values.replicaCount }}

---
# 条件判断
apiVersion: v1
kind: Service
metadata:
  name: {{ .Values.appName }}-svc
spec:
  type: {{ if eq .Values.service.type "NodePort" }}NodePort{{ else }}ClusterIP{{ end }}

---
# 循环
env:
{{- range $key, $value := .Values.config }}
  - name: {{ $key }}
    value: {{ $value | quote }}
{{- end }}
```

#### 常用函数

| 函数 | 作用 | 示例 |
|------|------|------|
| `quote` | 给字符串加引号 | `{{ .Values.name \| quote }}` |
| `upper` | 转大写 | `{{ "abc" \| upper }}` → "ABC" |
| `lower` | 转小写 | `{{ "ABC" \| lower }}` → "abc" |
| `default` | 设置默认值 | `{{ .Values.name \| default "myapp" }}` |
| `b64enc` | Base64 编码 | `{{ "hello" \| b64enc }}` |
| `b64dec` | Base64 解码 | `{{ "aGVsbG8=" \| b64dec }}` |
| `sha256sum` | SHA256 哈希 | `{{ "hello" \| sha256sum }}` |
| `lookup` | 查询集群资源 | `{{ lookup "v1" "ConfigMap" "default" "myapp" }}` |

#### 模板助手文件 `_helpers.tpl`

通常在 `templates/_helpers.tpl` 中定义可复用的模板片段：

```yaml
{{/* 生成通用标签 */}}
{{- define "mychart.labels" -}}
app: {{ .Chart.Name }}
chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
release: {{ .Release.Name }}
heritage: {{ .Release.Service }}
{{- end -}}

{{/* 生成 Selector 标签 */}}
{{- define "mychart.selectorLabels" -}}
app: {{ .Chart.Name }}
release: {{ .Release.Name }}
{{- end -}}
```

在模板中使用：

```yaml
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
  labels:
    {{- include "mychart.labels" . | nindent 4 }}
spec:
  selector:
    matchLabels:
      {{- include "mychart.selectorLabels" . | nindent 6 }}
```

### Helm 实战案例

#### 案例一：使用 Helm 安装 Nginx

```bash
# 添加 Bitnami 仓库
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# 安装 Nginx（指定 release 名称）
helm install my-nginx bitnami/nginx

# 自定义参数安装
helm install my-nginx bitnami/nginx \
  --set service.type=NodePort \
  --set service.nodePorts.http=30080 \
  --set replicaCount=2

# 使用自定义 values 文件安装
helm install my-nginx bitnami/nginx -f custom-values.yaml

# 指定命名空间安装
kubectl create namespace web
helm install my-nginx bitnami/nginx -n web
```

#### 案例二：编写自定义 Chart 部署 Java 应用

##### 1. 创建 Chart 骨架

```bash
helm create java-app
cd java-app
```

##### 2. 修改 `Chart.yaml`

```yaml
apiVersion: v2
name: java-app
description: A Helm chart for deploying Java application
type: application
version: 0.1.0
appVersion: "1.0.0"
```

##### 3. 修改 `values.yaml`

```yaml
replicaCount: 2

image:
  repository: myregistry.com/myorg/java-app
  tag: "v1.0.0"
  pullPolicy: IfNotPresent

imagePullSecrets:
  - name: my-registry-key

serviceAccount:
  create: true
  name: "java-app-sa"

service:
  type: ClusterIP
  port: 80
  targetPort: 8080

ingress:
  enabled: true
  className: nginx
  annotations: {}
  hosts:
    - host: java-app.example.com
      paths:
        - path: /
          pathType: Prefix
  tls: []

resources:
  requests:
    cpu: 500m
    memory: 512Mi
  limits:
    cpu: 1000m
    memory: 1Gi

autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 80

nodeSelector: {}
tolerations: []
affinity: {}

env:
  - name: SPRING_PROFILES_ACTIVE
    value: prod
  - name: JAVA_OPTS
    value: "-Xms256m -Xmx512m"

database:
  host: mysql.default.svc.cluster.local
  port: 3306
  username: appuser
  password: apppassword
  database: appdb
```

##### 4. 修改 `templates/deployment.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
  labels:
    {{- include "java-app.labels" . | nindent 4 }}
spec:
  {{- if not .Values.autoscaling.enabled }}
  replicas: {{ .Values.replicaCount }}
  {{- end }}
  selector:
    matchLabels:
      {{- include "java-app.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      labels:
        {{- include "java-app.selectorLabels" . | nindent 8 }}
    spec:
      {{- with .Values.imagePullSecrets }}
      imagePullSecrets:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      serviceAccountName: {{ .Values.serviceAccount.name }}
      containers:
        - name: {{ .Chart.Name }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          ports:
            - name: http
              containerPort: {{ .Values.service.targetPort }}
              protocol: TCP
          env:
            {{- range .Values.env }}
            - name: {{ .name }}
              value: {{ .value | quote }}
            {{- end }}
            - name: DB_HOST
              value: {{ .Values.database.host }}
            - name: DB_PORT
              value: {{ .Values.database.port | quote }}
            - name: DB_USERNAME
              value: {{ .Values.database.username }}
            - name: DB_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ .Release.Name }}-db-secret
                  key: password
          livenessProbe:
            httpGet:
              path: /actuator/health
              port: http
          readinessProbe:
            httpGet:
              path: /actuator/health
              port: http
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
      {{- with .Values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
```

##### 5. 修改 `templates/service.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}-{{ .Chart.Name }}
  labels:
    {{- include "java-app.labels" . | nindent 4 }}
spec:
  type: {{ .Values.service.type }}
  ports:
    - port: {{ .Values.service.port }}
      targetPort: http
      protocol: TCP
      name: http
  selector:
    {{- include "java-app.selectorLabels" . | nindent 4 }}
```

##### 6. 安装 Chart

```bash
# 渲染模板查看输出
helm template my-release ./java-app

# 模拟安装并验证
helm install my-release ./java-app --dry-run --debug

# 实际安装
helm install my-release ./java-app

# 自定义 values 安装
helm install my-release ./java-app -f my-custom-values.yaml

# 查看安装状态
helm status my-release
helm list

# 查看生成的所有资源
kubectl get all -l app.kubernetes.io/instance=my-release
```

#### 案例三：Helm 升级和回滚

```bash
# 1. 修改 values.yaml 中的镜像版本
# values.yaml 中将 tag 改为 v2.0.0

# 2. 升级 Release
helm upgrade my-release ./java-app

# 查看升级历史
helm history my-release

# 3. 升级失败时回滚
helm rollback my-release 1   # 回滚到第 1 个版本

# 4. 强制升级（即使配置相同）
helm upgrade my-release ./java-app --force

# 5. 重置回原始 values
helm upgrade my-release ./java-app --reset-values
```

### Helm 依赖管理

#### 1. 在 Chart.yaml 中声明依赖

```yaml
dependencies:
  - name: postgresql
    version: 12.1.0
    repository: https://charts.bitnami.com/bitnami
    condition: postgresql.enabled
    alias: db
```

#### 2. 下载依赖

```bash
helm dependency update        # 更新所有依赖
helm dependency build         # 重新构建依赖
helm dependency list          # 列出所有依赖
```

#### 3. 在 values.yaml 中配置依赖参数

```yaml
postgresql:
  enabled: true
  auth:
    username: appuser
    password: apppassword
    database: appdb
```

### Helm 私有仓库

#### 1. 使用 Harbor 搭建私有 Chart 仓库

Harbor 自 v1.6 起原生支持 Helm Chart 仓库。

```bash
# 在 Harbor UI 中创建项目，例如：my-charts
# 然后推送 Chart
helm push my-chart-0.1.0.tgz helm-harbor.example.com/my-charts

# 添加私有仓库
helm repo add my-helm https://helm-harbor.example.com/chartrepo/my-charts --username admin --password Harbor12345

# 更新仓库索引
helm repo update

# 安装 Chart
helm install my-release my-helm/my-chart
```

#### 2. 使用 ChartMuseum 搭建私有仓库

```bash
# 安装 ChartMuseum（Docker 方式）
docker run -d -p 8080:8080 \
  -e DEBUG=1 \
  -e STORAGE=local \
  -e STORAGE_PATH=/charts \
  -v $(pwd)/charts:/charts \
  --name chartmuseum \
  chartmuseum/chartmuseum:latest

# 添加仓库
helm repo add my-helm http://localhost:8080

# 推送 Chart
curl --data-binary "@my-chart-0.1.0.tgz" http://localhost:8080/api/charts
```

#### 3. 使用 OCI 仓库（Helm v3 推荐）

Helm v3.8+ 完全支持 OCI（Docker Registry V2 兼容）作为 Chart 仓库：

```bash
# 登录到 OCI 仓库
helm registry login registry.example.com -u admin -p password

# 推送 Chart
helm push my-chart-0.1.0.tgz oci://registry.example.com/myorg

# 拉取 Chart
helm pull oci://registry.example.com/myorg/my-chart --version 0.1.0

# 安装
helm install my-release oci://registry.example.com/myorg/my-chart --version 0.1.0
```

### Helm Hooks

Helm Hooks 允许在 Release 生命周期的特定阶段执行操作：

#### 常用 Hook 类型

| Hook 类型 | 说明 |
|-----------|------|
| `pre-install` | 在 Release 安装前执行 |
| `post-install` | 在 Release 安装后执行 |
| `pre-delete` | 在 Release 卸载前执行 |
| `post-delete` | 在 Release 卸载后执行 |
| `pre-upgrade` | 在 Release 升级前执行 |
| `post-upgrade` | 在 Release 升级后执行 |
| `pre-rollback` | 在 Release 回滚前执行 |
| `post-rollback` | 在 Release 回滚后执行 |
| `test` | 通过 `helm test` 命令触发执行 |

#### 示例：使用 Hook 执行数据库迁移

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: {{ .Release.Name }}-db-migrate
  labels:
    {{- include "java-app.labels" . | nindent 4 }}
  annotations:
    "helm.sh/hook": pre-upgrade,pre-install
    "helm.sh/hook-weight": "-5"
    "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
spec:
  template:
    metadata:
      name: {{ .Release.Name }}-db-migrate
    spec:
      restartPolicy: Never
      containers:
        - name: migrate
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          command: ["/bin/sh", "-c"]
          args:
            - |
              echo "执行数据库迁移..."
              java -jar migrate.jar
```

### Helm Test

Helm Test 用于测试已安装的 Release 是否正常工作。

#### 1. 创建测试 Pod 模板

`templates/tests/test-connection.yaml`：

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: "{{ .Release.Name }}-test-connection"
  labels:
    {{- include "java-app.labels" . | nindent 4 }}
  annotations:
    "helm.sh/hook": test
spec:
  containers:
    - name: wget
      image: busybox
      command: ['wget']
      args: ['{{ .Release.Name }}-{{ .Chart.Name }}:{{ .Values.service.port }}']
  restartPolicy: Never
```

#### 2. 执行测试

```bash
helm test my-release

# 查看测试日志
helm test my-release --logs
```

### Helm 最佳实践

1. **values.yaml 合理设计**
   - 将经常变化的参数（如镜像版本、副本数）放在顶层
   - 将复杂的对象（如 resources、affinity）分组组织
   - 给出合理的默认值

2. **保持 Chart 的可复用性**
   - 模板尽量通用化，通过 values 参数化
   - 使用 `_helpers.tpl` 抽取重复的代码片段
   - 避免在模板中硬编码值

3. **版本管理**
   - 严格遵循语义化版本（SemVer）
   - 每次 Chart 修改都要升级 `version`
   - 应用版本修改要升级 `appVersion`

4. **CI/CD 集成**
   - 将 Chart 与应用代码一同托管在 Git 仓库
   - 使用 CI 工具自动测试和打包 Chart
   - 通过 GitOps 工具（如 ArgoCD、Flux）自动部署

5. **安全建议**
   - 不要在 values.yaml 中存放明文密码
   - 使用 Secret 存储敏感信息
   - 在 Chart 中使用 `required` 或其他方式校验必需参数

### Helm 常见问题

#### Q1: helm install 与 helm upgrade --install 的区别？

- `helm install <release> <chart>`：仅安装，如果 Release 已存在则报错
- `helm upgrade --install <release> <chart>`：如果 Release 不存在则安装，存在则升级

#### Q2: 如何调试 Chart 渲染问题？

```bash
# 模拟安装，输出所有渲染后的资源
helm install my-release ./mychart --dry-run --debug

# 仅渲染模板，不实际安装
helm template my-release ./mychart

# 渲染模板并指定 values
helm template my-release ./mychart -f my-values.yaml
```

#### Q3: 如何在 Chart 中引用其他 Chart 的值？

通过 `requirements` 或 `dependencies` 配置后，可以使用类似 `{{ .Values.postgresql.host }}` 的方式访问。

#### Q4: 如何清理 Helm 释放的所有记录？

```bash
# 卸载并删除所有历史记录
helm uninstall my-release --keep-history=false

# 删除指定 namespace 的所有 release
for r in $(helm list -n <namespace> -q); do helm uninstall $r -n <namespace>; done
```

#### Q5: helm pull 和 helm fetch 的区别？

- Helm v3 中已统一为 `helm pull`
- `helm fetch` 是 Helm v2 的命令，已废弃

### Helm 常用 Chart 推荐

| Chart | 用途 | 仓库 |
|-------|------|------|
| `bitnami/nginx` | Nginx 反向代理 | bitnami |
| `bitnami/mysql` | MySQL 数据库 | bitnami |
| `bitnami/redis` | Redis 缓存 | bitnami |
| `bitnami/postgresql` | PostgreSQL 数据库 | bitnami |
| `bitnami/kafka` | 消息队列 | bitnami |
| `prometheus-community/prometheus` | 监控告警 | prometheus-community |
| `grafana/grafana` | 可视化监控 | grafana |
| `ingress-nginx/ingress-nginx` | Ingress 控制器 | ingress-nginx |
| `argo-cd/argo-cd` | GitOps | argo-cd |
| `jetstack/cert-manager` | 证书管理 | jetstack |

---

## Kubernetes GPU 运维指南

本文档详细介绍 Kubernetes 集群中 GPU 资源的运维管理，包括 GPU 节点配置、调度、使用以及常见问题排查。

### GPU 架构概述

#### NVIDIA GPU 产品线

| 系列 | 定位 | 典型型号 | 显存 | 适用场景 |
|------|------|----------|------|----------|
| **数据中心 GPU** | 高性能计算 | A100, H100, A30 | 40-80GB HBM2e | 深度学习训练、科学计算 |
| **专业可视化** | 图形渲染 | A40, RTX A6000 | 24-48GB | 渲染、图形处理 |
| **消费级** | 开发和测试 | RTX 3090, RTX 4090 | 24GB | 开发测试、小规模训练 |

#### GPU 与 Kubernetes 集成架构

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Kubernetes 集群                               │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────┐      ┌─────────────────┐                      │
│  │   kube-scheduler │ ←─── │   node-driver   │                      │
│  │   (GPU感知调度)   │      │  (注册GPU资源)   │                      │
│  └─────────────────┘      └─────────────────┘                      │
│           ↑                       ↑                                 │
│           │                       │                                 │
│  ┌───────────────────────────────┴─────────────────────────────┐    │
│  │                      GPU Node                                │    │
│  │  ┌───────────┐  ┌───────────┐  ┌───────────┐               │    │
│  │  │ NVIDIA GPU │  │   GPU    │  │   GPU    │               │    │
│  │  │  (CUDA)   │  │  Manager  │  │  Plugin  │               │    │
│  │  │  (cuDNN)  │  │  (nvidia- │  │  (K8s)   │               │    │
│  │  │           │  │   tsm)    │  │          │               │    │
│  │  └───────────┘  └───────────┘  └───────────┘               │    │
│  │        ↑             ↑             ↑                        │    │
│  │        └─────────────┼─────────────┘                        │    │
│  │                      ↓                                       │    │
│  │              ┌───────────────┐                               │    │
│  │              │  Container    │                               │    │
│  │              │  (TensorFlow/ │                               │    │
│  │              │   PyTorch)    │                               │    │
│  │              └───────────────┘                               │    │
│  └──────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────┘
```

### 组件介绍

#### 1. NVIDIA Driver（NVIDIA 驱动）

**作用**：操作系统与 GPU 硬件之间的桥梁，提供 CUDA 运行时环境。

**安装方式**：
```bash
# 方式一：直接安装
wget https://us.download.nvidia.com/XFree86/Linux-x86_64/535.154.05/NVIDIA-Linux-x86_64-535.154.05.run
chmod +x NVIDIA-Linux-x86_64-535.154.05.run
./NVIDIA-Linux-x86_64-535.154.05.run

# 方式二：通过 CUDA Toolkit 安装（推荐）
wget https://developer.download.nvidia.com/compute/cuda/repos/debian12/x86_64/cuda-keyring_1.1-1_all.deb
dpkg -i cuda-keyring_1.1-1_all.deb
apt-get update
apt-get install cuda
```

**验证安装**：
```bash
nvidia-smi
# 输出示例：
# +-----------------------------------------------------------------------------+
# | NVIDIA-SMI 535.154.05   Driver Version: 535.154.05   CUDA Version: 12.2     |
# |-------------------------------+----------------------+----------------------+
# | GPU  Name        Persistence-M| Bus-Id        Disp.A | Volatile Uncorr. ECC |
# | Fan  Temp  Perf  Pwr:Usage/Cap|         Memory-Usage | GPU-Util  Compute M. |
# |===============================+======================+======================|
# |   0  NVIDIA A100-SXM...  Off  | 00000000:00:1E.0 Off |                    0 |
# |  0%   29C    P0    48W / 400W |      0MiB / 40960MiB |      0%      Default |
# +-------------------------------+----------------------+----------------------+
```

#### 2. NVIDIA Container Toolkit（容器工具包）

**作用**：让容器能够访问 GPU 硬件，实现 GPU 的容器化支持。

**安装步骤**：
```bash
# 安装 NVIDIA Container Toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | tee /etc/apt/sources.list.d/nvidia-docker.list

apt-get update
apt-get install -y nvidia-container-toolkit

# 重启 Docker 或 containerd
systemctl restart docker
# 或
systemctl restart containerd
```

**配置 Docker 使用 NVIDIA runtime**：
```bash
# 编辑 /etc/docker/daemon.json
cat > /etc/docker/daemon.json << EOF
{
    "default-runtime": "nvidia",
    "runtimes": {
        "nvidia": {
            "path": "/usr/bin/nvidia-container-runtime",
            "runtimeArgs": []
        }
    }
}
EOF

systemctl restart docker
```

**配置 containerd 使用 NVIDIA runtime**：
```bash
# 编辑 /etc/containerd/config.toml
[plugins."io.containerd.grpc.v1.cri"]
  [plugins."io.containerd.grpc.v1.cri".containerd]
    default_runtime_name = "nvidia"
    [plugins."io.containerd.grpc.v1.cri".containerd.runtimes]
      [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.nvidia]
        runtime_type = "io.containerd.runc.v2"
        privileged_without_host_devices = false
        [plugins."io.containerd.grpc.v1.cri".containerd.runtimes.nvidia.options]
          BinaryName = "/usr/bin/nvidia-container-runtime"

systemctl restart containerd
```

#### 3. NVIDIA Device Plugin（K8s 设备插件）

**作用**：将 GPU 资源暴露给 Kubernetes，实现 GPU 调度。

**安装方式**：
```bash
# 方式一：直接部署 DaemonSet
kubectl apply -f https://raw.githubusercontent.com/NVIDIA/k8s-device-plugin/v0.14.5/nvidia-device-plugin.yml

# 方式二：使用 Helm
helm repo add nvdp https://nvidia.github.io/k8s-device-plugin
helm repo update
helm install nvidia-device-plugin nvdp/nvidia-device-plugin \
    --set config.version=v1 \
    --set config.name=nvidia-device-plugin-config
```

**验证安装**：
```bash
# 检查 DaemonSet 运行状态
kubectl get pods -n kube-system -l name=nvidia-device-plugin

# 检查节点 GPU 资源
kubectl describe node <gpu-node> | grep -A 5 nvidia.com
# 输出示例：
#  nvidia.com/gpu:          4
#  nvidia.com/gpu:          1
#  nvidia.com/gpu-memory:   40000Mi
```

#### 4. NVIDIA GPU Operator（GPU 运维运营商）

**作用**：一键部署和管理所有 GPU 相关组件（Driver、Device Plugin、DCGM、Container Toolkit 等）。

**安装步骤**：
```bash
# 添加 NVIDIA Helm 仓库
helm repo add nvidia https://nvidia.github.io/gpu-operator

# 创建 namespace
kubectl create namespace gpu-operator

# 安装 GPU Operator
helm install gpu-operator nvidia/gpu-operator \
    --namespace gpu-operator \
    --set operator.defaultRuntime=containerd \
    --set driver.version=535.154.05 \
    --set toolkit.version=v0.14.5
```

**GPU Operator 组件**：
```
┌─────────────────────────────────────────────────────────────┐
│                 GPU Operator                                │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────────┐  ┌─────────────────┐                  │
│  │ NVIDIA Driver    │  │  NVIDIA Device  │                  │
│  │ DaemonSet        │  │  Plugin         │                  │
│  │ (自动安装驱动)    │  │  (资源暴露)      │                  │
│  └─────────────────┘  └─────────────────┘                  │
│                                                              │
│  ┌─────────────────┐  ┌─────────────────┐                  │
│  │ NVIDIA Container │  │    DCGM         │                  │
│  │ Toolkit         │  │  Exporter       │                  │
│  │ (容器运行时支持)  │  │  (监控采集)      │                  │
│  └─────────────────┘  └─────────────────┘                  │
│                                                              │
│  ┌─────────────────┐  ┌─────────────────┐                  │
│  │    Node Feature │  │    GPU Feature  │                  │
│  │    Discovery    │  │    Discovery    │                  │
│  │  (节点特性发现)   │  │  (GPU特性发现)   │                  │
│  └─────────────────┘  └─────────────────┘                  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

### GPU 节点配置

#### 节点打标签

```bash
# 打上 GPU 标签
kubectl label nodes <node-name> nvidia.com/gpu=true

# 打上 GPU 型号标签（用于调度特定型号）
kubectl label nodes <node-name> nvidia.com/gpu.product=NVIDIA-A100-SXM4-40GB

# 查看 GPU 节点标签
kubectl get nodes -l nvidia.com/gpu=true --show-labels
```

#### 调度配置

**示例：Pod 调度到 GPU 节点**

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: gpu-pod
spec:
  # 方式一：节点选择器
  nodeSelector:
    nvidia.com/gpu: "true"
  
  # 方式二：资源请求
  containers:
  - name: gpu-container
    image: nvidia/cuda:12.0-base
    resources:
      limits:
        nvidia.com/gpu: 1  # 请求 1 个 GPU
    command: ["nvidia-smi"]
```

---

### GPU 应用开发

#### 基础 CUDA 应用

**Dockerfile 示例**：

```dockerfile
FROM nvidia/cuda:12.0.0-runtime-ubuntu22.04

# 设置环境变量
ENV CUDA_HOME=/usr/local/cuda
ENV PATH=${CUDA_HOME}/bin:${PATH}
ENV LD_LIBRARY_PATH=${CUDA_HOME}/lib64:${LD_LIBRARY_PATH}

# 安装 Python 和深度学习框架
RUN apt-get update && apt-get install -y \
    python3.10 \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*

# 安装 PyTorch（GPU 版本）
RUN pip3 install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu118

WORKDIR /app
COPY . .
CMD ["python3", "train.py"]
```

**构建并推送镜像**：
```bash
docker build -t my-gpu-app:v1.0 .
docker push my-gpu-app:v1.0
```

#### 深度学习训练任务

**PyTorch 分布式训练 YAML**：

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: pytorch-training
spec:
  replicas: 2
  selector:
    matchLabels:
      app: pytorch-training
  template:
    metadata:
      labels:
        app: pytorch-training
    spec:
      restartPolicy: Always
      # 调度到 GPU 节点
      nodeSelector:
        nvidia.com/gpu: "true"
      # 容忍 GPU 节点污点
      tolerations:
      - key: "nvidia.com/gpu"
        operator: "Exists"
        effect: "NoSchedule"
      containers:
      - name: pytorch
        image: pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime
        env:
        - name: WORLD_SIZE
          value: "2"
        - name: MASTER_ADDR
          value: "pytorch-master"
        - name: MASTER_PORT
          value: "29500"
        resources:
          limits:
            nvidia.com/gpu: 1
        command:
        - python3
        - /workspace/distributed_training.py
        volumeMounts:
        - name: training-data
          mountPath: /data
      volumes:
      - name: training-data
        persistentVolumeClaim:
          claimName: training-data-pvc
```

#### TensorFlow 训练任务

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: tensorflow-training-job
spec:
  parallelism: 4  # 并行度
  completions: 4  # 总任务数
  backoffLimit: 2
  template:
    spec:
      restartPolicy: OnFailure
      nodeSelector:
        nvidia.com/gpu: "true"
      tolerations:
      - key: "nvidia.com/gpu"
        operator: "Exists"
        effect: "NoSchedule"
      containers:
      - name: tensorflow
        image: tensorflow/tensorflow:2.13.0-gpu
        resources:
          limits:
            nvidia.com/gpu: 1
        command:
        - python
        - /workspace/train.py
        - --epochs=100
        - --batch-size=256
```

---

### GPU 资源管理

#### 显存调度

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: gpu-memory-request
spec:
  containers:
  - name: cuda-app
    image: nvidia/cuda:12.0-runtime
    resources:
      limits:
        nvidia.com/gpu: 1
        nvidia.com/gpu.memory: "16Gi"  # 请求 16GB 显存
      requests:
        nvidia.com/gpu: 1
        nvidia.com/gpu.memory: "8Gi"    # 最少需要 8GB
```

#### GPU 共享（Time-Slicing）

允许多个容器共享同一个物理 GPU：

```yaml
# 配置 GPU 共享策略
apiVersion: v5nvidia.com/v1
kind: ClusterPolicy
metadata:
  name: gpu-operator
spec:
  devicePlugin:
    config:
      name: nvidia-device-plugin-config
      data:
        # 默认共享配置：4 个容器共享 1 个 GPU
        config:
          default: |
            resources:
              - name: default
                replicas: 4
```

```yaml
# Pod 使用共享 GPU
apiVersion: v1
kind: Pod
metadata:
  name: shared-gpu-pod
spec:
  containers:
  - name: inference
    image: my-inference-server:v1
    resources:
      limits:
        nvidia.com/gpu: "1"  # 使用 1/4 的 GPU 时间片
```

#### MIG（多实例 GPU）

NVIDIA A100 支持 MIG 模式，将物理 GPU 划分为多个独立实例：

```bash
# 查看 MIG 模式
nvidia-smi -L

# 启用 MIG 模式（需要驱动支持）
# 编辑 /etc/nvidia/gridd.conf 或使用 nvidia-container-toolkit

# 创建 MIG 实例
nvidia-smi -i 0 mig -cgi 19,19,19  # 创建 3 个 19g.5gb 实例
```

**K8s 调度 MIG 实例**：

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: mig-pod
spec:
  containers:
  - name: cuda-app
    image: nvidia/cuda:11.0-runtime
    resources:
      limits:
        nvidia.com/mig-19g.5gb: 1  # 调度到 19GB MIG 实例
```

---

### GPU 监控

#### DCGM（Data Center GPU Manager）

**安装**：
```bash
# 通过 GPU Operator 安装
helm install gpu-operator nvidia/gpu-operator \
    --set dcgm.enabled=true \
    --set dcgmExporter.enabled=true
```

**常用监控指标**：

| 指标名 | 说明 |
|--------|------|
| `DCGM_FI_DEV_GPU_UTIL` | GPU 利用率 |
| `DCGM_FI_DEV_MEM_COPY_UTIL` | 显存带宽利用率 |
| `DCGM_FI_DEV_FB_USED` | 显存使用量 |
| `DCGM_FI_DEV_FB_FREE` | 显存剩余量 |
| `DCGM_FI_DEV_TEMP` | GPU 温度 |
| `DCGM_FI_DEV_POWER_USAGE` | GPU 功耗 |
| `DCGM_FI_DEV_ECC_SBE` | 单比特 ECC 错误 |
| `DCGM_FI_DEV_ECC_DBE` | 双比特 ECC 错误 |

**Prometheus 查询示例**：

```promql
# GPU 利用率
DCGM_FI_DEV_GPU_UTIL{instance="gpu-node-1"}

# 显存使用
DCGM_FI_DEV_FB_USED / DCGM_FI_DEV_FB_FREE

# GPU 温度告警
DCGM_FI_DEV_TEMP > 80
```

#### 自定义监控脚本

```bash
#!/bin/bash
# gpu-monitor.sh - GPU 监控脚本

while true; do
    # 获取 GPU 信息
    nvidia-smi --query-gpu=index,name,temperature.gpu,utilization.gpu,utilization.memory,memory.used,memory.total,power.draw \
        --format=csv,noheader,nounits
    
    # 输出到 Prometheus 格式
    echo "# HELP nvidia_gpu_temperature GPU temperature in Celsius"
    echo "# TYPE nvidia_gpu_temperature gauge"
    
    sleep 5
done
```

---

### GPU 问题排查

#### 常见问题汇总

| 问题现象 | 可能原因 | 解决方案 |
|----------|----------|----------|
| `nvidia-smi: command not found` | NVIDIA 驱动未安装 | 安装 NVIDIA 驱动 |
| `couldn't get gpu resources` | Device Plugin 未运行 | 检查 Device Plugin Pod |
| `NVIDIA-SMI has failed` | 驱动与 CUDA 版本不匹配 | 重新安装匹配的驱动 |
| GPU OOM | 显存不足 | 减少 batch size 或请求更多显存 |
| Pod 无法调度到 GPU 节点 | 节点无 GPU 资源 | 添加 GPU 节点或启用 GPU 共享 |
| 容器内无法访问 GPU | runtime 配置错误 | 检查 Docker/containerd 配置 |

#### 问题排查流程

**Step 1：检查节点层面**

```bash
# 1. 检查 NVIDIA 驱动
nvidia-smi
# 预期：显示 GPU 信息表格
# 异常：command not found 或权限错误

# 2. 检查 CUDA 版本
nvcc --version
# 预期：显示 CUDA 版本
# 异常：command not found

# 3. 检查 GPU 状态
nvidia-smi -L                          # 列出所有 GPU
nvidia-smi -q                          # 详细查询
nvidia-smi -i 0 --query-gpu=* --format=csv  # 查询特定 GPU
```

**Step 2：检查容器运行时**

```bash
# 1. 检查 nvidia-container-runtime 是否安装
which nvidia-container-runtime

# 2. 检查 Docker/containerd 配置
cat /etc/docker/daemon.json | grep nvidia
# 或
cat /etc/containerd/config.toml | grep nvidia

# 3. 测试容器内 GPU 访问
docker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvidia-smi
```

**Step 3：检查 Kubernetes 层面**

```bash
# 1. 检查 Device Plugin 是否运行
kubectl get pods -n kube-system -l app=nvidia-device-plugin

# 2. 检查 Device Plugin 日志
kubectl logs -n kube-system -l app=nvidia-device-plugin

# 3. 检查节点 GPU 资源
kubectl describe node <node-name> | grep -E "nvidia|gpu"

# 4. 检查 Pod 事件
kubectl describe pod <pod-name>
kubectl get events --field-selector involvedObject.name=<pod-name>
```

**Step 4：检查 Pod 调度**

```bash
# 1. Pod 是否成功调度
kubectl get pod <pod-name> -o wide

# 2. 调度失败原因
kubectl describe pod <pod-name> | grep -A 10 "Events:"

# 3. 检查 GPU 节点资源
kubectl describe node <gpu-node> | grep -A 5 "Allocated resources"
```

#### 驱动问题排查

**问题：驱动加载失败**

```bash
# 检查驱动模块
lsmod | grep nvidia

# 手动加载驱动
modprobe nvidia

# 查看 dmesg 日志
dmesg | grep -i nvidia

# 检查驱动版本匹配
cat /proc/driver/nvidia/version
```

**问题：CUDA 版本不兼容**

```bash
# 检查驱动支持的 CUDA 版本
nvidia-smi | grep "CUDA Version"

# 检查容器内 CUDA 版本
docker run --rm --gpus all nvidia/cuda:12.0.0-base-ubuntu22.04 nvcc --version

# 常见版本对应关系
# Driver 535.x → CUDA 12.x
# Driver 525.x → CUDA 11.8/12.x
# Driver 470.x → CUDA 11.4
```

#### 显存问题排查

**问题：GPU OOM（显存不足）**

```bash
# 1. 检查显存使用情况
nvidia-smi
# 或
nvidia-smi -i 0 --query-gpu=memory.used,memory.total --format=csv

# 2. 查看占用显存的进程
nvidia-smi pmon -c 1

# 3. 查看容器内显存限制
docker stats <container-id>

# 4. Kubernetes Pod 显存限制调整
kubectl patch deployment <name> -p '{"spec":{"template":{"spec":{"containers":[{"name":"<container>","resources":{"limits":{"nvidia.com/gpu-memory":"32Gi"}}}]}}}}'
```

**问题：显存泄漏**

```bash
# 1. 持续监控显存使用
watch -n 1 nvidia-smi

# 2. 检查进程显存占用
nvidia-smi pmon

# 3. 检查是否有进程未正确释放显存
nvidia-smi | grep -A 100 " Processes:"

# 4. 重启 Pod 释放显存
kubectl delete pod <pod-name>
```

#### 调度问题排查

**问题：Pod 无法调度到 GPU 节点**

```bash
# 1. 检查节点是否有 GPU 标签
kubectl get nodes --show-labels | grep gpu

# 2. 添加 GPU 标签
kubectl label nodes <node> nvidia.com/gpu=true

# 3. 检查资源是否足够
kubectl describe node <node> | grep -A 10 "Allocated resources"

# 4. 检查是否存在污点
kubectl describe node <node> | grep Taints

# 5. 添加容忍
kubectl taint nodes <node> nvidia.com/gpu:NoSchedule-
```

**问题：GPU 资源争用**

```bash
# 1. 查看 GPU 使用情况
kubectl top pods -l app=gpu-app

# 2. 配置资源配额
kubectl apply -f - <<EOF
apiVersion: v1
kind: ResourceQuota
metadata:
  name: gpu-quota
spec:
  hard:
    nvidia.com/gpu: "4"
EOF

# 3. 使用 LimitRange 限制 Pod GPU 请求
kubectl apply -f - <<EOF
apiVersion: v1
kind: LimitRange
metadata:
  name: gpu-limit-range
spec:
  limits:
  - max:
      nvidia.com/gpu: 2
    default:
      nvidia.com/gpu: 1
    defaultRequest:
      nvidia.com/gpu: 1
    type: Container
EOF
```

#### 网络问题（多节点训练）

**问题：分布式训练通信失败**

```bash
# 1. 检查节点间网络
ping <node-ip>

# 2. 检查 NCCL 通信
# 在容器内执行
python -c "import torch; print(torch.cuda.nccl.version())"

# 3. 检查 NCCL 调试日志
NCCL_DEBUG=INFO python train.py

# 4. 常见 NCCL 错误
# NCCL WARN Cuda Failure: 检查 GPU 直接通信 (NVLink)
# NCCL WARN Connect Failed: 检查网络配置
```

---

### GPU 最佳实践

#### 1. 开发阶段

```bash
# 使用 nvidia-docker 本地测试
nvidia-docker run --rm -it \
    -v $(pwd):/workspace \
    -w /workspace \
    pytorch/pytorch:2.0.1-cuda11.7-cudnn8-runtime \
    python train.py
```

#### 2. 镜像优化

```dockerfile
# 多阶段构建，减少镜像体积
FROM nvidia/cuda:12.0.0-devel-ubuntu22.04 AS builder

WORKDIR /build
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

FROM nvidia/cuda:12.0.0-runtime-ubuntu22.04

COPY --from=builder /usr/local/lib/python3.10/dist-packages /usr/local/lib/python3.10/dist-packages
COPY --from=builder /workspace /workspace

WORKDIR /workspace
CMD ["python", "train.py"]
```

#### 3. 资源请求建议

```yaml
resources:
  limits:
    nvidia.com/gpu: 1
    nvidia.com/gpu.memory: "16Gi"  # 预留显存
  requests:
    nvidia.com/gpu: 1
    memory: "8Gi"                   # CPU 内存也要匹配
    cpu: "4"                        # 预留 CPU 资源
```

#### 4. 健康检查

```yaml
livenessProbe:
  exec:
    command:
    - nvidia-smi
  initialDelaySeconds: 60
  periodSeconds: 30

readinessProbe:
  exec:
    command:
    - nvidia-smi
    - --query-gpu=utilization.gpu
    - --format=csv,noheader,nounits
    - | awk '$1 < 100 {exit 0} {exit 1}'
  initialDelaySeconds: 30
  periodSeconds: 10
```

---

### 常用命令速查

```bash
# 节点层面
nvidia-smi                                    # 查看 GPU 状态
nvidia-smi -L                                 # 列出所有 GPU
nvidia-smi -i 0 -q                            # 查看特定 GPU 详情
nvidia-smi pmon                               # 监控进程
nvidia-smi dmon                               # 监控设备
nvidia-smi nvlink                             # 查看 NVLink 状态

# 容器层面
docker run --gpus all <image> nvidia-smi      # 测试容器 GPU
docker run --gpus '"device=0"' <image>       # 指定 GPU
nvidia-container-cli info                    # 查看容器 GPU 信息

# Kubernetes 层面
kubectl get nodes -l nvidia.com/gpu=true      # 列出 GPU 节点
kubectl top nodes -l nvidia.com/gpu=true      # 查看 GPU 节点资源
kubectl debug node/<node> --image=nvidia/cuda # 节点调试

# GPU Operator
helm upgrade --install gpu-operator nvidia/gpu-operator -n gpu-operator
kubectl get clusterpolicies.nvidia.com       # 查看集群 GPU 策略
```

---

### 版本兼容性对照表

| NVIDIA 驱动 | CUDA 版本 | Kubernetes Device Plugin | PyTorch | TensorFlow |
|-------------|-----------|--------------------------|---------|------------|
| 535.x | 12.x | v0.14.x | 2.0+ | 2.13+ |
| 525.x | 11.8/12.x | v0.13.x | 1.13+ | 2.11+ |
| 470.x | 11.4 | v0.12.x | 1.10+ | 2.9+ |

> **注意**：始终使用官方兼容性矩阵确保各组件版本匹配。访问 [NVIDIA CUDA 文档](https://docs.nvidia.com/deploy/cuda-compatibility/) 获取最新兼容性信息。
