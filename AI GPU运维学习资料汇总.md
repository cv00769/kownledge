# AI GPU 集群运维工程师 - 学习资料汇总

> 本文档汇总 AI GPU 运维工程师学习所需的所有资源链接，包括官方文档、教程、视频、实战项目等。

---

## 一、Linux 运维资料

### 1.1 Linux 命令行

| 资源 | 链接 | 类型 |
|------|------|------|
| Linux 命令大全 | https://www.linuxcool.com/ | 在线手册 |
|鸟哥的 Linux 私房菜 | https://linux.vbird.org/ | 书籍 |
| Linux 命令索引 | https://www.commandlinux.com/ | 参考手册 |
| explainshell.com | https://explainshell.com/ | 命令解释 |

### 1.2 Shell 脚本

| 资源 | 链接 | 说明 |
|------|------|------|
| Bash 脚本教程 | https://ryanstutorials.net/bash-scripting-tutorial/ | 入门教程 |
| Advanced Bash-Scripting | https://tldp.org/LDP/abs/html/ | 进阶指南 |
| ShellCheck | https://www.shellcheck.net/ | 脚本检查工具 |

---

## 二、Python 运维资料

### 2.1 Python 基础

| 资源 | 链接 | 说明 |
|------|------|------|
| Python 官方文档 | https://docs.python.org/3/ | 官方文档 |
| Python 教程 | https://docs.python.org/3/tutorial/ | 入门教程 |
| subprocess 模块文档 | https://docs.python.org/3/library/subprocess.html | 必学模块 |
| Real Python | https://realpython.com/ | 高质量教程 |

### 2.2 Prometheus 客户端

| 资源 | 链接 | 说明 |
|------|------|------|
| prometheus_client | https://github.com/prometheus/client_python | Python 客户端 |
| Prometheus 文档 | https://prometheus.io/docs/introduction/overview/ | 官方文档 |

---

## 三、GPU/CUDA 资料

### 3.1 官方文档

| 资源 | 链接 | 说明 |
|------|------|------|
| NVIDIA 文档门户 | https://docs.nvidia.com/ | 全系列文档 |
| CUDA Toolkit 文档 | https://docs.nvidia.com/cuda/ | CUDA 编程 |
| CUDA C++ 编程指南 | https://docs.nvidia.com/cuda/cuda-c-programming-guide/ | 核心教程 |
| GPU 技术博客 | https://developer.nvidia.com/blog/ | 最新技术 |

### 3.2 版本兼容性

| 资源 | 链接 | 说明 |
|------|------|------|
| CUDA 兼容性文档 | https://docs.nvidia.com/deploy/cuda-compatibility/ | 版本兼容 |
| CUDA 版本列表 | https://developer.nvidia.com/cuda-toolkit-archive | 历史版本下载 |
| cuDNN 下载 | https://developer.nvidia.com/cudnn | cuDNN 下载 |

### 3.3 GPU 架构

| 资源 | 链接 | 说明 |
|------|------|------|
| Ampere 架构白皮书 | https://resources.nvidia.com/en-us-grace-cpu/nvidia-ampere-gpu-architecture | A100 架构 |
| Hopper 架构白皮书 | https://resources.nvidia.com/en-us-grace-cpu/nvidia-hopper-gpu-architecture | H100 架构 |
| CUDA C++ 最佳实践 | https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/ | 性能优化 |

---

## 四、NVIDIA 生态栈资料

### 4.1 DCGM

| 资源 | 链接 | 说明 |
|------|------|------|
| DCGM 官方文档 | https://docs.nvidia.com/datacenter/dcgm/ | 监控工具 |
| DCGM Exporter GitHub | https://github.com/NVIDIA/dcgm-exporter | Prometheus 集成 |
| DCGM User Guide | https://docs.nvidia.com/datacenter/dcgm/user-guide/ | 使用指南 |

### 4.2 GPU Operator

| 资源 | 链接 | 说明 |
|------|------|------|
| GPU Operator 文档 | https://docs.nvidia.com/datacenter/dcgm/user-guide/feature-overview.html#gpu-operator | 官方文档 |
| GPU Operator Helm | https://ngc.nvidia.com/helm/nvidia/gpu-operator | Helm 仓库 |
| GPU Operator GitHub | https://github.com/NVIDIA/gpu-operator | 源码 |

