# 智能体化 MCP 服务需求文档

## 1. 项目定位与目标

智能体化 MCP 服务定位为**微服务生态的智能中枢**，通过自然语言交互与 API 调用双重方式，实现对微服务集群的智能化管理。核心目标是：

- 降低微服务管理门槛，实现 "自然语言即操作"
- 通过大模型能力提升微服务运维的自动化与智能化水平
- 构建具备理解、推理、执行能力的微服务智能管理系统

## 2. 核心能力详述

### 2.1 智能交互层（暂时用通义千问）

#### 2.1.1 自然语言理解模块

- **多轮对话支持**
  - 维护会话上下文，支持跨轮次的意图连贯理解
  - 上下文有效期可配置（默认 2 小时）
  - 支持会话历史查询与复用
- **参数提取功能**
  - 自动从自然语言中提取关键参数（服务名、版本、阈值等）
  - 支持参数缺失时的主动询问（如 "请问需要扩容哪个服务？"）
  - 支持参数校验与格式转换

#### 2.1.2 自然语言生成模块

- 将 API 返回结果转换为自然语言解释
- 提供操作步骤的自然语言说明
- 生成问题诊断的易懂性报告
- 支持多风格回复（简洁版 / 详细版 / 技术版）

### 2.2 大模型集成层

#### 2.2.1 模型管理

- 支持多模型并行集成（至少包含 2 个主流大模型）（可选择不做）
- 模型版本管理与切换机制
- 模型性能监控（响应时间、准确率、Token 消耗）
- 基于场景自动选择最优模型的能力

#### 2.2.2 提示词工程

- 内置微服务管理领域的提示词模板库
- 支持自定义提示词模板
- 实现提示词动态优化（基于历史效果）
- 提示词版本控制与效果对比

#### 2.2.3 模型调用策略

- 实现模型调用的缓存机制（重复查询复用结果）
- 支持批量请求合并处理
- 提供模型调用降级策略（高负载时切换轻量模型）
- 实现 Token 使用量控制与预警

### 2.3 微服务智能管理能力

#### 2.3.1 智能服务发现

- 支持自然语言查询服务（如 "查找所有响应时间超过 500ms 的服务"）
- 基于服务特征的相似服务推荐
- 服务依赖关系的自动图谱生成与可视化
- 服务版本兼容性智能分析

#### 2.3.2 智能配置管理

- 支持自然语言配置修改（如 "将支付服务的超时时间设置为 3 秒"）
- 配置变更的影响范围自动分析
- 基于历史配置的最优配置推荐
- 配置冲突自动检测与解决建议

#### 2.3.3 智能服务调度

- 基于负载情况的自动扩缩容建议
- 服务部署的最优节点推荐
- 故障服务的自动迁移建议
- 资源利用率优化建议

#### 2.3.4 智能问题诊断

- 服务异常的自动根因分析
- 基于日志的自然语言查询（如 "查询订单服务昨天的错误日志"）
- 常见问题的自动排查与修复建议
- 潜在风险的提前预警

### 2.4 任务自动化引擎

#### 2.4.1 任务规划

- 将复杂自然语言指令分解为可执行的 API 调用序列
- 支持条件判断与循环逻辑（如 "当服务 CPU 超过 80% 时自动扩容"）
- 任务执行计划的可视化展示
- 任务步骤的自动验证与纠错

#### 2.4.2 任务执行

- 支持立即执行与定时执行两种模式
- 任务执行过程的实时监控
- 失败任务的自动重试机制
- 任务执行结果的详细记录与分析

#### 2.4.3 任务模板

- 内置常用运维任务模板（如服务部署、版本回滚等）
- 支持用户自定义任务模板
- 任务模板的权限管理
- 任务模板的效果统计与优化

## 3. API 接口详细设计

### 3.1 智能交互 API

```plaintext
POST /api/v1/agent/chat
请求体: {
  "query": "用户自然语言查询内容",
  "contextId": "会话ID，首次调用为空",
  "responseStyle": "brief|detailed|technical", // 响应风格
  "userId": "调用用户ID"
}

响应体: {
  "requestId": "请求唯一标识",
  "responseText": "自然语言回复内容",
  "contextId": "更新后的会话ID",
  "actions": [ // 生成的API调用计划
    {
      "api": "/api/v1/services/scale",
      "method": "POST",
      "params": {
        "serviceName": "order-service",
        "replicas": 3
      },
      "description": "扩容订单服务至3个实例"
    }
  ],
  "confidence": 0.96, // 意图识别置信度
  "executionStatus": "pending|executed|failed"
}
```

