#  Ansible

vim优化

```bash
vim ~/.vimrc
```

```bash
set nocompatible
set showmatch
set matchtime=2

set tabstop=4
set shiftwidth=4
set expandtab
set autoindent                                                                                                                  
set smartindent

set ignorecase
set smartcase
set incsearch
set hlsearch
```



```bash
" 基础设置
set nocompatible            " 禁用兼容模式（启用现代 Vim 特性）
syntax on                   " 启用语法高亮
set cursorline              " 高亮当前行
set showmatch               " 高亮匹配的括号
set matchtime=2             " 设置括号匹配时间（单位：0.1秒）

" 缩进与格式
set tabstop=4               " Tab 宽度为 4 个空格
set shiftwidth=4            " 自动缩进宽度为 4
set expandtab               " 将 Tab 转换为空格
set autoindent              " 自动缩进
set smartindent             " 智能缩进（适用于编程）
filetype indent on          " 根据文件类型自动调整缩进

" 搜索与替换
set ignorecase              " 搜索时忽略大小写
set smartcase               " 如果搜索词包含大写，则区分大小写
set incsearch               " 输入搜索内容时实时高亮匹配
set hlsearch                " 高亮所有匹配项
nnoremap <F5> :nohlsearch<CR> " 按 F5 取消搜索高亮

" 快捷键映射
nnoremap <F2> :wq<CR>       " F2 保存并退出
nnoremap <F3> :q!<CR>       " F3 强制退出不保存
nnoremap <F4> :set paste<CR>:set nopaste<CR> " F4 切换粘贴模式
```







## ansible安装

安装aliyun源和epel源

yum安装





## ansible的使用

### **常用的模块**

#### COMMAND 模块 

**描述**
`command` 模块接受命令名称及一系列空格分隔的参数，并在所有选定的节点上执行该命令。命令不会通过 Shell 处理，因此无法使用类似 `$HOME` 的变量或 `<`, `>`, `|`, `;`, `&` 等操作符。如需此类功能，请使用 [shell] 模块。
为提升可读性，可通过 `args` 任务关键字或 `cmd` 参数传递参数（而非使用空格分隔形式）。必须提供自由格式命令或 `cmd` 参数。Windows 目标请使用 [win_command] 模块。

- **维护者**: Ansible 核心团队
- **注意**: 本模块有对应的动作插件。

------

选项 (= 表示必填)

|         参数          |                             说明                             |
| :-------------------: | :----------------------------------------------------------: |
|       **argv**        | 以列表形式传递命令（而非字符串），避免因引号导致的解析错误（如包含空格的"user name"）。 **类型**: 列表 **版本新增**: 2.6 |
|       **chdir**       |  执行命令前切换到此目录。 **类型**: 路径 **版本新增**: 0.6   |
|        **cmd**        |               要运行的命令。 **类型**: 字符串                |
|      **creates**      |    若指定文件/通配符已存在，则跳过此步骤。 **类型**: 路径    |
|     **free_form**     |                自由格式命令（无实际参数名）。                |
|      **removes**      | 若指定文件/通配符已存在，则执行此步骤。 **类型**: 路径 **版本新增**: 0.8 |
|       **stdin**       |        直接设置命令的标准输入内容。 **版本新增**: 2.4        |
| **stdin_add_newline** | 是否在输入数据末尾添加换行符。 **类型**: 布尔 **默认**: True **版本新增**: 2.8 |
| **strip_empty_ends**  | 是否移除输出结果末尾的空行。 **类型**: 布尔 **默认**: True **版本新增**: 2.8 |
|       **warn**        | 是否启用任务警告。 **类型**: 布尔 **默认**: True **版本新增**: 1.8 |

------

注意事项

1. **Shell 操作符**：如需使用 `<`, `>`, `|` 等 Shell 元字符，请改用 [shell] 模块。
2. **条件执行**：`creates` 和 `removes` 可后置于命令，用于控制步骤执行条件（如文件存在性检查）。
3. **检查模式**：当使用 `creates` 或 `removes` 时，检查模式会验证文件状态并返回变更状态；否则任务将被跳过。
4. **Windows 支持**：请使用 [win_command] 模块。
5. **重启系统**：请使用 [reboot] 或 [win_reboot] 模块。

------

示例

```yaml
- name: 将 /etc/motd 内容注册到变量
  command: cat /etc/motd
  register: mymotd

- name: 若 /path/to/database 不存在则运行命令（无 args 关键字）
  command: /usr/bin/make_database.sh db_user db_name creates=/path/to/database

- name: 使用 args 关键字传递参数
  command: /usr/bin/make_database.sh db_user db_name
  args:
    creates: /path/to/database

- name: 使用 cmd 参数
  command:
    cmd: /usr/bin/make_database.sh db_user db_name
    creates: /path/to/database

- name: 切换目录并以 db_owner 身份运行命令
  command: /usr/bin/make_database.sh db_user db_name
  become: yes
  become_user: db_owner
  args:
    chdir: somedir/
    creates: /path/to/database

- name: 使用 argv 传递含空格的参数
  command:
    argv:
      - /usr/bin/make_database.sh
      - "带空格的用户名"
      - "带空格的数据库名"

- name: 安全使用模板变量（需用 quote 过滤器）
  command: cat {{ myfile|quote }}
  register: myoutput
```