### 4.3 NVIDIA Container Toolkit

| 资源 | 链接 | 说明 |
|------|------|------|
| 官方文档 | https://docs.nvidia.com/datacenter/driver-container-toolkit/ | 容器工具 |
| 安装指南 | https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/install-guide.html | 安装教程 |

### 4.4 TensorRT

| 资源 | 链接 | 说明 |
|------|------|------|
| TensorRT 文档 | https://docs.nvidia.com/deeplearning/tensorrt/ | 官方文档 |
| TensorRT 下载 | https://developer.nvidia.com/tensorrt/download | 下载地址 |
| TensorRT 教程 | https://docs.nvidia.com/deeplearning/tensorrt/quick-start-guide/ | 快速入门 |

---

## 五、Kubernetes GPU 资料

### 5.1 Kubernetes 基础

| 资源 | 链接 | 说明 |
|------|------|------|
| Kubernetes 官方文档 | https://kubernetes.io/zh/docs/home/ | 中文文档 |
| Kubernetes 权威指南 | https://kubernetes.feisky.xyz/ | 进阶教程 |
| kubectl 备忘单 | https://kubernetes.io/zh/docs/reference/kubectl/quick-reference/ | 命令速查 |
| K8s 示例仓库 | https://github.com/openshift-evangelists/k8s-runtimes | 示例代码 |

### 5.2 K8s GPU 调度

| 资源 | 链接 | 说明 |
|------|------|------|
| Kubernetes GPU 调度 | https://docs.nvidia.com/datacenter/kubernetes/gpu-operator/ | 官方指南 |
| device-plugin 文档 | https://kubernetes.io/zh/docs/tasks/manage-gpus/scheduling-gpus/ | K8s GPU |
| K8s Device Plugin | https://github.com/NVIDIA/k8s-device-plugin | NVIDIA 设备插件 |

### 5.3 MIG 资料

| 资源 | 链接 | 说明 |
|------|------|------|
| MIG 官方文档 | https://docs.nvidia.com/datacenter/tesla/mig-user-guide/ | 用户指南 |
| MIG 监控 | https://docs.nvidia.com/datacenter/dcgm/user-guide/feature-overview.html#mig-monitoring | 监控 MIG |

### 5.4 Volcano 调度器

| 资源 | 链接 | 说明 |
|------|------|------|
| Volcano GitHub | https://github.com/volcano-sh/volcano | 官方仓库 |
| Volcano 文档 | https://volcano.sh/zh/docs/ | 中文文档 |

---

## 六、大模型部署资料

### 6.1 vLLM

| 资源 | 链接 | 说明 |
|------|------|------|
| vLLM 官方文档 | https://docs.vllm.ai/ | 官方文档 |
| vLLM GitHub | https://github.com/vllm-project/vllm | 源码仓库 |
| vLLM 博客 | https://blog.vllm.ai/ | 技术博客 |
| HuggingFace 集成 | https://docs.vllm.ai/en/latest/models/supported_models.html | 支持模型 |

### 6.2 TGI (Text Generation Inference)

| 资源 | 链接 | 说明 |
|------|------|------|
| TGI GitHub | https://github.com/huggingface/text-generation-inference | 源码仓库 |
| TGI 文档 | https://huggingface.co/docs/text-generation-inference | 官方文档 |
| 模型列表 | https://huggingface.co/docs/text-generation-inference/supported_models | 支持模型 |

### 6.3 SGLang

| 资源 | 链接 | 说明 |
|------|------|------|
| SGLang GitHub | https://github.com/sgl-project/sglang | 源码仓库 |
| SGLang 文档 | https://docs.sglang.ai/ | 官方文档 |

### 6.4 LMDeploy

| 资源 | 链接 | 说明 |
|------|------|------|
| LMDeploy GitHub | https://github.com/InternLM/lmdeploy | 源码仓库 |
| LMDeploy 文档 | https://lmdeploy.readthedocs.io/ | 官方文档 |

### 6.5 模型量化

