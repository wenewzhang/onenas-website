# Give a Ten-Year-Old Dormant Laptop a New Life: Sync Your Main NAS Photos & Videos with OneNAS + Rsync

Got an old laptop gathering dust at home? It is still capable, has a network port, and has been idle since a newer machine replaced it. This article documents how to turn such a **ten-year-old dormant laptop** into a **data backup machine**: use a 1TB drive split into a **60G system disk + 900G data disk**, install OneNAS, and periodically sync photos and videos from the main NAS via Rsync.

```
Main NAS (rsync-server, module photos)
        │  LAN rsync or SSH, daily at 02:00
        ▼
Old laptop OneNAS (rsync-client, scheduled task)
        │  60G system disk + 900G data disk
        ▼
/photos/jimmyzhang/  ←  off-site copy of photos & videos
```

## Why Do This

- ♻️ **Reuse old hardware**: a decade-old laptop is plenty for light workloads — too good to throw away
- 💾 **One drive, two roles**: 60G for the system, the remaining ~900G entirely as the data disk
- 🔁 **Automatic sync**: built-in Rsync apps do incremental sync on a schedule, no manual work
- 🔒 **Data safety**: a second copy outside the main NAS, protecting against accidental deletion and disk failure
- 🖥️ **All graphical**: installation, container creation and task setup are all done in the Web UI — no command line needed

!!! note "Why Rsync"
    Rsync is a classic incremental sync tool: it transfers only changed files, supports resumable transfers, and works with cron for scheduled automation. Photos and videos are mostly append-only, which makes them a perfect fit for one-way Rsync backup.

## Solution Overview

The solution has four stages:

1. Install OneNAS on the old laptop, allocate the system partition by percentage (60G system / ~900G data)
2. Install the `rsync-server` and `rsync-client` containers from the OneNAS app center
3. Configure `rsync-server` on the **main NAS**: set up the photos module and an access account or SSH certificate
4. Configure `rsync-client` on the **old laptop**: create a scheduled task that pulls photos from the main NAS into the 900G data disk


## Step 1: Find Your Dormant Old Laptop

This ThinkPad is the star of the project — a laptop that has been sitting idle for ten years. The keyboard and palm rest are dusty, but it boots fine and has an RJ45 port, fully meeting OneNAS installation requirements.

![The ten-year-old dormant laptop](../images/rsync/old-notebook.webp)

!!! note "Pre-installation Check"
    OneNAS needs a **PC or laptop with a network port** and at least one hard drive (5G minimum for the system disk, 60G recommended). See [5-Minute Quick Install OneNAS](../quick-start/index.md) for details.

## Step 2: Install OneNAS and Split the System/Data Disks

Use Rufus to create a bootable USB, boot from it, and enter the installer. Follow [5-Minute Quick Install OneNAS](../quick-start/index.md) for language selection, disk erase confirmation, Swap and root password setup.

At the **partition settings** step, the key is to choose **percentage** instead of full (use the entire disk as the system disk):

![Select percentage-based system partition during installation](../images/rsync/onenas-system-boot-partition.webp)

- **full**: use the entire disk as the system disk — a 1TB drive would be fully consumed by the system, which is not what we want
- **percentage**: allocate the system partition by a percentage of disk capacity; the remaining space is automatically reserved as the data disk

For a 1TB drive, allocating about **6%** yields a ~60G system disk, leaving ~900G as the data disk.

## Step 3: Install the Rsync Apps from the App Center

In the OneNAS Web UI, open the **Docker Apps** page. The recommended apps include `rsync-server` and `rsync-client` — click to install them:

![Recommended rsync-server and rsync-client in the OneNAS app center](../images/rsync/recommend-onenas-apps.webp)

- **rsync-server**: runs on the main NAS, exposing the photos directory as an rsync module
- **rsync-client**: runs on the old laptop, pulling data from the main NAS on a schedule

## Step 4: Create the rsync-server Container on the Main NAS

On the main NAS, create the `rsync-server` container from the app center with these key settings:

![Creating the rsync-server container on OneNAS](../images/rsync/create-rsync-server-on-onenas.webp)

| Setting | Value | Notes |
|---------|-------|-------|
| Image | `docker.io/wenewboy/rsync-server:latest` | filled in by the recommended app |
| Name | `rsynces` | customizable |
| Env variable | `RSYNC_MODULES = photos:/photos` | defines module `photos` mapped to `/photos` in the container |
| Port mapping | `873→873`, `2222→2222`, `8888→8888` | 873 rsync daemon, 2222 SSH, 8888 Web admin |
| Volume mapping | `/Photos : /photos` (**read-only**) | mounts the main NAS photos directory; read-only is safer |
| Restart policy | `always` + auto-start | boots with the system for long-term stable operation |

!!! note "Map to the Real Storage Location"
    The left side `/Photos` is the actual dataset path holding your photos on the main NAS — choose according to your setup. The right side `/photos` matches the module path in the environment variable; keep it as `/photos`.

### Configure the Access Account and SSH Certificate

After the container is created and running, open port `8888` of the main NAS in a browser to reach the **rsync-server management** page:

