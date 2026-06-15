# Jenkins

## 工作流程

**开发人员提交到git仓库---->jenkins在git仓库webhook自动触发,代码推送后自动通知jenkins**

**---->拉取代码到jenkins的工作空间,进行编译和打包---->jenkins自动测试用例,安全扫描---->**

拓展工具





## 安装jenkins

### 下载安装JDK

下载和jenkins要求对应的jdk

```bash
cd /tmp
tar -xf jarXXXXX
mv jarxxxx /usr/local/jdk
```



```bash
vim /etc/profile.d/jdk.sh
```

```bash
#! /bin/bash
JAVA_HOME=/usr/local/jdk
JRE_HOME=$JAVA_HOME/jre
PATH=$PATH:$JAVA_HOME/bin:$JRE_HOME/bin
CLASSPATH=$JAVA_HOME/lib/dt.jar:$JAVA_HOME/lib/tools.jar:$JRE_HOME/lib
export JAVA_HOME JRE_HOME CLASSPATH
```

```bash
source /etc/profile
```

### 下载安装jenkins

阿里镜像源:

```html
https://mirrors.aliyun.com/jenkins/
```

**环境准备**

```bash
yum localinstall -y jenkins
yum install dejavu-sans-fonts fontconfig xorg-x11-server-Xvfb
```

**修改配置**

```bash
vim /usr/lib/systemd/system/jenkins.service
```

```bash
 ...
 50 # The Java home directory. When left empty, JENKINS_JAVA_CMD and PATH are consulted.
 51 Environment="JAVA_HOME=/usr/local/jdk"
...
 66 # Port to listen on for HTTP requests. Set to -1 to disable.
 67 # To be able to listen on privileged ports (port numbers less than 1024),
 68 # add the CAP_NET_BIND_SERVICE capability to the AmbientCapabilities
 69 # directive below.
 70 Environment="JENKINS_PORT=8080"
...
```

```bash
systemctl daemon-reload
systemctl start jenkins
```



```tex
访问浏览器
IP地址:8080
```



![](D:\photo\2.png)

![](D:\photo\3.png)



流水线语句

```groovy
pipeline {
    agent {
        node {
            label "master"
        }
    }
    stages {
        stage("ssh nopasswd") {
            steps {
                sh '''
                    which expect &>/dev/null
                    sudo yum install -y expect --enablerepo=base
                    sudo usermod -s /bin/bash jenkins
                    test -d /var/lib/jenkins/.ssh || mkdir /var/lib/jenkins/.ssh
                    /usr/bin/expect <<EOF
                    spawn ssh-keygen
                    expect {
                        "*" { send "\r"; exp_continue }
                        "*(y/n)?" { send "n\r"; exp_continue }
                    }
                    EOF
                    /usr/bin/expect <<EOF
                    spawn ssh-copy-id 192.168.50.12
                    expect {
                        "*(yes/no)" { send "yes\r"; exp_continue }
                        "*password:" { send ""; exp_continue }
                    }
                    EOF
                '''
            }
        }
        stage("install http") {
            steps {
                sh '''
                    if ps -C httpd &> /dev/null; then
                        exit
                    else
                        yum -y install httpd
                        systemctl enable httpd
                        systemctl start httpd
                        firewall-cmd --permanent --add-port=80/tcp
                        firewall-cmd --reload
                    fi
                '''
            }
        }
    }
}
```

```groovy
node('master') {
    stage('ssh nopasswd') {
        steps {
            sh '''
                which expect &>/dev/null
                sudo yum install -y expect --enablerepo=base
                sudo usermod -s /bin/bash jenkins
                test -d /var/lib/jenkins/.ssh || mkdir /var/lib/jenkins/.ssh
                /usr/bin/expect <<EOF
                spawn ssh-keygen
                expect {
                    "*" { send "\r"; exp_continue }
                    "*(y/n)?" { send "n\r"; exp_continue }
                }
                EOF
                /usr/bin/expect <<EOF
                spawn ssh-copy-id 192.168.50.12
                expect {
                    "*(yes/no)" { send "yes\r"; exp_continue }
                    "*password:" { send ""; exp_continue }
                }
                EOF
            '''
        }
    }
    stage('install http') {
        steps {
            sh '''
                if ps -C httpd &> /dev/null; then
                    exit
                else
                    yum -y install httpd
                    systemctl enable httpd
                    systemctl start httpd
                    firewall-cmd --permanent --add-port=80/tcp
                    firewall-cmd --reload
                fi
            '''
        }
    }
}

```



```groovy
node("server03"){
    stage("clone web"){
    sh '''
    which git || yum install -y git
    cd /root/.jenkins/workspace/jb
    if test -d .git
    then
    	git pull http://192.168.50.8/root/jb.git main
    else
    	rm -rf *
    	git clone http://192.168.50.8/root/jb.git .
    fi
    '''
	}
    
    stage("mv"){
        sh 'rm -rf /var/www/html/*'
        sh 'mv /root/.jenkins/workspace/jb/* /var/www/html/'
    }
}
```