| 资源 | 链接 | 说明 |
|------|------|------|
| AWQ 量化 | https://github.com/mit-han-lab/llm-awq | 量化工具 |
| GPTQ 量化 | https://github.com/AutoGPTQ/AutoGPTQ | 量化工具 |
| bitsandbytes | https://github.com/TimDettmers/bitsandbytes | 8-bit 量化 |

---

## 七、监控可观测资料

### 7.1 Prometheus

| 资源 | 链接 | 说明 |
|------|------|------|
| Prometheus 官方文档 | https://prometheus.io/docs/prometheus/latest/getting_started/ | 入门教程 |
| Prometheus 演练场 | https://prometheus.io/docs/introduction/getting_started/ | 官方教程 |
| Node Exporter | https://github.com/prometheus/node_exporter | 节点监控 |

### 7.2 Grafana

| 资源 | 链接 | 说明 |
|------|------|------|
| Grafana 官方文档 | https://grafana.com/docs/ | 官方文档 |
| Grafana Dashboard 市场 | https://grafana.com/grafana/dashboards | 预制面板 |
| GPU Dashboard | https://grafana.com/grafana/dashboards/12478 | NVIDIA GPU |

### 7.3 Alertmanager

| 资源 | 链接 | 说明 |
|------|------|------|
| Alertmanager 文档 | https://prometheus.io/docs/alerting/latest/alertmanager/ | 告警配置 |
| 钉钉告警配置 | https://www.prometei.wiki/pages/alertmanager-dingtalk.html | 企业微信 |

### 7.4 日志收集

| 资源 | 链接 | 说明 |
|------|------|------|
| Loki 官方文档 | https://grafana.com/docs/loki/ | 日志系统 |
| ELK 官方文档 | https://www.elastic.co/guide/index.html | ELK 栈 |

---

## 八、网络资料

### 8.1 RDMA

| 资源 | 链接 | 说明 |
|------|------|------|
| RDMA 官方文档 | https://docs.nvidia.com/networking/category/rdma | NVIDIA RDMA |
| RDMA 技术白皮书 | https://www.mellanox.com/rdma-made-easy | 入门指南 |
| RoCE vs IB | https://www.mellanox.com/blog/tag/rdma-over-converged-ethernet | 协议对比 |

### 8.2 NCCL

| 资源 | 链接 | 说明 |
|------|------|------|
| NCCL 官方文档 | https://docs.nvidia.com/deeplearning/nccl/ | 官方文档 |
| NCCL GitHub | https://github.com/NVIDIA/nccl | 源码仓库 |
| NCCL Tests | https://github.com/NVIDIA/nccl-tests | 性能测试 |
| NCCL 调试指南 | https://docs.nvidia.com/deeplearning/nccl/user-guide/docs/troubleshooting.html | 故障排查 |

### 8.3 网络测试工具

| 资源 | 链接 | 说明 |
|------|------|------|
| ibverbs tools | https://linux.die.net/man/8/ib_write_bw | IB 带宽测试 |
| perfbook 网络章节 | https://manpages.ubuntu.com/manpages/jammy/man8/ib_write_lat.8.html | 延迟测试 |

---

## 九、分布式训练资料

### 9.1 DeepSpeed

| 资源 | 链接 | 说明 |
|------|------|------|
| DeepSpeed 官方文档 | https://www.deepspeed.ai/ | 官方文档 |
| DeepSpeed GitHub | https://github.com/microsoft/DeepSpeed | 源码仓库 |
| DeepSpeed 教程 | https://www.deepspeed.ai/tutorials/ | 入门教程 |

### 9.2 Megatron-LM

| 资源 | 链接 | 说明 |
|------|------|------|
| Megatron-LM GitHub | https://github.com/NVIDIA/Megatron-LM | 源码仓库 |
| NVIDIA 训练文档 | https://docs.nvidia.com/deeplearning/performance/dl-performance-datacenter/index.html | 性能优化 |

### 9.3 FSDP

| 资源 | 链接 | 说明 |
|------|------|------|
| PyTorch FSDP 教程 | https://pytorch.org/tutorials/intermediate/FSDP_tutorial.html | 官方教程 |
| FSDP 文档 | https://pytorch.org/docs/stable/fsdp.html | API 文档 |