### 3.2 大模型管理 API

```plaintext
POST /api/v1/models/invoke
请求体: {
  "modelName": "gpt-4|ernie|auto", // auto表示自动选择
  "prompt": "提示词内容",
  "systemPrompt": "系统提示词（可选）",
  "temperature": 0.7, // 创造性参数
  "maxTokens": 1000
}

响应体: {
  "requestId": "请求标识",
  "modelUsed": "实际使用的模型",
  "response": "模型返回内容",
  "tokenUsage": {
    "prompt": 120,
    "completion": 250,
    "total": 370
  },
  "responseTime": 1200 // 响应时间(ms)
}
```

### 3.3 任务自动化 API

```plaintext
POST /api/v1/tasks/plan
请求体: {
  "goal": "创建一个每日凌晨2点备份用户数据的任务",
  "userId": "用户ID",
  "priority": "high|medium|low"
}

响应体: {
  "taskPlanId": "任务计划ID",
  "planName": "每日用户数据备份",
  "steps": [
    {
      "stepId": "s1",
      "description": "调用数据备份服务",
      "apiCall": {
        "url": "/api/v1/backup/execute",
        "method": "POST",
        "params": {
          "service": "user-service",
          "type": "full"
        }
      },
      "dependencies": []
    },
    {
      "stepId": "s2",
      "description": "验证备份结果",
      "apiCall": {
        "url": "/api/v1/backup/verify",
        "method": "GET",
        "params": {
          "backupId": "${s1.response.backupId}"
        }
      },
      "dependencies": ["s1"]
    }
  ],
  "schedule": {
    "type": "cron",
    "expression": "0 0 2 * * ?"
  }
}
```

### 3.4 微服务管理增强 API

```plaintext
GET /api/v1/services/intelligent-query
请求参数: {
  "query": "查询过去24小时响应时间最长的三个服务",
  "contextId": "会话ID（可选）"
}

响应体: {
  "requestId": "请求标识",
  "naturalLanguageResult": "过去24小时响应时间最长的三个服务分别是：支付服务（平均850ms）、推荐服务（平均720ms）、搜索服务（平均680ms）。建议检查支付服务的数据库连接池配置。",
  "data": [
    {
      "serviceName": "payment-service",
      "avgResponseTime": 850,
      "threshold": 500,
      "status": "warning"
    },
    // ... 更多服务数据
  ],
  "suggestions": [
    "检查payment-service的数据库连接池配置",
    "考虑为payment-service增加缓存层"
  ]
}
```

## 4. 技术架构详解

### 4.1 系统架构图

```plaintext
┌─────────────────┐
│   客户端应用     │ ← Web前端(Vue 3)、移动应用、第三方系统
└────────┬────────┘
         │
┌────────▼────────┐
│   API网关层      │ ← 认证授权、限流、路由、日志
└────────┬────────┘
         │
┌────────▼────────┐
│  智能交互层      │
│  ├─────────────┤ │
│  │ 自然语言理解  │ │ ← 意图识别、参数提取、上下文管理
│  ├─────────────┤ │
│  │ 自然语言生成  │ │ ← 结果转换、报告生成
│  └─────────────┘ │
└────────┬────────┘
         │
┌────────▼────────┐
│  大模型集成层    │
│  ├─────────────┤ │
│  │ 模型管理     │ │ ← 模型注册、版本、切换
│  ├─────────────┤ │
│  │ 提示词工程   │ │ ← 模板管理、动态优化
│  ├─────────────┤ │
│  │ 调用策略     │ │ ← 缓存、降级、负载均衡
│  └─────────────┘ │
└────────┬────────┘
         │
┌────────▼────────┐
│  任务自动化引擎  │
│  ├─────────────┤ │
│  │ 任务规划     │ │ ← 指令分解、步骤生成
│  ├─────────────┤ │
│  │ 任务执行     │ │ ← 计划调度、过程监控
│  ├─────────────┤ │
│  │ 任务模板     │ │ ← 模板管理、权限控制
│  └─────────────┘ │
└────────┬────────┘
         │
┌────────▼────────┐
│ 微服务管理核心   │
│  ├─────────────┤ │
│  │ 服务注册发现  │ │
│  ├─────────────┤ │
│  │ 配置管理     │ │
│  ├─────────────┤ │
│  │ 服务调用     │ │
│  ├─────────────┤ │
│  │ 监控告警     │ │
│  └─────────────┘ │
└────────┬────────┘
         │
┌────────▼────────┐
│    数据存储层    │
│  ├─────────────┤ │
│  │ 关系型数据库  │ │ ← MySQL/PostgreSQL (核心数据)
│  ├─────────────┤ │
│  │ 缓存         │ │ ← Redis (会话、热点数据)
│  ├─────────────┤ │
│  │ 向量数据库    │ │ ← Milvus/Qdrant (语义向量)
│  ├─────────────┤ │
│  │ 日志存储      │ │ ← Elasticsearch
│  └─────────────┘ │
└─────────────────┘
```

