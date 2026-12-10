# 让吃灰十年的旧电脑重获新生：用 OneNAS + Rsync 同步主 NAS 的相册与视频

家里是否有一台落满灰尘的旧笔记本？它性能不算差，网口也在，只是被新设备取代后就一直闲置。本文记录如何把这样一台**吃灰十年的旧电脑**，用一块 1TB 硬盘分出 **60G 系统盘 + 900G 数据盘**，安装 OneNAS 后变身为一台**数据备份机**，通过 Rsync 定时把主 NAS 上的相册与视频同步过来。

```
主 NAS（rsync-server，模块 photos）
        │  局域网 rsync or SSH，每天 02:00
        ▼
旧笔记本 OneNAS（rsync-client，定时任务）
        │  60G 系统盘 + 900G 数据盘
        ▼
/photos/jimmyzhang/  ← 相册与视频的异地副本
```

## 为什么要这么做

- ♻️ **旧物利用**：十年前的笔记本性能足够跑轻量服务，扔了可惜
- 💾 **一块硬盘两用**：60G 装系统，剩下约 900G 全部作为数据盘
- 🔁 **自动同步**：用 OneNAS 内置的 Rsync 应用，定时增量同步，无需人工干预
- 🔒 **数据安全**：主 NAS 之外的另一份副本，防误删、防硬盘故障
- 🖥️ **全图形化**：安装、建容器、建任务都在 Web 界面完成，不用敲命令

!!! note "为什么选 Rsync"
    Rsync 是经典的增量同步工具：只传输变化的文件，支持断点续传，配合 cron 可以实现定时自动同步。照片视频通常只增不改，非常适合用 Rsync 做单向备份。

## 方案总览

整个方案分四个阶段：

1. 旧笔记本安装 OneNAS，系统盘按百分比分配（60G 系统 / 约 900G 数据）
2. 在 OneNAS 应用中心安装 `rsync-server` 与 `rsync-client` 两个容器
3. 在**主 NAS**上配置 `rsync-server`：设置相册模块、设置访问账号 或 SSH 证书
4. 在**旧笔记本**上配置 `rsync-client`：建立定时任务，把主 NAS 的相册拉到 900G 数据盘


## 第一步：找到吃灰的旧笔记本

这台 ThinkPad 就是本次的主角——一台放了十年的旧笔记本，键盘和掌托都落了灰，但开机一切正常，带有 RJ45 网口，完全满足 OneNAS 的安装要求。

![吃灰十年的旧笔记本](../images/rsync/old-notebook.webp)

!!! note "安装前检查"
    OneNAS 需要一台**带网口的 PC 或笔记本**，以及至少一块硬盘（系统盘至少 5G，推荐 60G），详细准备事项见[5分钟快速安装 OneNAS](../quick-start/index.md)。

## 第二步：安装 OneNAS 并划分系统盘与数据盘

用 Rufus 制作启动 U 盘后，从 U 盘启动进入安装程序。参考[5分钟快速安装 OneNAS](../quick-start/index.md)完成语言选择、磁盘擦除确认、Swap 与 Root 密码设置。

到**分区设置**这一步时，关键是要选择 **percentage（按磁盘容量百分比设置）**，而不是 full（整个磁盘用作系统盘）：

![安装时选择按百分比设置系统分区](../images/rsync/onenas-system-boot-partition.webp)

- **full**：整个磁盘都用作系统盘——这样 1T 硬盘就全被系统占了，不可取
- **percentage**：按磁盘容量百分比设置系统分区，剩余空间自动留作数据盘

对于 1TB 硬盘，按约 **6%** 分配系统分区即可得到约 60G 系统盘，剩余约 900G 作为数据盘使用。

## 第三步：在应用中心安装 Rsync 应用

登录 OneNAS Web 界面后，进入 **Docker 应用**页面，在推荐应用中可以看到 `rsync-server` 与 `rsync-client` 两个镜像，点击即可安装：

![OneNAS 应用中心推荐的 rsync-server 与 rsync-client](../images/rsync/recommend-onenas-apps.webp)

- **rsync-server**：在主 NAS 上运行，把相册目录作为 rsync 模块共享出来
- **rsync-client**：在旧笔记本上运行，定时从主 NAS 拉取数据

## 第四步：在主 NAS 上创建 rsync-server 容器

在主 NAS 的 Docker 应用页面创建 `rsync-server` 容器，关键配置如下：

![在 OneNAS 上创建 rsync-server 容器](../images/rsync/create-rsync-server-on-onenas.webp)

| 配置项 | 填写内容 | 说明 |
|--------|----------|------|
| 镜像 | `docker.io/wenewboy/rsync-server:latest` | 推荐应用一键填入 |
| 名称 | `rsynces` | 可自定义 |
| 环境变量 | `RSYNC_MODULES = photos:/photos` | 定义模块名 `photos`，对应容器内 `/photos` 目录 |
| 端口映射 | `873→873`、`2222→2222`、`8888→8888` | 873 为 rsync daemon，2222 为 SSH，8888 为管理界面 |
| 卷映射 | `/Photos : /photos`（**只读**） | 把主 NAS 的相册目录挂进容器，勾选只读更安全 |
| 重启策略 | `always` + 自动启动 | 开机自启，长期稳定运行 |

!!! note "目录要对应真实存放位置"
    卷映射左侧 `/Photos` 是主 NAS 上实际存放相册视频的数据集路径，请按你的实际情况选择；右侧 `/photos` 对应环境变量里的模块路径，保持 `/photos` 即可。

### 配置访问账号与 SSH 证书

容器创建并启动后，在浏览器访问主 NAS 的 `8888` 端口，进入 **rsync-server 管理**页面：