```groovy
node("built-in"){
    stage("insert nginx"){
    sh '''
	echo "正在安装依赖..."
	yum install -y wget zlib-devel pcre-devel gcc openssl
	
	# 删除 yum 安装的 nginx
	echo "如果存在yum安装的nginx，先移除..."
	yum remove -y nginx
	
	#安装nginx源码包
	wget https://nginx.org/download/nginx-1.20.2.tar.gz .
	tar -xf nginx-1.20.2.tar.gz
	cd nginx-1.20.2
	./configure --with-http_ssl_modul
	#编译并安装
	make && make install
	# 设置开机自启
	echo "/usr/local/nginx/sbin/nginx" >> /etc/rc.d/rc.local
	chmod +x /etc/rc.d/rc.local
	
	# 配置环境变量
	echo "export PATH=\$PATH:/usr/local/nginx/sbin/nginx" > /etc/profile.d/nginx.sh
	chmod +x /etc/profile.d/nginx.sh
	source /etc/profile.d/nginx.sh
	
	#修改nginx的配置文件
	echo "修改配置文件"
	
	cat > /usr/local/nginx/conf/nginx.conf << EOF
worker_processes  1;
events {
    worker_connections  1024;
}
http {
    include       mime.types;
    default_type  application/octet-stream;
    sendfile        on;
    keepalive_timeout  65;
    upstream web {
        server 192.168.50.13;
        server 192.168.50.14;
    }
    server {
        listen       80;
        server_name  localhost;
        location / {
            proxy_pass   http://web;
        }
        error_page   500 502 503 504  /50x.html;
        location = /50x.html {
            root   html;
        }
    }
}
	EOF
	
	#启动nginx
	/usr/local/bin/nginx
    '''
	}
}

node("server03"){
    stage("insert nginx"){
            sh '''
	echo "正在安装依赖..."
	yum install -y wget zlib-devel pcre-devel gcc openssl
	
	# 删除 yum 安装的 nginx
	echo "如果存在yum安装的nginx，先移除..."
	yum remove -y nginx
	
	#安装nginx源码包
	wget https://nginx.org/download/nginx-1.20.2.tar.gz .
	tar -xf nginx-1.20.2.tar.gz
	cd nginx-1.20.2
	./configure --with-http_ssl_modul
	#编译并安装
	make && make install
	# 设置开机自启
	echo "/usr/local/nginx/sbin/nginx" >> /etc/rc.d/rc.local
	chmod +x /etc/rc.d/rc.local
	
	# 配置环境变量
	echo "export PATH=\$PATH:/usr/local/nginx/sbin/nginx" > /etc/profile.d/nginx.sh
	chmod +x /etc/profile.d/nginx.sh
	source /etc/profile.d/nginx.sh
	
	#修改nginx的配置文件
	echo "修改配置文件"
	
	cat > /usr/local/nginx/conf/nginx.conf << EOF
worker_processes  1;
events {
    worker_connections  1024;
}
http {
    include       mime.types;
    default_type  application/octet-stream;
    sendfile        on;
    keepalive_timeout  65;
    server {
        listen       80;
        server_name  localhost;
        location / {
            root   html;
        }
        error_page   500 502 503 504  /50x.html;
        location = /50x.html {
            root   html;
        }
    }
}
	EOF
	
	#启动nginx
	/usr/local/bin/nginx
	'''
    }
}
node("server04"){
    stage("insert nginx"){
            sh '''
	echo "正在安装依赖..."
	yum install -y wget zlib-devel pcre-devel gcc openssl
	
	# 删除 yum 安装的 nginx
	echo "如果存在yum安装的nginx，先移除..."
	yum remove -y nginx
	
	#安装nginx源码包
	wget https://nginx.org/download/nginx-1.20.2.tar.gz .
	tar -xf nginx-1.20.2.tar.gz
	cd nginx-1.20.2
	./configure --with-http_ssl_modul
	#编译并安装
	make && make install
	# 设置开机自启
	echo "/usr/local/nginx/sbin/nginx" >> /etc/rc.d/rc.local
	chmod +x /etc/rc.d/rc.local
	
	# 配置环境变量
	echo "export PATH=\$PATH:/usr/local/nginx/sbin/nginx" > /etc/profile.d/nginx.sh
	chmod +x /etc/profile.d/nginx.sh
	source /etc/profile.d/nginx.sh
	
	#修改nginx的配置文件
	echo "修改配置文件"
	
	cat > /usr/local/nginx/conf/nginx.conf << EOF
worker_processes  1;
events {
    worker_connections  1024;
}
http {
    include       mime.types;
    default_type  application/octet-stream;
    sendfile        on;
    keepalive_timeout  65;
    server {
        listen       80;
        server_name  localhost;
        location / {
            root   html;
        }
        error_page   500 502 503 504  /50x.html;
        location = /50x.html {
            root   html;
        }
    }
}
	EOF
	
	#启动nginx
	/usr/local/bin/nginx
	'''
    }
}
```

