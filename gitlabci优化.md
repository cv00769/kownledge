# gitlabci优化

在 GitLab CI 中优化代码拉取时间，核心思路是**减少每次拉取的数据量**和**复用已有数据**，以下是具体解决方案，按实施优先级排序：

### 1. 启用浅克隆（Shallow Clone）

Git 默认会拉取完整的历史提交记录，对于大型仓库来说这是耗时的主要原因。通过`GIT_DEPTH`配置只拉取最近的几次提交，大幅减少传输的数据量。

**配置方法**：在`.gitlab-ci.yml`中添加：

```yaml
variables:
  GIT_DEPTH: 1  # 只拉取最新1次提交（根据需要调整，如3-5次）
  GIT_FETCH_EXTRA_FLAGS: --depth=$GIT_DEPTH  # 确保fetch也使用浅克隆
```



**效果**：对于历史提交多的仓库，可减少 70% 以上的拉取时间（从 5 分钟可能降至 1-2 分钟）。

### 2. 缓存 Git 仓库目录

利用 GitLab CI 的缓存机制，将`.git`目录缓存起来，下次构建时直接复用，避免重新克隆。



**配置方法**：

```yaml
cache:
  key: ${CI_COMMIT_REF_SLUG}  # 按分支缓存（避免分支间污染）
  paths:
    - .git/  # 缓存整个.git目录
  policy: pull-push  # 先拉取缓存，构建后更新缓存

# 可选：首次构建无缓存时，加速初始克隆
before_script:
  - |
    if [ ! -d .git ]; then
      git clone --depth $GIT_DEPTH $CI_REPOSITORY_URL .
      git checkout $CI_COMMIT_SHA
    else
      git fetch --depth $GIT_DEPTH origin $CI_COMMIT_REF_NAME
      git checkout $CI_COMMIT_SHA
    fi
```

**注意**：

- 缓存 key 建议按分支划分（如`${CI_COMMIT_REF_SLUG}`），避免不同分支代码冲突。
- 若仓库有频繁的大文件提交，缓存体积可能增大，可定期清理旧缓存。

### 3. 使用 Git LFS 管理大文件

如果仓库包含大量二进制文件（如图片、安装包），会显著增大仓库体积。通过 Git LFS 将大文件存储在单独的服务器，克隆时默认不下载，仅在需要时拉取。



**步骤**：



1. 安装 Git LFS 并跟踪大文件：

   ```bash
   git lfs install
   git lfs track "*.zip" "*.tar.gz" "*.bin"  # 按实际文件类型配置
   git add .gitattributes
   git commit -m "Track large files with LFS"
   ```
   
2. 在 CI 中配置拉取 LFS 文件（如需）：

   ```yaml
before_script:
     - git lfs pull  # 仅拉取当前构建需要的LFS文件
```



**效果**：纯代码部分的拉取时间会大幅减少，大文件仅在需要时才下载。

### 4. 稀疏检出（Sparse Checkout）

如果流水线仅需要仓库中的部分目录（如`src/`、`docs/`），可配置只拉取必要文件，忽略无关目录。



**配置方法**：

```yaml
before_script:
  - |
    # 初始化空仓库
    git init
    git remote add origin $CI_REPOSITORY_URL
    
    # 配置稀疏检出（只拉取需要的目录）
    git config core.sparseCheckout true
    echo "src/" >> .git/info/sparse-checkout  # 需要的目录
    echo "Makefile" >> .git/info/sparse-checkout  # 需要的文件
    
    # 拉取指定分支的最新提交
    git pull --depth $GIT_DEPTH origin $CI_COMMIT_REF_NAME
    git checkout $CI_COMMIT_SHA
```



**适用场景**：仓库结构清晰，且构建仅依赖部分目录（如前端项目只需要`src/`和`package.json`）。

### 5. 优化 Runner 网络环境

- **就近部署 Runner**：将 GitLab Runner 部署在与 GitLab 服务器同区域的机房（或同一内网），减少跨网络传输延迟。
- **使用缓存服务器**：搭建 Git 缓存代理（如`git-cache-http-server`），Runner 通过代理拉取代码，复用重复请求。

### 6. 清理仓库冗余历史（谨慎操作）

如果仓库历史中包含已删除的大文件（即使当前代码中没有），可通过工具清理历史提交，永久减小仓库体积：

```bash
# 安装工具
pip install git-filter-repo

# 清理历史中的大文件（例如大于100MB的文件）
git filter-repo --strip-blobs-bigger-than 100M

# 强制推送清理后的历史（注意：会重写历史，影响所有协作者）
git push origin --force --all
```



**注意**：此操作会改变提交哈希，需通知团队成员重新克隆仓库，谨慎使用。

### 实施建议

1. 优先尝试**浅克隆（GIT_DEPTH=1）**，配置简单且效果显著。
2. 若浅克隆仍不满足，叠加**缓存.git 目录**，进一步减少重复拉取。
3. 若存在大文件，必须配合**Git LFS**，从根本上解决仓库体积问题。



通过以上组合优化，通常可将 5 分钟的拉取时间压缩至 1 分钟以内，甚至几十秒。