------

返回值

|   字段    |             说明              | 返回类型 |              示例              |
| :-------: | :---------------------------: | :------: | :----------------------------: |
|  **cmd**  |    在远程机器上运行的命令     |   列表   |      `["echo", "hello"]`       |
| **delta** | 命令执行时间差（结束 - 开始） |  字符串  |        `0:00:00.001529`        |
|  **end**  |         命令结束时间          |  字符串  | `'2017-09-29 22:03:48.084657'` |
| **start** |         命令开始时间          |  字符串  | `'2017-09-29 22:03:48.083128'` |

#### 命令执行模块

- **`command`**：该模块用于执行命令，它不会解析 shell 变量，安全性较高。常用参数有 `chdir`（指定执行命令的目录）、`creates`（若指定文件存在则跳过此命令）、`removes`（若指定文件不存在则跳过此命令）。示例：

```yaml
- command: df -h
  args: ["-h"]
```

- **`shell`**：可执行 shell 命令，支持管道和变量解析。常用参数有 `chdir` 和 `executable`（指定 shell 路径）。示例：

```yaml
- shell: echo "hello" >> /tmp/test.txt
  args: ["-c", "echo hello"]
```



- **`raw`**：直接在远程主机上执行原生 shell 命令，无需通过 Python 解释器，适合旧系统。常用参数有 `chdir`。示例：

```yaml
- raw: yum install -y httpd
```



- **`script`**：能在远程主机上执行本地脚本文件，常用参数是 `src`（指定本地脚本的路径）。示例：

```yaml
- script: /local_scripts/setup.sh
```

#### 系统信息模块

- **`setup`**：用于收集主机的事实信息，像系统版本、IP 地址、硬件配置等。常用参数 `filter` 可用于过滤特定信息。示例：

```yaml
- setup:
  filter: ansible_memory_mb
```



- **`debug`**：主要用于输出调试信息，可输出变量或表达式结果。常用参数有 `msg`（设置消息内容）、`var`（打印变量）、`verbosity`（设置详细级别）。示例：

```yaml
- debug:
  msg: "当前主机 IP 是 {{ ansible_host }}"
```



- **`pause`**：能暂停任务执行并等待用户输入，常用于交互式任务。常用参数有 `seconds`（设置等待的秒数）、`prompt`（设置提示信息）。示例：

```yaml
- pause:
  seconds: 30
  prompt: "等待人工确认..."
```

#### 文件与数据模块

##### 文件操作模块

- **`file`**：用于管理文件或目录的属性，包括创建、删除、设置权限、创建链接等。常用参数有 `path`（指定路径）、`state`（可取值 `absent`、`directory`、`file`、`link` 等）、`mode`（设置权限）。示例：

```yaml
- file:
  path: /data/app
  state: directory
  mode: '0755'
  recurse: yes
```

- **`rsync`:**用来传输大文件,但是需要下载 **`yum install -y rsync`**

```yaml
- name: Sync local directory to remote host
  synchronize:
  src: /path/to/local/directory
  dest: /path/to/remote/directory
  mode: push
  rsync_opts: "-avz"
  delete: yes
```



- **`copy`**：将文件复制到远程主机，支持复制本地文件或直接复制内容。常用参数有 `src`（源文件或内容）、`dest`（目标路径）、`mode`、`owner`、`group`。示例：

```yaml
- copy:
  src: /local/file.conf
  dest: /etc/app.conf
  mode: '0644'
```

 **Ansible 写入 MySQL 配置文件的示例**

```yaml
- name: Write MySQL configuration file
  hosts: mysql_servers  # 目标主机组
  tasks:
    - name: Create MySQL config directory (if needed)
      file:
        path: /etc/mysql/  # 确保配置文件目录存在
        state: directory
        mode: '0755'
      when: "'/etc/mysql/' not in lookup('stat', '/etc/mysql').exists"  # 可选：检查目录是否存在

    - name: Write my.cnf configuration
      copy:
        dest: /etc/mysql/my.cnf  # 目标文件路径（根据实际环境调整）
        content: |  # 多行内容使用 | 保持格式
          [mysql]
          port=3306
          socket=/var/lib/mysql/mysql.sock

          [mysqld]
          user=mysql
          port=3306
          symbolic-links=0
          basedir=/usr/local/mysql5.7
          datadir=/var/lib/mysql
          socket=/var/lib/mysql/mysql.sock
          log-error=/var/log/mysqld/mysqld.log
          pid-file=/var/run/mysqld/mysqld.pid
          character-set-server=utf8mb4
          collation-server=utf8mb4_general_ci
          skip-name-resolve
        mode: '0644'  # 文件权限（rw-r--r--）
        owner: root  # 可选：设置文件所有者
        group: root  # 可选：设置文件所属组
      become: yes  # 需要管理员权限写入系统目录
```