---

## 十、云厂商 GPU 资料

### 10.1 阿里云

| 资源 | 链接 | 说明 |
|------|------|------|
| 阿里云 GPU 产品 | https://help.aliyun.com/zh/gpu/ | 产品文档 |
| ACK GPU 调度 | https://help.aliyun.com/zh/ack/ack-managed-and-ack-dedicated/user-guide/use-gpu-nodes-in ACK-managed-node-pools | K8s GPU |
| PAI 机器学习平台 | https://help.aliyun.com/zh/pai/ | 训练平台 |

### 10.2 腾讯云

| 资源 | 链接 | 说明 |
|------|------|------|
| 腾讯云 GPU | https://cloud.tencent.com/document/product/560 | 产品文档 |
| TKE GPU | https://cloud.tencent.com/document/product/457/58172 | K8s GPU |

### 10.3 火山引擎

| 资源 | 链接 | 说明 |
|------|------|------|
| 火山引擎 VKE | https://www.volcengine.com/docs/6396/68993 | 容器服务 |
| 机器学习平台 | https://www.volcengine.com/product/machine-learning | 训练平台 |

---

## 十一、实战项目资源

### 11.1 开源项目

| 项目 | 链接 | 说明 |
|------|------|------|
| GPU Operator | https://github.com/NVIDIA/gpu-operator | K8s GPU 管理 |
| DCGM Exporter | https://github.com/NVIDIA/dcgm-exporter | GPU 监控 |
| vLLM | https://github.com/vllm-project/vllm | 推理服务 |
| TGI | https://github.com/huggingface/text-generation-inference | 推理服务 |
| Volcano | https://github.com/volcano-sh/volcano | AI 调度器 |

### 11.2 练习环境

| 资源 | 链接 | 说明 |
|------|------|------|
| Google Colab | https://colab.research.google.com/ | 免费 GPU |
| Kaggle Notebooks | https://www.kaggle.com/notebooks | 免费 GPU |
| 阿里云 GPU 试用 | https://free.aliyun.com/ | 免费试用 |
| 腾讯云 GPU 试用 | https://cloud.tencent.com/act/free | 免费试用 |

---

## 十二、面试准备资源

### 12.1 面试题库

| 资源 | 链接 | 说明 |
|------|------|------|
| GPU 运维面试题 | 参考本文档第十一章 | 专项面试题 |
| K8s 面试题 | https://kubernetes.io/zh/docs/tasks/job/ | K8s 基础 |
| LeetCode 热题 100 | https://leetcode.cn/problemset/hot-100/ | 算法题 |

### 12.2 系统设计

| 资源 | 链接 | 说明 |
|------|------|------|
| 系统设计入门 | https://github.com/donnemartin/system-design-primer | 系统设计 |
| SRE 面试 | https://sre.google/solution-category/interview-prep/ | Google SRE |

---

## 十三、技术博客

### 13.1 NVIDIA 博客

| 资源 | 链接 |
|------|------|
| NVIDIA 开发者博客 | https://developer.nvidia.com/blog/ |
| GPU 技术博客 | https://developer.nvidia.com/blog/category/gpu-computing/ |
| 深度学习博客 | https://developer.nvidia.com/blog/category/deep-learning/ |

### 13.2 社区博客

| 资源 | 链接 | 说明 |
|------|------|------|
| Towards Data Science | https://towardsdatascience.com/ | Medium 博客 |
| AI 基础设施 | https://www.eleuther.ai/ | AI 研究 |
| Lil'Log | https://lilianweng.github.io/ | 技术深度文 |

### 13.3 中文技术博客

| 资源 | 链接 | 说明 |
|------|------|------|
| 知乎 AI 基础设施 | https://www.zhihu.com/topic/301766 | 中文社区 |
| 掘金 AI | https://juejin.cn/tag/AI | 技术文章 |
| 腾讯云开发者社区 | https://cloud.tencent.com/developer | 技术文章 |

---

## 十四、视频教程

### 14.1 中文视频

