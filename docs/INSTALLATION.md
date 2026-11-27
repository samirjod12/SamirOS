# SamirOS Installation Guide

## 1. Create a Bootable USB Drive (Windows / Linux / macOS)

1. Download `SamirOS.iso` and `SamirOS-checksums.txt` from GitHub Actions artifacts or Releases.
2. Verify SHA256 checksum before flashing.
3. Flash `SamirOS.iso` to a USB drive (4 GB or larger):
   - **Windows**: Rufus (DD Image mode recommended) or balenaEtcher.
   - **Linux**: `sudo dd if=SamirOS.iso of=/dev/sdX bs=4M status=progress conv=fsync`

## 2. Booting Live or Persistent Mode

- Boot from USB via **Legacy BIOS** or **UEFI** (disable Secure Boot if unsigned kernel boot is blocked by OEM firmware).
- Select **SamirOS Live (Standard)** for a clean volatile session.
- Select **SamirOS Live (Persistent Storage)** if you have created an ext4 partition labeled `SAMIROS_PERSIST` on the USB drive or another disk.
- Default live credentials: user `samir`, password `samiros` (with `doas` privilege escalation).

## 3. Installing to Internal HDD or SSD

1. Open the bottom-left **SamirOS** Start Menu -> **Samir Installer**.
2. Select your target internal drive (`/dev/sda`, `/dev/nvme0n1`, etc.).
3. Enter username, password, and hostname.
4. Read and confirm the **destructive format warning**.
5. The installer creates a GPT layout (`bios_grub` 2 MiB + `ESP` FAT32 256 MiB + `Root` EXT4), extracts the root filesystem, installs GRUB for BIOS/UEFI, and configures `/etc/fstab`.

## 4. Testing in Virtual Machines

- **QEMU**: `bash scripts/run-qemu.sh bios` or `bash scripts/run-qemu.sh uefi`
- **VirtualBox**: Type `Linux`, Version `Other Linux (64-bit)`, 1024–2048 MB RAM, attach `SamirOS.iso`, enable PAE/NX and optionally EFI.
- **VMware**: Guest OS `Other Linux 6.x kernel 64-bit`, 1024–2048 MB RAM, attach `SamirOS.iso`.