- **`template`**：使用 Jinja2 模板文件渲染动态配置文件。常用参数有 `src`（模板文件路径）、`dest`（目标路径）、`mode`。示例：

```yaml
- template:
  src: config.j2
  dest: /etc/config.ini
```



- **`fetch`**：从远程主机下载文件到本地。常用参数有 `src`（远程文件路径）、`dest`（本地路径）、`flat`（是否保留文件名）。示例：

```yaml
- fetch:
  src: /var/log/app.log
  dest: /backup/logs/
  flat: yes
```



- **`lineinfile`**：用于修改文件中的特定行，可进行添加、替换、删除操作。常用参数有 `path`、`regexp`（匹配正则表达式）、`line`（替换内容）、`state`（可取值 `present` 或 `absent`）。示例：

```yaml
- lineinfile:
  path: /etc/sysctl.conf
  regexp: '^net.ipv4.ip_forward='
  line: 'net.ipv4.ip_forward = 1'
```

##### 数据处理模块

- **`json_file`**：用于读取或写入 JSON 文件，支持校验和更新操作。常用参数有 `path`、`state`（可取值 `present` 或 `absent`）、`content`（JSON 内容）。示例：

```yaml
- json_file:
  path: /data/config.json
  content:
    key: value
```



- **`ini_file`**：用于管理 INI 格式的配置文件，可新增、修改、删除键值对。常用参数有 `path`、`section`（节名）、`option`（键名）、`value`（值）。示例：

```yaml
- ini_file:
  path: /etc/config.ini
  section: database
  option: host
  value: localhost
```

#### 软件管理模块

##### 包管理模块

- **`yum`**：适用于 RedHat 系列系统的包管理，可进行安装、卸载、升级操作。常用参数有 `name`（包名）、`state`（可取值 `present`、`absent`、`latest`）、`update_cache`（刷新缓存）。示例：

```yaml
- yum:
  name: httpd
  state: present
  update_cache: yes
```



- **`apt`**：用于 Debian 系列系统的包管理。常用参数有 `name`、`state`、`update_cache`、`cache_valid_time`（缓存有效期）。示例：

```yaml
- apt:
  name: nginx
  state: latest
  update_cache: yes
```



- **`pip`**：用于 Python 包的管理，可进行安装或卸载。常用参数有 `name`、`state`、`virtualenv`（虚拟环境路径）。示例：

```yaml
- pip:
  name: requests
  state: present
  virtualenv: /venv
```



- **`dpkg`**：可直接管理 Debian 软件包（.deb 文件）。常用参数有 `path`（deb 文件路径）、`state`（可取值 `present`、`absent`、`purge`）。示例：

```yaml
- dpkg:
  path: /tmp/package.deb
  state: present
```

##### 服务与进程模块

- **`service`**：用于管理系统服务，可进行启动、停止、重启、查询状态等操作。常用参数有 `name`（服务名）、`state`（可取值 `started`、`stopped`、`restarted`）、`enabled`（设置开机自启）。示例：

```yaml
- service:
  name: httpd
  state: started
  enabled: yes
```



- **`systemd`**：用于管理 Systemd 服务，兼容 `service` 模块，还支持更多高级功能。常用参数有 `name`、`state`、`enabled`、`daemon_reload`（重载配置）。示例：

```yaml
- systemd:
  name: docker.service
  state: restarted
  daemon_reload: yes
```



- **`supervisor`**：用于管理 Supervisor 进程，适用于 Python 进程监控。常用参数有 `name`（进程名）、`state`（可取值 `started`、`stopped`）、`config`（配置文件路径）。示例：

```yaml
- supervisor:
  name: app
  state: started
  config: /etc/supervisor/conf.d/app.conf
```

#### 网络与云模块

##### 网络设备管理模块

- **`ios_command`**：用于在 Cisco IOS 设备上执行命令。常用参数有 `commands`（命令列表）、`provider`（连接参数）。示例：

```yaml
- ios_command:
  commands:
    - show version
    - show ip interface brief
```



- **`napalm_command`**：可对多厂商网络设备进行统一管理，需要 NAPALM 库支持。常用参数有 `commands`、`provider`（设备类型如 `ios`、`junos`）。示例：

```yaml
- napalm_command:
  commands: ["get_facts", "get_interfaces"]
  provider:
    host: sw01
    username: admin
    password: secret
```



- **`netconf`**：通过 NETCONF 协议管理网络设备。常用参数有 `action`（操作类型如 `get`、`edit_config`）、`config`（配置内容）。示例：

```yaml
- netconf:
  action: edit_config
  config: "<config><interface>...</config>"
```

##### 云服务模块

- **`ec2`**：用于 AWS EC2 实例的管理，可进行创建、启动、停止、终止等操作。常用参数有 `image_id`、`instance_type`、`vpc_subnet_id`、`region`。示例：

```yaml
- ec2:
  image_id: ami-12345
  instance_type: t2.micro
  region: us-east-1
```



