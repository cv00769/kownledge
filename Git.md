# git





## 基础介绍

1. **分布式**

与集中式版本控制系统（如 SVN）不同，Git 是分布式的。每个开发者的本地仓库都是一个完整的版本库，包含了项目的所有历史记录。这意味着开发者可以在本地进行各种操作（如提交、分支管理等），无需联网，极大提高了开发效率。

2. **高效性**

Git 采用了对象存储和引用的方式来管理文件和版本，这使得它在处理大规模项目时也能保持高效。它可以快速地进行分支创建、合并和提交等操作。

3. **强大的分支管理**

Git 支持快速创建和切换分支，这使得开发者可以方便地进行功能开发、bug 修复等工作。不同分支之间的开发可以并行进行，互不干扰，最后再将分支合并到主分支。

4. **数据完整性**

Git 使用 SHA - 1 哈希算法来保证数据的完整性。每个文件和提交都有一个唯一的哈希值，只要内容发生变化，哈希值就会改变。这确保了数据在传输和存储过程中不会被篡改。



### git与svn的区别

**1. git是分布式的,SVN是集中式:**这是git和其他非分布式的版本控制系统

**2.git把内容按元数据方式存储(按照快照存储,类似redis的AOF),而SVN是按文件(按照增量备份类似redis的RDB方式)**

**3. git分支和SVN的分支不同**

**4. git没有一个全局版本号,SVN有**

**5. git的内容更加完整**



## git的初始化

1. git 安装

```bash
yum install -y git
#或者
yum install -y git-all
```

2. 配置当前系统的信息

```bash
git config --global user.name "admin" 
##开发者的名称,在提交时能够看到

git config --global user.email "admin@qq.com"
##开发者的邮箱

git config --global color.ui true
##语法高亮显示
```



## git的基本命令

### 创建版本库

```bash
git clone <url> #克隆远程仓库

git init #初始化本地版本库
```

### 修改和提交

```bash
git status #查看状态

git diff #查看变更内容

git add #添加文件到暂存区

git mv <old> <new> #文件改名

git rm <file> #删除文件

git rm --cached <file> #删除暂存区的文件

git commit -m "commit message" #提交所有更新过的文件

git commit -m --amend #修改最后一次提交
```

### 查看提交历史

```bash
git log #查看提交历史

git log -p <file> #查看指定文件的提交历史

git blame <file> #以列表的形式查看指定文件的提交历史
```

### 撤销

```bash
git reset --hard HEAD(文件的哈希值) #撤销工作目录中所有

git checkout HEAD(文件的哈希值) <file> #撤销指定的未提交文件的修改内容

git revert <commit> #撤销指定的提交
```

### 分支与标签

```bash
git branch #显示所有本地分支

git checkout <branch/tag> #切换到指定分支或标签
git switch <branch_name> #推荐用这个

git branch -d <new-branch> #删除指定分支

git tag #列出所有本地标签

git tag <tagname> #基于最新提交创建标签

git tag -d <tagname> #删除标签
```

### 合并与衍合

```bash
git merge <branch> #合并指定分支到当前分支

git rebase <branch> #衍合指定分支到当前分支
```

### 远程操作

```bash
git remote -v #查看远程版本信息

git remote show <remote> #查看指定远程版本库信息

git remote add <remote> <url> #添加远程版本库

git fetch <remote> #从远程库获取代码

git pull <remote> <branch> #下载代码并快速合并

git push <remote> <branch> #上传代码并快速合并

git push <remote> :<branch/tag-name> #删除远程分支或标签

git push --tags #上传所有标签
```







## git的基本使用

### git add**添加文件到暂存区**

使用`git add`命令将文件添加到暂存区:

```bash
git add <file_name>
```

如果要添加所有文件,可以使用:

```bash
git add . #当前文件夹的所有文件
git add 1.txt #指定文件
git add *.txt #支持正则匹配
```

### git status**查看状态**

```bash
git status  #包括哪些文件被修改,哪些文件被添加到暂存区

git status -s #获得简短的输出结果
```

### git commit**提交更改**

```bash
#-m是本次提交的描述信息
git commit -m "commit message"

#提交暂存区的指定文件到仓库区
git commit [file] [file] ... -m "commit messages"

#不需要执行git add命令,直接提交
git commit -a
```

### git reset回退版本

