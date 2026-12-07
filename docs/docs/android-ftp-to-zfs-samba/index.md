# 如何将安卓系统里的相片视频存入到OneNAS的ZFS数据集中

手机里的照片和视频越来越多，很容易就把内部存储塞满。本文介绍一种**不需要数据线、不经过第三方云盘**的方法：在局域网内用安卓文件管理器开启 FTP 服务，通过 PC 上的 FileZilla 把照片视频直接搬运到 OneNAS 的 ZFS 数据集中，让数据落在具备校验、快照等保护能力的 ZFS 文件系统上。

整个流程如下：

```
安卓手机（XFolder 的 FTP 服务）
        │  局域网 Wi-Fi，FTP
        ▼
PC 上的 FileZilla
        │  SMB / Samba
        ▼
OneNAS 的 ZFS 数据集
```

## 方案特点

- ✅ **无需数据线**：手机和电脑连同一个 Wi-Fi 即可传输
- ✅ **不经过公网**：数据只在局域网内流动，不上传第三方服务
- ✅ **批量传输**：FileZilla 支持队列，可一次拖入成百上千个文件
- ✅ **落在 ZFS 上**：数据存入 ZFS 数据集，享受校验、配额、快照等能力
- ⚠️ **FTP 是明文协议**：仅建议在可信的家用局域网内临时开启，传输完成后立即关闭

    
!!! note "什么是OpenZFS 数据集"    
    可以简单理解为一个文件目录, 它有更多的功能:像一个独立的小文件系统/独立房间。它有自己的设置，比如压缩、配额、快照、加密。可以单独备份、单独限制空间等。

## 准备工作

在开始之前，请确认：

- [ * ] OneNAS 已正常开机，并已创建可用的 ZFS 存储池
- [ * ] 手机、PC、OneNAS 处于**同一个局域网**（同一 Wi-Fi 或有线网络）
- [ * ] 手机上安装文件管理器（本文以 **XFolder** 为例）
- [ * ] PC 上安装 **FileZilla**（或其他同时支持 FTP 与 SMB 的文件传输工具）

## 第一步：在 OneNAS 上准备 ZFS 数据集

进入 OneNAS 的 Web 管理界面，打开 **存储器 → 数据集**，可以看到已有的数据集列表。

![ZFS 数据集列表](../images/android-ftp-to-zfs-samba/dataset-for-zfs.jpg)

图中 `nas/vincent` 就是用于存放照片视频的数据集（红圈标注）。如果您的存储池中还没有专用数据集，请先创建一个，例如 `one-pool/Photos2026` 或 `nas/<用户名>/Photos`。

> **建议**：为照片视频单独建一个数据集，方便后续单独设置配额、快照和权限。详细的数据集与存储池创建方法可参考[如何创建硬盘镜像(RAID 1)管理你的相册](../raid1/index.md)。

## 第二步：创建 Samba 用户

要让 PC 能写入这个数据集，需要一个 Samba 类型的用户。

进入 **用户 → 新增用户**：

![新增 Samba 用户](../images/android-ftp-to-zfs-samba/onenas-samba-user.jpg)

按下表填写：

| 字段 | 填写内容 |
|------|----------|
| **用户类型** | 选择 `samba` |
| **用户名** | 例如 `vincent`，建议使用英文或数字 |
| **密码** | 设置一个强密码 |
| **确认密码** | 再次输入同样的密码 |

点击 **确认** 后，在用户列表中可以看到该用户及其 `samba` 类型标记。

![用户列表中的 Samba 用户](../images/android-ftp-to-zfs-samba/zfs-samba-share-user.jpg)

## 第三步：把数据集创建为 ZFS 共享（Samba 共享）

数据集本身还不能通过网络访问，需要把它共享出来。

进入 **Samba → ZFS 共享**，点击 **创建**：

![创建 ZFS 共享](../images/android-ftp-to-zfs-samba/zfs-samba-share-dataset.webp)

各字段填写如下：

| 字段 | 填写内容 |
|------|----------|
| **选择数据集** | 选择第一步准备好的数据集，例如 `nas/vincent` |
| **所有者** | 选择第二步创建的 Samba 用户，例如 `vincent` |
| **配额** | 可按需限制最大容量，`none` 表示不限制 |

创建完成后，PC 就可以通过 `\\OneNAS_IP` 浏览与访问该数据集了。


## 第四步：在 PC 上让 FileZilla 能访问 OneNAS

FileZilla 的左侧“本地站点”需要指向 OneNAS 的 Samba 共享:
    
!!! note "FileZilla里打开Samba共享文件夹"    
    在Windows 文件资源管理器的地址栏输入 `\\OneNAS_IP\共享名`，用第二步的 Samba 用户名和密码登录后，再在 FileZilla 中切换