- **`azure_rm_virtualmachine`**：用于 Azure 虚拟机的管理。常用参数有 `resource_group`、`name`、`vm_size`、`image`。示例：

```yaml
- azure_rm_virtualmachine:
  resource_group: mygroup
  name: myvm
  vm_size: Standard_D2s_v3
```



- **`gcp_compute_instance`**：用于 Google Cloud 虚拟机的管理。常用参数有 `name`、`machine_type`、`zone`、`image_project`、`image_family`。示例：

```yaml
- gcp_compute_instance:
  name: myvm
  machine_type: n1-standard-1
  zone: us-central1-a
```

#### 高级功能模块

##### 流程控制模块

- **`block`**：可将任务分组，并支持错误处理（使用 `rescue` 和 `always`）。常用参数有 `tasks`（任务列表）、`rescue`（错误处理任务）、`always`（始终执行的任务）。示例：

```yaml
- block:
    - name: 任务 1
      command: risky_command
  rescue:
    - name: 处理错误
      debug: msg="任务失败"
```



- **`include_tasks`**：可动态包含其他任务文件，支持变量传递。常用参数有 `file`（任务文件路径）、`vars`（传递的变量）。示例：

```yaml
- include_tasks: common_tasks.yml
  vars:
    env: prod
```

- **`import_role`**：静态导入角色，在 Playbook 开始时加载，优先级高于 `include_role`。常用参数是 `name`（角色名）。示例：

```yaml
- import_role:
  name: common
```

##### 异步与并行模块

- **`async`**：用于异步执行长时间任务，需配合 `poll` 检查状态。常用参数有 `poll`（轮询间隔，0 表示不等待）、`duration`（超时时间）。示例：

```yaml
- command: long_running_script.sh
  async: 3600
  poll: 30
```

- **`parallel`**：可在多个主机上并行执行任务，需配合 `delegate_to`。常用参数有 `loop`（主机列表）、`delegate_to`（目标主机）。示例：

```yaml
- command: uptime
  loop: "{{ groups.webservers }}"
  delegate_to: "{{ item }}"
```



### 命令行ansible

```bash
ansible 执行临时的命令
#基本格式
ansible <主机模式> -m <模块> -a "<模块参数>" [选项]
关键参数说明

#########################################################
主机模式: 一般就是填想要操作的主机组,写在/etc/ansible/hosts里面
当然也可以填写
all 所有的主机
单个主机ip 192.168.50.11
多个组  web1:web2:web3
~web.* 正则匹配(以web开头的主机名)
#########################################################
```



### ansible-playbook 命令

**基本命令格式**

```bash
ansible-playbook <剧本路径> [选项]
-u <用户名> 指定连接的远程主机
-b 提权(sudo)
--syntax-check 检查剧本语法的正确性
-C 或者 --check 模拟运行
-t <标签> --tags <标签> 仅包含指定标签的任务
--skip-tags <标签> 跳过包含指定标签的任务
-e <变量> 运行时传递变量
-v -vv -vvv  详细输出
--limit <主机模式> 限制剧本在指定主机/组运行
```

**主机清单格式**

```ini
# 直接定义 IP 或主机名
192.168.1.100
web01.example.com

# 分组定义（组名在 [ ] 中）
[webservers]
web01.example.com
web02.example.com

[dbservers]
db01.example.com ansible_ssh_port=2222  # 自定义连接参数

# 连续的多个ip
[web]
192.168.50.[11:50]

# 组嵌套组
[web1]
192.168.50.11
[web2]
192.168.50.12
[jihe:chirdren]
web1
web2

```

编写playbook

#### playbook基本结构:

```yaml
---
- name: Play 名称（描述性标题）
  hosts: 目标主机（如 webservers、192.168.1.100、group1:group2）
  become: yes/no  # 是否提权（默认使用 sudo）
  become_method: sudo/su/pbrun  # 提权方式（默认 sudo）
  gather_facts: yes/no  # 是否收集目标主机信息（默认 yes）
  vars:  # 定义变量（优先级低于命令行、外部文件）
    var1: value1
    var2: value2
  tasks:  # 任务列表
    - name: 任务 1 名称
      module: 参数  # 例如：yum: name=httpd state=present
      register: 变量名  # 注册任务结果到变量
      tags: 标签  # 用于选择性执行（如 install）
      when: 条件表达式  # 条件执行（如 ansible_os_family == 'RedHat'）
      loop: 列表  # 循环（支持简单列表、字典、with_* lookup）
      delegate_to: 主机名  # 任务委托到其他主机（如本地执行）
      #notify: # 触发式任务名称
  handlers:  # 触发式任务（需被 notify 调用）
    - name: 处理程序名称
      module: 参数  # 例如：service: name=httpd state=restarted
  roles:  # 引入角色（路径优先级：当前目录/roles、系统路径）
    - role: 角色名称
      var1: value  # 向角色传递变量
```



#### 变量(variables)

- 定义方式
  - 直接在 Playbook 中用 `vars` 块定义。
  - 从外部文件加载：`vars_files: - vars.yml`。
  - 命令行传入：`ansible-playbook -e "var=value"`。
