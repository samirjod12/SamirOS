#!/usr/bin/env bash
set -euo pipefail

ROOTFS="build/rootfs"
INITRAMFS_DIR="build/initramfs-root"
KREL="$(cat build/boot/kernel.release)"

sudo rm -rf "$INITRAMFS_DIR"
mkdir -p "$INITRAMFS_DIR"/{bin,sbin,usr/bin,usr/sbin,lib,usr/lib,etc,proc,sys,dev,run,mnt,newroot,lib/modules/"$KREL"}

# Helper to copy binary and all ldd shared library dependencies cleanly
copy_with_deps() {
  local bin_path="$1"
  if [[ ! -x "$ROOTFS$bin_path" ]]; then
    return 1
  fi
  sudo mkdir -p "$INITRAMFS_DIR$(dirname "$bin_path")"
  sudo cp -a "$ROOTFS$bin_path" "$INITRAMFS_DIR$bin_path"
  for lib in $(sudo chroot "$ROOTFS" ldd "$bin_path" 2>/dev/null | awk '/=> \//{print $3}' | sort -u); do
    if [[ -f "$ROOTFS$lib" ]]; then
      sudo mkdir -p "$INITRAMFS_DIR$(dirname "$lib")"
      sudo cp -aL "$ROOTFS$lib" "$INITRAMFS_DIR$lib"
    fi
  done
  return 0
}

# Copy BusyBox & musl dynamic linker
sudo cp -a "$ROOTFS/bin/busybox" "$INITRAMFS_DIR/bin/busybox"
sudo cp -a "$ROOTFS/lib/"*musl* "$INITRAMFS_DIR/lib/"

# Install BusyBox applets first so real blkid/findfs override them below
sudo chroot "$INITRAMFS_DIR" /bin/busybox --install -s /bin || true
for cmd in sh mount umount switch_root mdev modprobe insmod sleep cat grep awk mkdir tr; do
  sudo ln -sf /bin/busybox "$INITRAMFS_DIR/bin/$cmd"
done
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/mdev"
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/modprobe"
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/switch_root"

# Copy real util-linux blkid & findfs (required for UUID/LABEL root resolution)
BLKID_COPIED=0
for p in /sbin/blkid /usr/sbin/blkid; do
  if copy_with_deps "$p"; then
    sudo ln -sf "$p" "$INITRAMFS_DIR/sbin/blkid" 2>/dev/null || true
    BLKID_COPIED=1
    break
  fi
done
if [[ "$BLKID_COPIED" -eq 0 ]]; then
  echo "ERROR: real blkid binary not found in $ROOTFS"
  exit 1
fi

for p in /sbin/findfs /usr/sbin/findfs; do
  if copy_with_deps "$p"; then
    sudo ln -sf "$p" "$INITRAMFS_DIR/sbin/findfs" 2>/dev/null || true
    break
  fi
done

# Copy essential storage/FS modules if modularized
if [[ -d "$ROOTFS/lib/modules/$KREL" ]]; then
  sudo cp -a "$ROOTFS/lib/modules/$KREL/modules."* "$INITRAMFS_DIR/lib/modules/$KREL/" 2>/dev/null || true
  for sub in kernel/fs kernel/drivers/block kernel/drivers/scsi kernel/drivers/usb/storage kernel/drivers/ata kernel/drivers/nvme kernel/drivers/virtio kernel/drivers/gpu/drm/i915; do
    if [[ -d "$ROOTFS/lib/modules/$KREL/$sub" ]]; then
      sudo mkdir -p "$INITRAMFS_DIR/lib/modules/$KREL/$sub"
      sudo cp -a "$ROOTFS/lib/modules/$KREL/$sub/." "$INITRAMFS_DIR/lib/modules/$KREL/$sub/"
    fi
  done
fi

sudo install -m 0755 boot/initramfs/init "$INITRAMFS_DIR/init"

mkdir -p build/iso-root/boot
sudo cp build/boot/vmlinuz-samiros build/iso-root/boot/vmlinuz-samiros

(
  cd "$INITRAMFS_DIR"
  sudo find . -print0 | sudo cpio --null -ov --format=newc 2>/dev/null | gzip -9
) > build/iso-root/boot/initramfs-samiros.img

echo "Initramfs built: $(du -h build/iso-root/boot/initramfs-samiros.img | cut -f1)"