!!! warning "先确认能写入"
    正式传输前，建议先在 Windows 文件管理器中打开该共享，尝试新建一个文本文件，确认 Samba 用户具备写入权限，避免批量传输到一半才失败。

## 第五步：在手机上开启 FTP 服务

打开 XFolder，可以看到内部存储中被分类的**视频**和**图片**目录，这些就是要搬运的目标。

![XFolder 文件分类](../images/android-ftp-to-zfs-samba/file-explorer.jpg)

点击左上角菜单按钮，在侧边栏中选择 **在 PC 端管理**：

![XFolder 侧边栏的“在 PC 端管理”](../images/android-ftp-to-zfs-samba/access-android-file-from-pc.jpg)

手机会启动一个临时 FTP 服务，并显示连接信息：

![手机上的 FTP 服务地址](../images/android-ftp-to-zfs-samba/ftp-server-on-android.jpg)

请记下：

- **FTP 地址**：图中为 `ftp://192.168.3.139:5568`（IP 和端口以您的手机实际显示为准）
- **当前路径**：图中为 `/storage/emulated/0`，即手机内部存储根目录

!!! warning "保持窗口开启"
    该 FTP 服务是临时的，**“在 PC 端管理”窗口关闭后服务即停止**。传输期间请保持该窗口开启，并防止手机休眠或 XFolder 被系统清理后台。

## 第六步：用 FileZilla 把文件搬到 OneNAS

在 PC 上打开 FileZilla，按以下步骤操作：

1. 在**主机**栏填写手机的 IP（如 `192.168.3.139`），**端口**填写 `5568`，用户名和密码留空，点击 **快速连接**
2. 连接成功后，右侧“远程站点”会列出手机内部存储，进入照片/视频所在目录（如 `DCIM/Camera`、`Download` 等）
3. 左侧“本地站点”切换到第四步准备好的 OneNAS Samba 共享（如 `\\192.168.3.2\nas_ixviwy2026`）
4. 在右侧选中要转移的照片、视频文件，拖拽到下方的传输队列（方向为 `<<`，即从远程手机传到本地 OneNAS）

![FileZilla 传输队列](../images/android-ftp-to-zfs-samba/filezilla-copy-file-from-android.webp)

图中可见 `IMG_5510.MOV` 等视频正在以约 30–42 MiB/s 的速度从手机传入 OneNAS 共享，队列支持一次加入大量文件。

!!! tip "传输小技巧"
    - 文件较多时，先用手机端按日期整理到同一目录，再整目录拖拽，效率更高
    - 尽量使用 5 GHz Wi-Fi，且让手机靠近路由器，可获得更稳定、更快的速度
    - 传输过程中保持屏幕点亮、XFolder 在前台运行
    - 传输完成后，**在手机上点击“关闭”结束 FTP 服务**

## 第七步：在 OneNAS 上验证结果

传输结束后：

- 在 Windows 文件管理器中打开 Samba 共享，确认照片视频已存在
- 回到 OneNAS Web 界面的 **存储器 → 数据集**，可以看到对应数据集的已用容量明显增长
- 之后即可按需为数据集配置快照、配额或异地备份，进一步保护这些照片视频

## 常见问题

### Q: FileZilla 连不上手机上的 FTP 地址？

A: 请依次检查：手机和电脑是否在同一 Wi-Fi；“在 PC 端管理”窗口是否仍然打开；IP 和端口是否按手机当前显示的填写（每次开启可能变化）；PC 防火墙是否允许 FileZilla 访问网络。

### Q: 传输到一半中断了怎么办？

A: FileZilla 队列支持重启传输队列。确认手机 FTP 服务仍在运行后，右键队列中的失败项选择重新传输, 再覆盖原来未完整传输完成的文件即可!

### Q: 为什么不直接在 OneNAS 上挂 FTP，而要经 PC 中转？

A: 本文演示的是最通用、图形化操作最完整的方案：PC 同时充当 FTP 客户端和 SMB 客户端。您也可以根据实际情况改用其他同时支持 FTP 与 SMB 的工具，但核心思路一致——先把手机文件取出，再写入 ZFS 数据集。

### Q: 这样传输安全吗？

A: FTP 协议本身是明文传输，不建议在公共网络使用。请仅在可信的局域网内临时开启，传完立即在手机上关闭；同时为 Samba 用户设置强密码，并定期为数据集创建快照或做异地备份。

## 相关文档

- [如何创建硬盘镜像(RAID 1)管理你的相册](../raid1/index.md)
- [如何导入 TrueNAS ZFS 数据集](../truenas-import/index.md)