- **引用方式**：`{{ var_name }}`（支持 Jinja2 表达式）。



**变量管理**

- 敏感变量使用 `ansible-vault` 加密。
- 环境变量通过 `vars_files` 按环境（如 `prod.yml`、`dev.yml`）分离。



#### 任务(Tasks)

- 模块使用

  ：每个任务必须指定模块，常用模块如：

  - 文件操作：`copy`（复制文件）、`file`（管理文件属性）、`template`（渲染模板文件）。
  - 软件管理：`yum`、`apt`、`pip`。
  - 服务管理：`service`、`systemd`。
  - 命令执行：`shell`（执行 shell 命令）、`command`（安全执行命令，不解析 shell 变量）。

- **幂等性**：设计任务时应确保重复执行不改变最终状态（如 `state=present`）



#### **错误处理**

- `ignore_errors: yes`：忽略任务错误继续执行。
- `failed_when: 表达式`：自定义失败条件（如输出包含特定字符串）。
- `changed_when: 表达式`：自定义任务是否触发变更状态。



#### **执行控制**

- **标签（Tags）**：通过 `--tags` 和 `--skip-tags` 选择性执行任务：

```bash
ansible-playbook site.yml --tags "install"  # 仅执行标签为 install 的任务
```

**限制主机**：通过 `--limit` 缩小目标范围：

```bash
ansible-playbook site.yml --limit webservers  # 仅对 webservers 组执行
```





#### 条件判断(when)

```yaml
---
- name: 仅在 RedHat 系统安装 httpd
  yum:
    name: httpd
    state: present
  when: ansible_os_family == 'RedHat'
  #多条件判断
  when:
  	- 条件1
  	- 条件2
  	- 条件3
```



#### 循环(Loops)

```yaml
---
- name: 创建多个用户
  user:
    name: "{{ item }}"
    state: present
  loop:
    - user1
    - user2
```



#### 字典循环:

```yaml
---
- name: 安装多个软件
  yum:
    name: "{{ item.name }}"
    state: "{{ item.state }}"
  loop:
    - { name: httpd, state: present }
    - { name: mysql, state: absent }
```



#### **`with_*` lookup 插件**：

```yaml
---
- name: 遍历文件内容
  debug:
    msg: "{{ item }}"
  with_file: /path/to/file.txt
```



#### 模板(Template)

```yaml
# httpd.conf.j2
ServerName {{ ansible_fqdn }}
Listen {{ http_port | default(80) }}  # 默认值处理
{% if env == 'prod' %}
MaxClients 100
{% else %}
MaxClients 50
{% endif %}
```

**模板文件格式**

一部分简单的nginx的nginx.conf.j2

```jinja2
server {
	listen {{ nginx_port }};
	server_name {{ server_name }};
	
	location / {
		proxy_pass http://{{ proxy_server }};
	}
}
```

模板中的变量,在剧本或者清单中定义变量

```yaml
- hosts: webserver
  vars:
    nginx_port: 8080
    server_name: example.com
    proxy_server: 192.168.1.100
  tasks:
  	- name: Generate Nginx configuration
  	  template:
  	  	src: nginx.conf.j2
  	  	dest: /etc/nginx/sites-available/default
```

**本文件的内容:在模板文件中，使用双花括号 `{{ }}` 引用变量。例如，上述模板中的 `{{ nginx_port }}` 会被替换为 `8080`。**



#### **Handler 与 Notify**

```yaml
tasks:
  - name: 修改配置文件
    template:
      src: httpd.conf.j2
      dest: /etc/httpd/conf/httpd.conf
    notify: 重启 httpd 服务  # 触发同名 handler

handlers:
  - name: 重启 httpd 服务
    service:
      name: httpd
      state: restarted
```

#### 角色(Roles)

**角色（Roles）**：将功能模块化（如 `webserver`、`database` 角色），目录结构遵循：

```planintext
roles/
  role_name/
    tasks/        # 主任务文件（main.yml）
    handlers/     # 处理程序
    vars/         # 角色变量（默认变量在 defaults/main.yml，用户变量在 vars/main.yml）
    files/        # 静态文件
    templates/    # 模板文件
    meta/         # 依赖声明（meta/main.yml）
```

- **分拆文件**：复杂 Playbook 可分拆为 `site.yml`（入口）、`tasks/`、`vars/`、`handlers/` 等目录。









### 其他的实用命令

**查看模块文档**

```bash
ansible-doc -l #列出所有模块
ansible-doc service #查看指定模块的参数和用法
```







## 剧本

deployLAMP.yml

