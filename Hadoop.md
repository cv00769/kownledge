# Hadoop

## hadoop的核心组件

### HDFS

​	节点包括 **NameNode**（仅一个），它在 HDFS 内部提供元数据服务；**DataNode**，它为 HDFS 提供存储块。由于仅存在一个 NameNode，因此这是 HDFS 的一个缺点（单点失败）。

​    存储在 HDFS 中的文件被分成块，然后将这些块复制到多个计算机中（DataNode）。这与传统的 RAID 架构大不相同。块的大小（通常为 64MB）和复制的块数量在创建文件时由客户机决定。NameNode 可以控制所有文件操作。**HDFS 内部的所有通信都基于标准的 TCP/IP 协议。**

#### NameNode

​	NameNode 是一个通常在 HDFS 实例中的单独机器上运行的软件。它负责管理文件系统名称空间和控制外部客户机的访问。
