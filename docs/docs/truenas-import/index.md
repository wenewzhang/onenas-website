# 如何导入TrueNAS ZFS数据集!

从 TrueNAS 迁移到 OneNAS 时，原来的数据集不能设置权限, 为什么?

## 原因分析
OneNAS 采用的是简单的权限管理方式, 权限对象有"拥有者" 与"其他人"两类, 因此, OneNAS 放弃了ACL(Access Control List，访问控制列表）,
如果你的ZFS数据集启用了ACL, 那么, 在导入到OneNAS 系统后,需要关闭ACL才可以正常操作!

## 接入ZFS数据集的步骤
1. 将ZFS硬盘接入OneNAS系统

2. 导入有两种方式,
   ![导入](../../images/storage/import-zfs.webp)


### 导入（普通导入）

- 表单字段：
  - **数据池名称**：从离线池中下拉选择；
  - **挂载目录**（mount_point）：可填，如 `/mnt/pool1`，指定导入后的挂载路径；
  - **随系统启动自动挂载**（boot_enabled）：勾选后开机自动挂载该池。
- 定位：面向常规场景的"傻瓜式"导入——选池、指定挂载点和是否开机自启即可完成。

### 高级导入

- 表单字段：
  - **数据池名称**：同样的下拉选择；
  - **只读**（readonly）：`false`/`true`，选择是否以只读方式导入（保护数据不被写入）；
  - **强制导入**（force）：勾选后显示警告——"请确认磁盘未被其它系统同时使用，同时，强制导入将会放弃不完整的日志！"，相当于 `zpool import -f`，用于磁盘被其它系统占用或日志不完整等无法正常导入的情况。
- 没有挂载目录和开机自启选项；并且该操作**仅管理员可执行**。

!!! warning "数据安全警告"
    如非必要,不要使用**强制导入**, 可以先使用**只读**导入!

### 重新设置并关闭ACL
Photos数据集是在TrueNAS里开启了ACL的,在rsync-server备份时,会有如下提示:
```
rsync: [sender] opendir "Photos" (in jimmyzhang) failed: Permission denied (13)
```
root下设置权限也不能操作
```
root@onenas:/nas/jimmyzhang# chmod 755 Photos
chmod: changing permissions of 'Photos': Operation not permitted
```

## 解决办法
在webui按下面的步骤来操作
![数据集的高级设置](../../images/storage/dataset-adv.webp)
![修改数据集的ACL模式](../../images/storage/dataset-acl.webp)

或者, 在终端里用如下命令来操作:
```
root@onenas:/nas/jimmyzhang# zfs get aclmode /nas/jimmyzhang/Photos
NAME                       PROPERTY  VALUE        SOURCE
nas/jimmyzhang/Photos  aclmode   restricted   local


root@onenas:/nas/jimmyzhang# zfs set aclmode=passthrough nas/jimmyzhang/Photos
root@onenas:/nas/jimmyzhang# zfs get aclmode /nas/jimmyzhang/Photos
NAME                       PROPERTY  VALUE        SOURCE
nas/jimmyzhang/Photos  aclmode   passthrough  local

root@onenas:/nas/jimmyzhang# # setfacl -b /nas/jimmyzhang/Photos
root@onenas:/nas/jimmyzhang# chmod 755 Photos
root@onenas:/nas/jimmyzhang# chmod -R 755 Photos
```