```yaml
- name: install mysql
  hosts: 192.168.50.80
  tasks:
    - name: install dependency packages (mysql)
      yum:
        name: "{{ item.name }}"
        state: "{{ item.state }}"
      loop:
        - { name: rsync,state: present }

    - name: copy mysql packages (mysql)
      synchronize:
        src: /tmp/mysql5.7/
        dest: /usr/local/mysql5.7

    - name: copy my.cnf
      copy:
        src: /tmp/my.cnf.mysql01
        dest: /etc/my.cnf

    - name: create mysql group
      group:
        name: mysql
        gid: 27
        state: present

    - name: create mysql user
      user:
        name: mysql
        uid: 27
        group: mysql
        home: /var/lib/mysql
        shell: /bin/false
        create_home: no

    - name: create necessary directories
      file:
        path: "{{ item }}"
        state: directory
        owner: mysql
        group: mysql
        mode: '0755'
      loop:
        - /var/lib/mysql
        - /var/log/mysqld
        - /var/run/mysqld

    - name: create mysql tmpfiles config
      copy:
        src: /tmp/mysql.config
        dest: /usr/lib/tmpfiles.d/mysql.conf

    - name: write mysql path
      shell: echo "export  PATH=${PATH}:/usr/local/mysql5.7/bin" > /etc/profile.d/mysql.sh

    - name: source path
      shell: source /etc/profile

    - name: copy service script
      copy:
        src: /usr/local/mysql5.7/support-files/mysql.server
        dest: /etc/init.d/mysqld

    - name: installation mysql
	  shell: |
		

```

**mysql 二进制安装**

**简化版**

```yaml
---
- name: deployMysql
  hosts: nfs
  tasks:
    - name: yum packages
      yum:
        name: "{{ item.name }}"
        state: "{{ item.state }}"
      loop:
        - { name: rsync, state: present }

    - name: copy file
      unarchive:
        src: /tmp/mysql-5.7.40-linux-glibc2.12-x86_64.tar.gz
        dest: /usr/local/

    - name: rename mysql file
      shell: mv mysql-5.7.40-linux-glibc2.12-x86_64 mysql5.7
      args:
        chdir: /usr/local/

    - name: write my.cnf
      copy:
        dest: /etc/my.cnf
        content: |
          [mysql]
          port=3306
          socket=/var/lib/mysql/mysql.sock

          [mysqld]
          user=mysql
          port=3306
          symbolic-links=0
          basedir=/usr/local/mysql5.7
          datadir=/var/lib/mysql
          socket=/var/lib/mysql/mysql.sock
          log-error=/var/log/mysqld/mysqld.log
          pid-file=/var/run/mysqld/mysqld.pid
          character-set-server=utf8mb4
          collation-server=utf8mb4_general_ci
          skip-name-resolve

    - name: create user
      shell: |
        groupadd  -g27 mysql
        useradd  -u27 -g27 -M -d/var/lib/mysql -s/bin/false  mysql
        mkdir  /var/lib/mysql
        mkdir  /var/log/mysqld
        mkdir  /var/run/mysqld
        chown mysql:mysql   /var/lib/mysql/
        chown mysql:mysql   /var/log/mysqld/
        chown mysql:mysql   /var/run/mysqld/

    - name: write tmpfiles
      copy:
        dest: /usr/lib/tmpfiles.d/mysql.conf
        content: |
          d  /var/run/mysqld  0755  mysql  mysql  -

    - name: write PATH
      copy:
        dest: /etc/profile.d/mysql.sh
        content: |
          #! /bin/bash
          export  PATH=${PATH}:/usr/local/mysql5.7/bin

    - name: source path
      shell: source /etc/profile

    - name: cp systemd
      shell: cp /usr/local/mysql5.7/support-files/mysql.server   /etc/init.d/mysqld

    - name: initialize mysql
      shell: /usr/local/mysql5.7/bin/mysqld --defaults-file=/etc/my.cnf --initialize-insecure --user=mysql --basedir=/usr/local/mysql5.7 --datadir=/var/lib/mysql

    - name: start mysql
      shell: /etc/init.d/mysqld start

```

**优化版**

