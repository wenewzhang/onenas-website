# How to Import Photos and Videos from iOS into a OneNAS ZFS Dataset

Photos and videos on your iPhone keep piling up and can easily fill up its storage. This article describes a method that requires **no USB cable and no third-party cloud service**: first use Owfiles on the iPhone to copy photos and videos from the Photos app into a folder inside the app, then enable Owfiles' built-in FTP service, and use FileZilla on a PC to move the files directly into a OneNAS ZFS dataset — so your data lands on a ZFS file system with checksums, snapshots, and other protections.

The overall flow is as follows:

```
iPhone (Owfiles built-in FTP server)
        │  LAN Wi-Fi, FTP
        ▼
FileZilla on the PC
        │  SMB / Samba
        ▼
OneNAS ZFS dataset
```

## Advantages of This Approach

- ✅ **No USB cable needed**: the phone and PC only need to be on the same Wi-Fi network
- ✅ **No public network involved**: data only travels within the LAN and is never uploaded to a third-party service
- ✅ **Batch transfer**: FileZilla supports queues, so you can drag in hundreds or thousands of files at once
- ✅ **Stored on ZFS**: data goes into a ZFS dataset and benefits from checksums, quotas, snapshots, and more
- ⚠️ **FTP is a plaintext protocol**: only enable it temporarily on a trusted home LAN, and turn it off as soon as the transfer is complete

!!! note "What is an OpenZFS dataset?"
    You can think of it simply as a directory that acts like a small independent file system, or a separate room. It has its own settings, such as compression, quotas, snapshots, and encryption, and can be backed up or space-limited independently.

## Preparation

Before you begin, make sure that:

- [ * ] OneNAS is powered on and a usable ZFS storage pool has been created
- [ * ] The phone, PC, and OneNAS are on the **same LAN** (same Wi-Fi or wired network)
- [ * ] **Owfiles** is installed on the iPhone (this article uses Owfiles as an example)
- [ * ] **FileZilla** (or another tool supporting both FTP and SMB) is installed on the PC

## Step 1: Prepare a ZFS Dataset on OneNAS

Log in to the OneNAS web management interface and open **Storage → Datasets** to see the list of existing datasets.

The dataset used to store the photos and videos in the screenshot (for example `nas/vincent`) is the target dataset. If your pool does not yet have a dedicated dataset, create one first, for example `one-pool/Photos2026` or `nas/<username>/Photos`.

> **Tip**: Create a separate dataset for your photos and videos so that you can later set quotas, snapshots, and permissions for them individually. For details on creating datasets and storage pools, see [How to Create a RAID1 Mirror to Manage Your Photo Album](../raid1/index.md).

## Step 2: Create a Samba User

To let the PC write to this dataset, you need a user of the Samba type.

Go to **Users → Add User** and fill in the fields as follows:

| Field | Value |
|------|-------|
| **User type** | Select `samba` |
| **Username** | For example `vincent`; letters or numbers are recommended |
| **Password** | Set a strong password |
| **Confirm password** | Enter the same password again |

After clicking **Confirm**, you will see the user in the user list with its `samba` type label.

## Step 3: Create a ZFS Share (Samba Share) for the Dataset

The dataset itself is not accessible over the network yet; you need to share it.

Go to **Samba → ZFS Share**, click **Create**, and fill in the fields as follows:

| Field | Value |
|------|-------|
| **Select dataset** | Choose the dataset prepared in Step 1, for example `nas/vincent` |
| **Owner** | Choose the Samba user created in Step 2, for example `vincent` |
| **Quota** | Optionally limit the maximum capacity; `none` means no limit |

Once created, the PC can browse and access the dataset via `\\OneNAS_IP`.

## Step 4: Give FileZilla Access to OneNAS on the PC

FileZilla's left pane, "Local site", needs to point to the OneNAS Samba share:

!!! note "Opening a Samba shared folder in FileZilla"
    In Windows File Explorer, type `\\OneNAS_IP\share_name` in the address bar, log in with the Samba username and password from Step 2, and then switch to that folder in FileZilla.

!!! warning "Verify write access first"
    Before the actual transfer, open the share in Windows File Explorer and try creating a text file to confirm that the Samba user has write permission. This avoids a batch transfer failing halfway through.

## Step 5: Copy Photos and Videos into Owfiles on the iPhone

The iOS system photo library cannot be shared directly as an FTP directory. First use Owfiles' **Photo Library** entry to copy the photos and videos you want to transfer into a folder belonging to Owfiles.

Open **Owfiles** on the iPhone home screen:

![Owfiles app icon](../../images/ios-ftp-to-zfs-samba/ios-ftp-app.webp)

① Open Owfiles and tap **My Files** at the bottom; ② in "My Files", tap **Photo Library**:

![Open My Files and enter the Photo Library](../../images/ios-ftp-to-zfs-samba/copy-apple-ios-files-to-apps.webp)

③ After entering the Photo Library, ④ tap **Select** in the upper-left corner; ⑤ tap the small circle menu in the upper-left corner; ⑥ **select individual** photos and videos as needed, or tap **Select All**; ⑦ tap the **Copy** icon in the lower-left corner:

![Select photos and tap Copy](../../images/ios-ftp-to-zfs-samba/copy-apple-ios-files.webp)

⑧ On the "Copy to" page that appears, choose a folder inside Owfiles (such as `~Backup`, `Downloads`, or "My Files") and tap **Save** in the lower-right corner to copy the photos into it:

![Copy photos to an Owfiles folder](../../images/ios-ftp-to-zfs-samba/paste-files-to-owlfile.webp)

!!! note "Why copy them first?"
    This step only copies the photos and videos from the system album into Owfiles' file directory, because the built-in FTP service can only share directories inside the app. In fact, no second copy of the data is created — only a link is made — so the copy is very fast.

## Step 6: Enable the FTP Service in Owfiles

Tap **More** at the bottom of Owfiles and choose **Built-in Server** from the toolbox:

![Built-in Server under Owfiles' More menu](../../images/ios-ftp-to-zfs-samba/ios-as-ftp-server.webp)

On the "Built-in Server" page, you will see the FTP connection details. Tap **Start Server** at the bottom (and tap **Stop Server** once the transfer is finished):

![FTP address and start/stop buttons of the built-in server](../../images/ios-ftp-to-zfs-samba/start-or-stop-ftp.webp)

Take note of:

- **FTP server address**: `ftp://192.168.1.58:2121` in the screenshot (use the IP and port actually shown on your phone)
- **FTP server port**: `2121` in the screenshot
- **Path**: `/我的文件/Downloads` in the screenshot, i.e. the folder where the photos and videos were saved in Step 5

!!! warning "Keep the service running"
    This FTP service is temporary and **stops as soon as you tap "Stop Server" or quit Owfiles**. Keep this page open during the transfer, and prevent the phone from going to sleep or Owfiles from being killed in the background. If the phone's IP changes, re-enter the address currently shown on the page.

## Step 7: Move Files to OneNAS with FileZilla

Open FileZilla on the PC and follow these steps:

1. Enter the phone's IP (e.g. `192.168.1.58`) in the **Host** field and `2121` in the **Port** field, leave the username and password empty, then click **Quickconnect**
2. Once connected, the right pane ("Remote site") will list the directories shared by Owfiles. Navigate into the folder where the photos and videos were saved in Step 5 (e.g. `/我的文件/Downloads`)
3. Switch the left pane ("Local site") to the OneNAS Samba share prepared in Step 4 (e.g. `\\192.168.3.2\nas_ixviwy2026`)
4. Select the photos and videos to transfer on the right and drag them into the transfer queue below (direction `<<`, i.e. from the remote iPhone to the local OneNAS)

!!! tip "Transfer tips"
    - With many files, first organize them by date into a single folder in Owfiles, then drag the whole folder for better efficiency
    - Use 5 GHz Wi-Fi and keep the phone close to the router for a more stable and faster connection
    - Keep the screen on and Owfiles in the foreground during the transfer
    - After the transfer, **tap "Stop Server" on Owfiles' "Built-in Server" page to end the FTP service**

## Step 8: Verify the Result on OneNAS

After the transfer:

- Open the Samba share in Windows File Explorer and confirm that the photos and videos are there
- Return to the OneNAS web interface and go to **Storage → Datasets**; the used capacity of the corresponding dataset will have grown noticeably
- You can then configure snapshots, quotas, or off-site backups for the dataset as needed to further protect these photos and videos

!!! note "OneNAS new release"
    OneNAS **20270101** has been released!

## FAQ

### Q: Why can't I access the iPhone's system photo library directly via FTP?

A: iOS sandboxing prevents an app from exposing the system photo library directory directly as an FTP shared directory. Therefore, you first need to follow Step 5 to use Owfiles' "Photo Library" to copy the photos and videos into Owfiles' own file directory, and then share that directory via the built-in server.

### Q: FileZilla cannot connect to the FTP address on the phone?

A: Check the following in order: whether the phone and PC are on the same Wi-Fi; whether Owfiles' "Built-in Server" has been started and its page is still open; whether the IP and port match what the phone currently displays (they may change each time the service is started); and whether the PC firewall allows FileZilla to access the network.

### Q: What should I do if the transfer is interrupted halfway?

A: The FileZilla queue supports restarting. After confirming that the phone's FTP service is still running, right-click the failed items in the queue and select retransmit, then overwrite the incompletely transferred files.

### Q: Is this transfer secure?

A: FTP transmits data in plaintext, so it is not recommended on public networks. Only enable it temporarily on a trusted LAN and stop the server in Owfiles immediately after the transfer. Also set a strong password for the Samba user and regularly create snapshots or off-site backups of the dataset.

## Related Documentation

- [How to Import Photos and Videos from Android into a OneNAS ZFS Dataset](../android-ftp-to-zfs-samba/index.md)
- [How to Create a RAID1 Mirror to Manage Your Photo Album](../raid1/index.md)
- [How to Import a TrueNAS ZFS Dataset](../truenas-import/index.md)