![rsync-server access account and certificate management page](../images/rsync/rsync-server-access-account.webp)

Do two things as prompted:

1. **rsync access credentials**: change the default username `rsyncuser` to one of your choosing and click **Save & Apply**. The change takes effect immediately for both the rsync daemon and SSH.
2. **Generate client certificate (SSH key pair)**: enter a certificate name (e.g. `rsync-client`) and a note, then click **Generate Certificate**. An ed25519 key pair is created, the public key is automatically added to the user's `authorized_keys`, and the client can access via rsync over SSH using the private key.

!!! warning "Download the Private Key"
    Download and store the private key safely — you will need it when creating the task on the client in Step 5. The private key is an access credential; do not disclose it.

## Step 5: Create the rsync-client Container on the Old Laptop

Back on the old laptop's OneNAS, create the `rsync-client` container:

![Creating the rsync-client container on OneNAS](../images/rsync/create-rsync-client-on-onenas.webp)

| Setting | Value | Notes |
|---------|-------|-------|
| Image | `docker.io/wenewboy/rsync-client:latest` | filled in by the recommended app |
| Name | `rc` | customizable |
| Port mapping | `5000→5000` | client management UI |
| Volume mapping | `/Photos : /photos` (**not read-only**) | directory on the old laptop's 900G data disk for sync copies — must be writable |
| Restart policy | `always` + auto-start | keeps scheduled tasks running after reboot |

!!! note "Map the Volume to the 900G Data Disk"
    Choose a directory on the old laptop's data disk (the space left over in Step 2) for `/Photos`; the copies will be written there continuously. 900G is plenty for a large photo and video library.

## Step 6: Create the Sync Task on the Client

Once the container is running, open port `5000` of the old laptop in a browser to reach the **Rsync Sync Management** page. First take a look at the task list:

![rsync-client task list](../images/rsync/rsync-client-task-list.webp)

The list shows each task's source → target, schedule, status, next run time, plus **Sync Now, Logs, Edit** actions. Cron examples are shown at the top:

- `*/5 * * * *`: every 5 minutes
- `0 2 * * *`: daily at 02:00
- `0 */6 * * *`: every 6 hours
- `0 3 * * 1`: every Monday at 03:00
- empty: manual execution only

Click **New Task** and fill in the following:

![Creating a sync task in rsync-client](../images/rsync/rsync-client-create-task.webp)

| Field | Value | Notes |
|-------|-------|-------|
| Task name | `jimmyzhang-old-photos` | easy to recognize |
| Sync mode | `Rsync Daemon (rsync://)` | connect via the daemon protocol |
| Cron schedule | `0 2 * * *` | auto-sync daily at 02:00 |
| Remote host | `192.168.3.2` | main NAS IP |
| Port (Daemon) | `873` | rsync daemon port |
| Module name (Daemon) | `jimmyzhang` | photos module on the main NAS |
| Username | `rsyncuser` | username set in Step 4 |
| Password (Daemon) | leave blank to keep unchanged | fill in as needed |
| Remote path | `/maybe-dup` | subdirectory under the module |
| Local save directory | `/photos/jimmyzhang/` | path inside the container, mapped to the 900G data disk |
| Extra rsync options | `--exclude=*.tmp --bwlimit=1000` | exclude temp files; cap bandwidth at 1000 KB/s to avoid saturating the network |

!!! note "SSH Key Authentication"
    If you generated an SSH certificate in Step 4, you can switch the sync mode to SSH and import the private key via the **SSH Keys** menu for passwordless, more secure syncing.

!!! tip "Bandwidth Limiting Is Handy"
    Photos and videos are large — use `--bwlimit` (in KB/s) to avoid saturating your home network during the day. You can relax the limit for nighttime scheduled syncs.

After saving, click **Sync Now** in the list to verify; a "Success" status means the configuration is correct. The task will then run automatically per the Cron schedule, with status and logs available in the task list.

## Step 7: Verify the Sync Results

- Confirm the task status shows **Success** in the client task list and the next run time follows the Cron schedule
- Check `/photos/jimmyzhang/` on the old laptop's data disk to confirm photos and videos were written
- Open the task **Logs** to see the number of files and bytes transferred each run
- Check again the next day to confirm the scheduled task ran automatically and new photos were synced incrementally


## FAQ

### Q: The client task shows a connection failure?

A: Check in order: both OneNAS devices are on the same LAN; the main NAS IP and port 873 are correct; the `RSYNC_MODULES` env variable of the rsync-server container is set correctly; the firewall allows port 873.

### Q: Should I use password auth or an SSH certificate?

A: Password auth is simple to configure; an SSH certificate (ed25519 key pair) is more secure and suited for long-term unattended operation.

## Related Documentation

- [5-Minute Quick Install OneNAS](../quick-start/index.md)
- [How to Create a RAID1 Mirror for Your Photos](../raid1/index.md)
- [How to Import a TrueNAS ZFS Dataset](../truenas-import/index.md)
- [Import Android Photos & Videos into a ZFS Dataset](../android-ftp-to-zfs-samba/index.md)
