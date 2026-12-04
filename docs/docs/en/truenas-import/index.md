# How to Import a TrueNAS ZFS Dataset!

When migrating from TrueNAS to OneNAS, the original datasets cannot have their permissions changed — why?

## Cause Analysis

OneNAS uses a simple permission management model with only two kinds of permission subjects: "Owner" and "Others". For this reason, OneNAS does not support ACLs (Access Control Lists). If ACLs are enabled on your ZFS datasets, you must disable them after importing into OneNAS before the datasets can be operated on normally!

## Steps for Connecting a ZFS Dataset

1. Connect the ZFS disks to the OneNAS system.

2. There are two ways to import:
   ![Import](../../images/storage/import-zfs.webp)

### Import (Standard Import)

- Form fields:
  - **Pool name**: select from the drop-down list of offline pools;
  - **Mount directory** (`mount_point`): optional, for example `/mnt/pool1`, to specify the mount path after import;
  - **Auto-mount at boot** (`boot_enabled`): when checked, the pool is mounted automatically at startup.
- Purpose: a "foolproof" import for routine scenarios — just select the pool, specify the mount point and whether to mount it at boot, and you are done.

### Advanced Import

- Form fields:
  - **Pool name**: the same drop-down selection;
  - **Read-only** (`readonly`): `false`/`true`, choose whether to import in read-only mode (protecting the data from being written to);
  - **Force import** (`force`): when checked, a warning is shown — "Please confirm that the disks are not in use by another system at the same time; forcing the import will discard incomplete logs!" This is equivalent to `zpool import -f` and is used in cases where the disks are occupied by another system, the logs are incomplete, or the pool otherwise cannot be imported normally.
- There are no mount directory or auto-mount-at-boot options; and this operation can be performed **by administrators only**.

!!! warning "Data Safety Warning"
    Unless it is necessary, do not use **Force Import**; you can start with a **read-only** import instead!

### Resetting and Disabling ACL

The Photos dataset had ACL enabled in TrueNAS, so during an rsync-server backup the following message appears:

```
rsync: [sender] opendir "Photos" (in jimmyzhang) failed: Permission denied (13)
```

Even as root, the permissions cannot be changed:

```
root@onenas:/nas/jimmyzhang# chmod 755 Photos
chmod: changing permissions of 'Photos': Operation not permitted
```

## Solution

In the web UI, follow the steps below:

![Advanced dataset settings](../../images/storage/dataset-adv.webp)
![Changing the dataset ACL mode](../../images/storage/dataset-acl.webp)

Alternatively, run the following commands in the terminal:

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