```bash
#基本语法格式:
git reset [--soft | --mixed | --hard] [HEAD]
--soft #指定退回那个版本,其他的不更改

--mixed #默认是这个,回滚版本,和暂存区

--hard #撤销工作区中所有未提交的修改内容,将将暂存区和工作区都回到上一个版本,并删除之前的所有信息提交
	   #就是全部回退,包括工作刚刚修改的,添加到暂存区的,暂存区提交的
	   
HEAD #表示当前版本
HEAD^ #上一个版本
HEAD^^ #上上一个版本
HEAD^^^ #上上上一个版本
#类推...

#也可以用数字表示
HEAD~0 #表示当前版本
HEAD~1 #表示上一个版本
HEAD^2
HEAD^3
...

```

### git rm 删除文件

```bash
git rm <file> #从暂存区和工作区中删除

#删除之前修改过并且已经存放到暂存区的话,则必须-f强制删除
git rm -f <file>

#删除暂存区的内容
git rm --cached <file>

#递归删除所有
git rm -r *
```



### git mv 移动或重名名

```bash
git mv #用于移动和重命名一个文件,目录或软连接

git mv [file] [newfile] 

```



### git remote 远程控制

```bash
git remote #列出当前仓库中已配置的远程仓库

git remote -v #列出后,还要显示URL

git remote add <remote_name> <remote_url> #添加一个远程仓库

git remote rename <old_name> <new_name> #将已配置的远程仓库重命名

git remote remove <remote_name> #移除远程仓库

git remote set-url <remote_name> <new_url> #修改指定远程仓库的URL

git remote show <remote_name> #显示指定远程仓库的详细信息学

```



### git notes 添加注释

```bash
#基本语法格式:
git notes <subcommand> [options] [arguments]
<subcommand> #具体的操作(add,show,list,remove,edit,merge等)
[option] #命令的选项或参数
[arguments] #命令的附加参数

git notes add #将新的注释添加到提交中
-m #指定的注释添加到提交中
```





### git log**查看提交历史**

```bash
git log [选项] [分支名/提交哈希值]
git reglog#查看所有历史提交记录
#常用选项
-p 显示提交的补丁
--oneline 以简洁的方式输出
--graph 以图形化的方式显示分支和合并历史
--decorate 显示分支和标签指向的提交
--author 只显示特定作者的提交
--since 只显示指定时间之后的提交
--until 只显示指定时间之前的提交
--grep 只显示包含指定模式的提交信息
--no-merges 不显示合并提交
--stat 显示简短统计信息
--abbrev-commit 使用端提交哈希值
--pretty=<格式> 使用自定义的提交信息显示格式
```

### git ls**查看暂存区**

```bash
git ls-file #查看暂存区的文件

git ls-tree [文件哈希值] [选项]
```

### git diff**比较文件的不同**

```bash
#显示暂存区和工作区的差异
git diff [file]

#显示暂存区和本地库的差异(就是上一次提交)
git diff --cached [file]
#或者
git diff --staged [file]

#显示两次提交之间的差异
git diff [first-branch]...[second-branch]
#或者
git diff [first-branch] [second-branch]


```





### git分支管理



```bash
git branch #查看分支

git branch <branch_name>  #创建分支

git branch <son_name> <father_name> 

git branch -r #查看远程分支

git branch -a #查看所有本地和远程分支
```

**切换分支**

使用`git checkout`命令切换到指定的分支

```bash
git checkout <branch_name>
```

也可以使用`git switch`命令(git 2.23及以上版本支持)

```bash
git switch <branch_name>
```

切换到新分支

```bash
git checkout -b <branch_name>
-b #如果该分支不存在则自动创建分支
```



## gitee

创建

![1](D:\photo\1.png)

```bash
git config --global user.name "0x0007EFAF"

git config --global user.email "2463193706@qq.com"

# git config -l
user.name=0x0007EFAF
user.email=2463193706@qq.com
color.ui=true

```

### 简易的命令行入门教程:

Git 全局设置:

```bash
git config --global user.name "0x0007EFAF"
git config --global user.email "2463193706@qq.com"
```

创建 git 仓库:

```bash
mkdir test
cd test
git init 
touch README.md
git add README.md
git commit -m "first commit"
git remote add origin https://gitee.com/aka00769/test.git
git push -u origin "master"
```

已有仓库?

```bash
cd existing_git_repo
git remote add origin https://gitee.com/aka00769/test.git
git push -u origin "master"
```



配置仓库的免密

![1](D:\photo\1.png)

![微信截图_20250424145844](D:\photo\微信截图_20250424145844.png)

点击添加公钥

![微信截图_20250424150015](D:\photo\微信截图_20250424150015.png)

初次添加后需要在虚拟机上添加ssh的信任

```bash
ssh -T git@gitee.com
```