![rsync-server 的访问账号与证书管理页面](../images/rsync/rsync-server-access-account.webp)

按页面提示完成两件事：

1. **rsync 访问凭据**：把默认用户名 `rsyncuser` 改成一个自己设定的用户名，并点击**保存并应用**。修改后立即对 rsync daemon 与 SSH 生效。
2. **生成客户端证书（SSH 密钥对）**：填写证书名称（如 `rsync-client`）和备注，点击**生成证书**。程序会生成 ed25519 密钥对，公钥自动加入该用户的 `authorized_keys`，客户端用私钥即可通过 rsync over SSH 访问。

!!! warning "私钥要下载保存"
    生成证书后请把私钥下载并妥善保存，第五步在客户端创建任务时会用到。私钥等同于访问凭据，不要泄露。

## 第五步：在旧笔记本上创建 rsync-client 容器

回到旧笔记本的 OneNAS，创建 `rsync-client` 容器：

![在 OneNAS 上创建 rsync-client 容器](../images/rsync/create-rsync-client-on-onenas.webp)

| 配置项 | 填写内容 | 说明 |
|--------|----------|------|
| 镜像 | `docker.io/wenewboy/rsync-client:latest` | 推荐应用一键填入 |
| 名称 | `rc` | 可自定义 |
| 端口映射 | `5000→5000` | 客户端管理界面 |
| 卷映射 | `/Photos : /photos`（**不勾选只读**） | 旧笔记本 900G 数据盘中用于存放同步副本的目录，必须可写 |
| 重启策略 | `always` + 自动启动 | 开机自启，保证定时任务持续运行 |

!!! note "卷映射要指向 900G 数据盘"
    这里的 `/Photos` 应选择旧笔记本数据盘上的目录（即第二步安装时除系统盘外的剩余空间），副本会持续写入这里。900G 空间足够存放大量照片视频。

## 第六步：在客户端建立同步任务

容器启动后，在浏览器访问旧笔记本的 `5000` 端口，进入 **Rsync 同步管理**页面。先查看任务列表：

![rsync-client 的任务列表](../images/rsync/rsync-client-task-list.webp)

任务列表展示了每个任务同步源→目标、计划、状态、下次运行时间，并提供**立即同步、日志、编辑**等操作。页面顶部还给出了 Cron 示例：

- `*/5 * * * *`：每 5 分钟
- `0 2 * * *`：每天 02:00
- `0 */6 * * *`：每 6 小时
- `0 3 * * 1`：每周一 03:00
- 留空：仅手动执行

点击**新建任务**，按下面的配置填写：

![在 rsync-client 中新建同步任务](../images/rsync/rsync-client-create-task.webp)

| 字段 | 填写内容 | 说明 |
|------|----------|------|
| 任务名称 | `jimmyzhang-old-photos` | 便于识别 |
| 同步模式 | `Rsync Daemon (rsync://)` | 通过 daemon 协议连接 |
| 定时计划 (Cron) | `0 2 * * *` | 每天凌晨 02:00 自动同步 |
| 远程主机 | `192.168.3.2` | 主 NAS 的 IP |
| 端口 (Daemon) | `873` | rsync daemon 端口 |
| 模块名 (Daemon) | `jimmyzhang` | 主 NAS 上对应相册的模块名 |
| 用户名 | `rsyncuser` | 第四步设置的用户名 |
| 密码 (Daemon) | 留空则不修改 | 按需填写 |
| 远程路径 | `/maybe-dup` | 模块下的子目录 |
| 本地保存目录 | `/photos/jimmyzhang/` | 容器内路径，对应 900G 数据盘 |
| 额外 rsync 参数 | `--exclude=*.tmp --bwlimit=1000` | 排除临时文件，限制带宽 1000 KB/s，避免占满网络 |

!!! note "SSH 密钥认证方式"
    如果第四步生成了 SSH 证书，也可以把同步模式切换为 SSH 方式，并在页面的 **SSH 密钥**菜单中导入私钥，实现免密且更安全的同步。

!!! tip "带宽限制很实用"
    照片视频体积大，建议用 `--bwlimit` 限制同步带宽（单位 KB/s），避免白天同步把家里网络占满。夜间定时同步时也可以适当放宽。

保存任务后，可在列表中点击**立即同步**做一次验证，状态显示“成功”即表示配置正确。之后任务会按 Cron 计划每天自动执行，状态与日志都可以在任务列表中查看。

## 第七步：验证同步结果

- 在客户端任务列表中确认任务状态为**成功**，下次运行时间按 Cron 计划更新
- 到旧笔记本的 OneNAS 数据盘中查看 `/photos/jimmyzhang/`，确认相册视频已写入
- 查看任务**日志**，了解每次同步传输的文件数量与字节数
- 隔天再查看，确认定时任务按计划自动执行，新增照片会被增量同步过来


## 常见问题

### Q: 客户端任务显示连接失败？

A: 依次检查：两台 OneNAS 是否在同一局域网；主 NAS 的 IP 和 873 端口是否正确；rsync-server 容器的环境变量 `RSYNC_MODULES` 是否配置正确；防火墙是否放行 873 端口。

### Q: 密码认证和 SSH 证书该用哪个？

A: 密码认证配置简单；SSH 证书（ed25519 密钥对）更安全，适合长期无人值守运行。

## 相关文档

- [5分钟快速安装 OneNAS](../quick-start/index.md)
- [如何创建硬盘镜像(RAID 1)管理你的相册](../raid1/index.md)
- [如何导入 TrueNAS ZFS 数据集](../truenas-import/index.md)
- [从安卓导入照片视频到 ZFS 数据集](../android-ftp-to-zfs-samba/index.md)