| 资源 | 链接 | 说明 |
|------|------|------|
| B 站 K8s 教程 | https://www.bilibili.com/video/BV1Tg411X7uK/ | K8s 入门 |
| B 站 GPU 运维 | 搜索 "GPU 运维" | GPU 管理 |
| B 站 vLLM 部署 | 搜索 "vLLM 部署" | 推理部署 |

### 14.2 英文视频

| 资源 | 链接 | 说明 |
|------|------|------|
| NVIDIA GTC | https://www.nvidia.com/gtc/ | 官方大会 |
| YouTube NVIDIA | https://www.youtube.com/@NVIDIA | 官方视频 |
| Coursera HPC | https://www.coursera.org/specializations/hpc | 高性能计算 |

---

## 十五、工具合集

### 15.1 GPU 监控工具

| 工具 | 链接 | 说明 |
|------|------|------|
| nvidia-smi | 系统自带 | 基础监控 |
| DCGM | https://docs.nvidia.com/datacenter/dcgm/ | 专业监控 |
| gstats | https://github.com/accel-sim/gstats | GPU 统计 |
| gpustat | https://github.com/wookayin/gpustat | 终端监控 |

### 15.2 调试工具

| 工具 | 链接 | 说明 |
|------|------|------|
| NVIDIA Nsight | https://developer.nvidia.com/tools-visualization-systems | 性能分析 |
| CUDA-GDB | https://docs.nvidia.com/cuda/cuda-gdb/ | GPU 调试 |
| Compute Sanitizer | https://docs.nvidia.com/compute-sanitizer/ | 内存检查 |

### 15.3 运维脚本

| 工具 | 链接 | 说明 |
|------|------|------|
| NVIDIA GPU Cloud Scripts | https://ngc.nvidia.com/resources | 官方脚本 |
| GPU Exporter Template | https://github.com/utkuozdmengn/gpu-exporter | Prometheus 模板 |

---

## 十六、认证与培训

### 16.1 NVIDIA 认证

| 认证 | 链接 | 说明 |
|------|------|------|
| NVIDIA DLI | https://www.nvidia.com/en-us/deep-learning-ai/education/ | 深度学习学院 |
| Qwiklabs GPU | https://www.qwiklabs.com/search?q=gpu | 实验课程 |

### 16.2 云厂商认证

| 认证 | 链接 | 说明 |
|------|------|------|
| 阿里云 ACE | https://help.aliyun.com/zh/certification/ | 架构师认证 |
| 腾讯云 TCSL | https://cloud.tencent.com/edu/learning | 云认证 |

---

## 学习路径推荐

### 推荐一：快速入门路线（4 周）

```
第1周: Linux + nvidia-smi + Docker GPU
├─ 鸟哥的 Linux 私房菜（1-5章）
├─ nvidia-smi 官方文档
└─ Docker GPU 官方文档

第2周: Kubernetes GPU 基础
├─ K8s 官方教程
├─ GPU Operator 官方文档
└─ 部署第一个 GPU Pod

第3周: 大模型部署
├─ vLLM 官方文档
├─ TGI 官方文档
└─ 完成推理服务部署

第4周: 监控告警 + 项目实战
├─ Prometheus + Grafana 教程
├─ DCGM Exporter 部署
└─ 完成完整项目
```

### 推荐二：系统学习路线（12 周）

```
第1-2周: Linux 运维基础
├─ Linux 命令行精通
├─ Shell 脚本编程
└─ 系统监控基础

第3-4周: GPU 基础 + CUDA 生态
├─ GPU 架构原理
├─ CUDA 版本体系
└─ NVIDIA 驱动和工具

第5-6周: 容器与编排
├─ Docker 深入
├─ Kubernetes 基础到进阶
└─ GPU Operator 部署

第7-8周: 大模型部署
├─ vLLM/TGI/SGLang
├─ 模型量化
└─ 推理服务架构

第9-10周: 监控与可观测
├─ Prometheus + Grafana
├─ DCGM 监控
└─ 告警体系

第11-12周: 网络与分布式
├─ RDMA/NCCL
├─ 多机训练
└─ 项目沉淀
```

---

*本文档整理了 AI GPU 运维工程师学习所需的主要资源，建议根据实际需求选择学习。*