### 4.2 技术栈明细

#### 4.2.1 前端技术栈

- 核心框架: Vue 3

#### 4.2.2 后端技术栈

- python

## 5. 性能与安全需求

### 5.1 性能指标

- 自然语言指令响应时间: <2 秒 (P95)
- API 调用响应时间: <300ms (P95)
- 大模型调用成功率: ≥ 99.5%
- 系统可用性: 99.9%

### 5.2 安全需求

- 实现基于 JWT 的身份认证（**基于令牌（Token）的身份验证**）
- 细粒度的 RBAC 权限控制（访客（w），自定义权限（？），开发者（rw），维护者（rw，delete，create））
- 所有 API 通信采用 HTTPS 加密
- 敏感操作的二次确认机制（确认是否删除）
- 操作日志的完整记录与审计
- API 调用频率限制（按用户 / IP）

## 6. 实施计划与里程碑

### 6.1 第一阶段（1-2 个月）：基础构建

- 完成核心微服务管理功能开发
- 实现基础 API 网关
- 搭建大模型集成框架（支持至少一种模型）
- 开发简单的自然语言交互功能

### 6.2 第二阶段（2-3 个月）：智能增强

- 完善自然语言理解与生成模块
- 实现多模型集成与切换
- 开发基础任务自动化功能
- 构建微服务管理知识库

### 6.3 第三阶段（2-3 个月）：能力提升

- 增强任务规划与自动化能力
- 实现上下文记忆与多轮对话
- 开发智能诊断与优化建议功能
- 完善监控与告警系统

### 6.4 第四阶段（1-2 个月）：优化与上线

- 性能优化与压力测试
- 安全审计与漏洞修复
- 用户体验优化
- 文档完善与上线准备

## 7. 扩展与演进方向

- 支持多租户模式，满足企业级需求
- 集成更多 AI 能力（如计算机视觉用于监控大屏分析）
- 开发移动端应用，支持随时随地管理
- 构建开放平台，允许第三方扩展智能体能力
- 实现自学习机制，持续优化智能体性能
- 支持跨云环境的微服务管理



注意：

k8s 的控制节点ip是192.168.50.11

大模型

```
llm: {
  apiKey: process.env.LLM_API_KEY || 'sk-2d55076dc80b4dbb926dd6ec99bed7bd',
  baseUrl: process.env.LLM_BASE_URL || 'https://dashscope.aliyuncs.com/compatible-mode/v1',
  model: process.env.LLM_MODEL || 'qwen-plus'
},
```

Kubernetes集群配置