```yaml
- name: deployMysql
  hosts: mysql
  become: true  # 使用 root 权限执行任务
  vars:
    mysql_version: "5.7.40"
    mysql_tarball: "mysql-{{ mysql_version }}-linux-glibc2.12-x86_64.tar.gz"
    mysql_src_path: "/tmp/{{ mysql_tarball }}"
    mysql_dest_dir: "/usr/local"
    mysql_dir_name: "mysql5.7"
    mysql_user: "mysql"
    mysql_group: "mysql"
    mysql_user_uid: 27
    mysql_group_gid: 27
    mysql_port: 3306
    mysql_socket: "/var/lib/mysql/mysql.sock"
    mysql_basedir: "{{ mysql_dest_dir }}/{{ mysql_dir_name }}"
    mysql_datadir: "/var/lib/mysql"
    mysql_log_error: "/var/log/mysqld/mysqld.log"
    mysql_pid_file: "/var/run/mysqld/mysqld.pid"
    mysql_charset: "utf8mb4"
    mysql_collation: "utf8mb4_general_ci"

  tasks:
    - name: copy and extract mysql file
      unarchive:
        src: "{{ mysql_src_path }}"
        dest: "{{ mysql_dest_dir }}"
        remote_src: true  # 表示文件已经在远程主机上

    - name: rename mysql directory
      file:
        src: "{{ mysql_dest_dir }}/mysql-{{ mysql_version }}-linux-glibc2.12-x86_64"
        dest: "{{ mysql_dest_dir }}/{{ mysql_dir_name }}"
        state: link  # 创建软链接
        force: true  # 强制覆盖已存在的链接

    - name: create mysql group
      group:
        name: "{{ mysql_group }}"
        gid: "{{ mysql_group_gid }}"
        state: present

    - name: create mysql user
      user:
        name: "{{ mysql_user }}"
        uid: "{{ mysql_user_uid }}"
        group: "{{ mysql_group }}"
        home: "{{ mysql_datadir }}"
        shell: "/bin/false"
        create_home: false
        state: present

    - name: create necessary directories
      file:
        path: "{{ item }}"
        state: directory
        owner: "{{ mysql_user }}"
        group: "{{ mysql_group }}"
        mode: '0755'
      loop:
        - "{{ mysql_datadir }}"
        - "/var/log/mysqld"
        - "/var/run/mysqld"

    - name: write my.cnf
      template:
        src: my.cnf.j2
        dest: /etc/my.cnf
        mode: '0644'

    - name: write tmpfiles
      copy:
        dest: /usr/lib/tmpfiles.d/mysql.conf
        content: |
          d  /var/run/mysqld  0755  {{ mysql_user }}  {{ mysql_group }}  -

    - name: write PATH
      copy:
        dest: /etc/profile.d/mysql.sh
        content: |
          #! /bin/bash
          export  PATH=${PATH}:{{ mysql_basedir }}/bin
        mode: '0755'

    - name: initialize mysql
      command: "{{ mysql_basedir }}/bin/mysqld --defaults-file=/etc/my.cnf --initialize --user={{ mysql_user }} --basedir={{ mysql_basedir }} --datadir={{ mysql_datadir }}"
      register: mysql_init_output
      ignore_errors: false  # 初始化失败时停止执行

    - name: display initial password
      debug:
        msg: "Initial MySQL password: {{ mysql_init_output.stdout_lines | select('match', 'A temporary password is generated for root@localhost:') | list | first | regex_replace('.*: (.*)', '\\1') }}"

    - name: copy systemd service file
      copy:
        src: "{{ mysql_basedir }}/support-files/mysql.server"
        dest: /etc/init.d/mysqld
        mode: '0755'

    - name: start mysql service
	  shell:  /etc/init.d/mysqld start
```



**安装nginx**

```yaml
---
- name: install nginx
  tags: install
  hosts: web
  tasks:
    - name: install packages
      yum:
        name:
          - gcc
          - pcre-devel
          - zlib-devel
        state: present

    - name: useradd nginx
      user:
        name: nginx
        createhome: no
        shell: /sbin/nologin

    - name: untar nginx
      unarchive:
        src: /opt/nginx-1.20.2.tar.gz
        dest: /opt

    - name: compile
      command: ./configure --prefix=/usr/local/nginx --user=nginx --group=nginx
      args:
        chdir: /opt/nginx-1.20.2

    - name: make
      command: make
      args:
        chdir: /opt/nginx-1.20.2

    - name: make
      command: make install
      args:
        chdir: /opt/nginx-1.20.2

    - name: copy servive
      copy:
        dest: /usr/lib/systemd/system/nginx.service
        content: |
        	[Unit]
			Description=nginx web service
			Documentation=http://nginx.org/en/docs/
			After=network.target

			[Service]
			Type=forking
			PIDFile=/usr/local/nginx/logs/nginx.pid
			ExecStartPre=/usr/local/nginx/sbin/nginx -t -c /usr/local/nginx/conf/nginx.conf
			ExecStart=/usr/local/nginx/sbin/nginx
			ExecReload=/usr/local/nginx/sbin/nginx -s reload
			ExecStop=/usr/local/nginx/sbin/nginx -s stop
			PrivateTmp=true

			[Install]
			WantedBy=default.target

    - name: reload nginx service
      shell: systemctl daemon-reload

    - name: link
      file:
        src: /usr/local/nginx/sbin/nginx
        path: /usr/bin/nginx
        state: link

    - name: start nginx
      service:
        name: nginx
        state:　restarted
 
#- name: stop
#  tags: stop
#  hosts: web
#  service:
#    name: nginx
#    state: stopped

```













































# SaltStack

## 安装部署

1. **安装Master节点**

```bash
# 添加 SaltStack 仓库
yum install -y https://repo.saltproject.io/py3/redhat/7/x86_64/latest/salt-repo-latest-2.el7.noarch.rpm
# 更新仓库缓存
yum clean expire-cache
# 安装 Salt Master
yum install -y salt-master
# 启动 Salt Master 服务
systemctl start salt-master
# 设置开机自启
systemctl enable salt-master
```

2. **安装minion节点**

```bash
# 添加 SaltStack 仓库
yum install -y https://repo.saltproject.io/py3/redhat/7/x86_64/latest/salt-repo-latest-2.el7.noarch.rpm
# 更新仓库缓存
yum clean expire-cache
# 安装 Salt Minion
yum install -y salt-minion
```

