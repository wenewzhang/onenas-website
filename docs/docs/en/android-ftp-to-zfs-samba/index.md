# How to Import Photos and Videos from Android into a OneNAS ZFS Dataset

Photos and videos on your phone keep piling up and can easily fill up its internal storage. This article describes a method that requires **no USB cable and no third-party cloud service**: enable an FTP service from a file manager on your Android phone over the LAN, then use FileZilla on a PC to transfer the photos and videos directly into a OneNAS ZFS dataset — so your data lands on a ZFS file system with checksums, snapshots, and other protections.

The overall flow is as follows:

```
Android phone (XFolder FTP service)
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
- [ * ] A file manager is installed on the phone (this article uses **XFolder** as an example)
- [ * ] **FileZilla** (or another tool supporting both FTP and SMB) is installed on the PC

## Step 1: Prepare a ZFS Dataset on OneNAS

Log in to the OneNAS web management interface and open **Storage → Datasets** to see the list of existing datasets.

![ZFS dataset list](../../images/android-ftp-to-zfs-samba/dataset-for-zfs.jpg)

In the screenshot, `nas/vincent` is the dataset used to store the photos and videos (marked with a red circle). If your pool does not yet have a dedicated dataset, create one first, for example `one-pool/Photos2026` or `nas/<username>/Photos`.

> **Tip**: Create a separate dataset for your photos and videos so that you can later set quotas, snapshots, and permissions for them individually. For details on creating datasets and storage pools, see [How to Create a RAID1 Mirror to Manage Your Photo Album](../raid1/index.md).

## Step 2: Create a Samba User

To let the PC write to this dataset, you need a user of the Samba type.

Go to **Users → Add User**:

![Add a Samba user](../../images/android-ftp-to-zfs-samba/onenas-samba-user.jpg)

Fill in the fields as follows:

| Field | Value |
|------|-------|
| **User type** | Select `samba` |
| **Username** | For example `vincent`; letters or numbers are recommended |
| **Password** | Set a strong password |
| **Confirm password** | Enter the same password again |

After clicking **Confirm**, you will see the user in the user list with its `samba` type label.

![Samba user in the user list](../../images/android-ftp-to-zfs-samba/zfs-samba-share-user.jpg)

## Step 3: Create a ZFS Share (Samba Share) for the Dataset

The dataset itself is not accessible over the network yet; you need to share it.

Go to **Samba → ZFS Share** and click **Create**:

![Create a ZFS share](../../images/android-ftp-to-zfs-samba/zfs-samba-share-dataset.webp)

Fill in the fields as follows:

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

## Step 5: Enable the FTP Service on the Phone

Open XFolder. You will see the categorized **Videos** and **Pictures** folders in the internal storage — these are the files to transfer.

![XFolder file categories](../../images/android-ftp-to-zfs-samba/file-explorer.jpg)

Tap the menu button in the upper-left corner and select **Manage from PC** in the sidebar:

![XFolder's "Manage from PC" sidebar item](../../images/android-ftp-to-zfs-samba/access-android-file-from-pc.jpg)

The phone will start a temporary FTP service and display the connection details:

![The FTP service address on the phone](../../images/android-ftp-to-zfs-samba/ftp-server-on-android.jpg)

Take note of:

- **FTP address**: `ftp://192.168.3.139:5568` in the screenshot (use the IP and port actually shown on your phone)
- **Current path**: `/storage/emulated/0` in the screenshot, i.e. the root of the phone's internal storage

!!! warning "Keep the window open"
    This FTP service is temporary and **stops as soon as the "Manage from PC" window is closed**. Keep the window open during the transfer, and prevent the phone from going to sleep or XFolder from being killed in the background.

## Step 6: Move Files to OneNAS with FileZilla

Open FileZilla on the PC and follow these steps:

1. Enter the phone's IP (e.g. `192.168.3.139`) in the **Host** field and `5568` in the **Port** field, leave the username and password empty, then click **Quickconnect**
2. Once connected, the right pane ("Remote site") will list the phone's internal storage. Navigate into the folder containing the photos/videos (e.g. `DCIM/Camera`, `Download`, etc.)
3. Switch the left pane ("Local site") to the OneNAS Samba share prepared in Step 4 (e.g. `\\192.168.3.2\nas_ixviwy2026`)
4. Select the photos and videos to transfer on the right and drag them into the transfer queue below (direction `<<`, i.e. from the remote phone to the local OneNAS)

![FileZilla transfer queue](../../images/android-ftp-to-zfs-samba/filezilla-copy-file-from-android.webp)

As shown in the screenshot, videos such as `IMG_5510.MOV` are being transferred from the phone to the OneNAS share at about 30–42 MiB/s, and the queue can hold a large number of files at once.

!!! tip "Transfer tips"
    - With many files, first organize them by date into a single folder on the phone, then drag the whole folder for better efficiency
    - Use 5 GHz Wi-Fi and keep the phone close to the router for a more stable and faster connection
    - Keep the screen on and XFolder in the foreground during the transfer
    - After the transfer, **tap "Close" on the phone to stop the FTP service**

## Step 7: Verify the Result on OneNAS

After the transfer:

- Open the Samba share in Windows File Explorer and confirm that the photos and videos are there
- Return to the OneNAS web interface and go to **Storage → Datasets**; the used capacity of the corresponding dataset will have grown noticeably
- You can then configure snapshots, quotas, or off-site backups for the dataset as needed to further protect these photos and videos

## FAQ

### Q: FileZilla cannot connect to the FTP address on the phone?

A: Check the following in order: whether the phone and PC are on the same Wi-Fi; whether the "Manage from PC" window is still open; whether the IP and port match what the phone currently displays (they may change each time the service is started); and whether the PC firewall allows FileZilla to access the network.

### Q: What should I do if the transfer is interrupted halfway?

A: The FileZilla queue supports restarting. After confirming that the phone's FTP service is still running, right-click the failed items in the queue and select "Resume/Redownload" (or retransfer), then overwrite the incompletely transferred files.

### Q: Why route the transfer through a PC instead of mounting FTP directly on OneNAS?

A: This article demonstrates the most universal solution with the most complete graphical workflow: the PC acts as both an FTP client and an SMB client. You can use other tools that support both FTP and SMB according to your situation, but the core idea is the same — first get the files off the phone, then write them into the ZFS dataset.

### Q: Is this transfer secure?

A: FTP transmits data in plaintext, so it is not recommended on public networks. Only enable it temporarily on a trusted LAN and turn it off on the phone immediately after the transfer. Also set a strong password for the Samba user and regularly create snapshots or off-site backups of the dataset.

## Related Documentation

- [How to Create a RAID1 Mirror to Manage Your Photo Album](../raid1/index.md)
- [How to Import a TrueNAS ZFS Dataset](../truenas-import/index.md)