```
kubernetes: {
  masterUrl: process.env.K8S_MASTER_URL || 'https://192.168.50.11:6443',
  namespace: process.env.K8S_NAMESPACE || 'default',
  token: process.env.K8S_TOKEN || 'eyJhbGciOiJSUzI1NiIsImtpZCI6ImR5d1pnT2pPSGJkWk9jamVrZUw5dS1xX2oxWDJKeVVMa3VuMEpkYkJHOTQifQ.eyJhdWQiOlsiaHR0cHM6Ly9rdWJlcm5ldGVzLmRlZmF1bHQuc3ZjLmNsdXN0ZXIubG9jYWwiXSwiZXhwIjoxNzg5ODEzNzAxLCJpYXQiOjE3NTgyNzc3MDEsImlzcyI6Imh0dHBzOi8va3ViZXJuZXRlcy5kZWZhdWx0LnN2Yy5jbHVzdGVyLmxvY2FsIiwia3ViZXJuZXRlcy5pbyI6eyJuYW1lc3BhY2UiOiJkZWZhdWx0Iiwic2VydmljZWFjY291bnQiOnsibmFtZSI6Im1jcC1hZG1pbiIsInVpZCI6IjgyNTI0YmQzLTUzYmMtNDQ4MC1hZjg1LTljYzdhY2IzZjFhOSJ9fSwibmJmIjoxNzU4Mjc3NzAxLCJzdWIiOiJzeXN0ZW06c2VydmljZWFjY291bnQ6ZGVmYXVsdDptY3AtYWRtaW4ifQ.qfKtQDiRwSmBHui_q-9Tc9Ab0JEyqnT8w0UYuOJ2PoqXOyL86tWUO8mu0zaZ2Kbvsalc03ngp-Zq1EauUjurEN80hkls7AN-OdS9VGfG2yupug7Fz-YiGLfTqfKODAKFKpUyblox9REC8iKFokiWC1rkmmPuTY1Ev5d86pyqoW5Rr8f0iRC9g7rM8JQio5crZHdjYWjmVtYb1rlrzoCSfMEHbcZaRh2Gl0sdjL4x9eMawwAGgsT4lWdL65Ih6XrMSgTYtdC49bOC1VEoavxStvKF-ulGM-rKU3IS5g_GcoFM9imDegSFf3sl-FVFGA3y6NnpsxDbU-bfW5R4bANbjA',
  caCert: process.env.K8S_CA_CERT || '-----BEGIN CERTIFICATE-----\nMIIDBTCCAe2gAwIBAgIIJgYISjHjhfAwDQYJKoZIhvcNAQELBQAwFTETMBEGA1UE\nAxMKa3ViZXJuZXRlczAeFw0yNTA1MjExMTI1MTNaFw0zNTA1MTkxMTMwMTNaMBUx\nEzARBgNVBAMTCmt1YmVybmV0ZXMwggEiMA0GCSqGSIb3DQEBAQUAA4IBDwAwggEK\nAoIBAQDLEwtAANaHhuv6cgFh92IDkK3kSfgqp4SF/kYMSCaUxByq4vwcLTYmPKuP\nyCawo6BDC6I4GhK+UCOcg0Me8Zs3TVKkjy1QivXeGb80npL9HKGCUdp/s1CqsyUQ\nEY8w0J8M7uByPkFKq5VaWtWksIm8M1wjPlxMy/DUH3UIugxDu6lvVEOMHIWloxHf\n5b34XCHQlIsPazVNUFDoFa37K2Zdl3hQjbVFVmztqvBwqHD6TZLQiQETDQ/mcGsE\ncu5HT7EpFGpN08ed8rNltwGWi2vtgMMJuptpuSAojNKvVtXIPzhZlEBNxaF/4WVL\nY/SjEkjUMdDjmGeSe7L53OAVCMZrAgMBAAGjWTBXMA4GA1UdDwEB/wQEAwICpDAP\nBgNVHRMBAf8EBTADAQH/MB0GA1UdDgQWBBRxnJRJYB8l1R+7ffszJQ0WcbkPwzAV\nBgNVHREEDjAMggprdWJlcm5ldGVzMA0GCSqGSIb3DQEBCwUAA4IBAQAlHnuYnCZu\nPh6J2E1R7n+j17xy/FKfJTc3dfU4CmLqTd5BBi48AKSptgOxk51RhcZlowrhYK4l\nyVT+oViVEpIzJJUbULUjV8KahuTShjYFeJztzS4w/FV6JKamx7KAR7p8xxhedRq9\neVF4Zw8LcAK8h/1qXSNtLBswuL7f61CEui3YOdlW5z0XOUJPZOSya7dOG7I2n7hp\nsmvr7YXlxcDtUcUkCVPR5roDWH2LK16ayf45ohTl4ME4MoCaPFEvvXvIOHuD3/FM\ncWUl8LJbfZoWQRveRxc1GOmm0se6N2cgJ9IUKDSiCVbR9LoHcZ5O5s4cfwyFlpW/\nxKptmHqiXw3z\n-----END CERTIFICATE-----',
  insecureSkipTlsVerify: process.env.K8S_INSECURE_SKIP_TLS_VERIFY === 'true' || true
}
```