​	**配置minion节点**

修改 `/etc/salt/minion` 文件,找到`master` 配置项,将其值设置为Master节点的ip地址或主机名:

```ini
###在此行修改
master: <master_ip_or_hostname>

###保存退出后,启动minion服务并设置开机自启
systemctl start salt-minion
systemctl enable salt-minion

```

​	**认证minion节点**

在Master节点上,使用以下命令查看待认证的minion节点

```bash
salt-key -L
```

使用以下命令接受待定minion节点的认证请求:

```bash
salt-key -a <minion_id>
```

或者接受所有待认证的minion节点:

```bash
salt-key -A
```



## 基础使用

**远程执行**

在Master节点上,使用salt命令可以在minion节点上执行命令

```bash
salt '*' cmd.run 'ls'
#所有的minion节点运行ls命令
```

```bash
salt 'minion1' cmd.run 'ls'
#在minion1上运行ls
```



**配置管理**

SaltStack 使用状态文件（State Files）来进行配置管理。状态文件通常存放在 `/srv/salt` 目录下。



**创建状态文件**

```yaml
###vim  /srv/salt/nginx.sls
nginx:
  pkg.installed: []
  service.running:
  	- require:
  	  - pkg: nginx
```

**应用状态文件**

在Master节点使用写好的状态文件

```bash
salt '*' state.apply nginx
```



## 高级应用

### **支柱**

支柱用于存储敏感信息和特定于节点的数据

**配置支柱**

```bash
#vim /etc/salt/master

#找到pillar_roots配置项
pillar_roots:
  base:
    - /srv/pillar
```

**重启Salt Master服务**

```bash
systemctl restart salt-master
```



##### 创建支柱文件

在 `/srv/pillar` 目录下创建 `top.sls` 文件，用于指定哪些 Minion 节点应用哪些支柱数据：



```yaml
base:
  '*':
    - common
```



创建 `/srv/pillar/common.sls` 文件，存储通用的支柱数据，例如：

```yaml
database_password: "secretpassword"
```

##### 使用支柱数据

在状态文件中可以使用支柱数据，例如 `/srv/salt/mysql.sls`：

```yaml
mysql_config:
  file.managed:
    - name: /etc/mysql/my.cnf
    - source: salt://mysql/my.cnf
    - template: jinja
    - context:
      db_password: {{ pillar['database_password'] }}
```

#### 反应器（Reactor）

反应器用于实现事件驱动的自动化。

##### 配置反应器

编辑 `/etc/salt/master` 文件，找到 `reactor` 配置项，设置反应器规则，例如：

```plaintext
reactor:
  - 'salt/minion/*/start':
    - /srv/reactor/minion_start.sls
```



这里表示当有 Minion 节点启动时，触发 `/srv/reactor/minion_start.sls` 反应器文件。

##### 创建反应器文件

在 `/srv/reactor` 目录下创建 `minion_start.sls` 文件，例如：

```yaml
send_email:
  local.cmd.run:
    - tgt: <email_minion_id>
    - arg:
      - "send_email.sh 'New Minion started: {{ data['id'] }}'"
```



这个反应器文件在有新 Minion 节点启动时，会在指定的 Minion 节点上执行 `send_email.sh` 脚本发送邮件通知。

#### 编排（Orchestration）

编排用于按顺序执行多个状态文件或任务。

##### 创建编排文件

在 `/srv/salt` 目录下创建 `orch.sls` 文件，例如：

```yaml
web_setup:
  salt.state:
    - tgt: 'webservers'
    - sls:
      - nginx
      - php

db_setup:
  salt.state:
    - tgt: 'dbservers'
    - sls:
      - mysql
```



这个编排文件会先在 `webservers` 组的 Minion 节点上应用 `nginx` 和 `php` 状态文件，然后在 `dbservers` 组的 Minion 节点上应用 `mysql` 状态文件。

##### 执行编排任务

在 Master 节点上使用以下命令执行编排任务：

```bash
salt-run state.orchestrate orch
```

### 自定义模块和状态

#### 自定义执行模块

可以在 `/srv/salt/_modules` 目录下创建自定义的执行模块。例如，创建 `my_module.py` 文件：

```python
def my_function():
    return "This is a custom function"
```



使用以下命令同步模块到 Minion 节点：

```bash
salt '*' saltutil.sync_modules
```

然后在 Master 节点上可以调用自定义函数：

```bash
salt '*' my_module.my_function
```

#### 自定义状态模块

在 `/srv/salt/_states` 目录下创建自定义状态模块。例如，创建 `my_state.py` 文件：

```python
def my_state(name):
    ret = {
        'name': name,
        'changes': {},
        'result': True,
        'comment': 'My custom state executed successfully'
    }
    return ret
```

使用以下命令同步状态模块到 Minion 节点：

```bash
salt '*' saltutil.sync_states
```

在状态文件中可以使用自定义状态：

```yaml
my_custom_state:
  my_state.present:
    - name: test
```
