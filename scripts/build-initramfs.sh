#!/usr/bin/env bash
set -euo pipefail

ROOTFS="build/rootfs"
INITRAMFS_DIR="build/initramfs-root"
KREL="$(cat build/boot/kernel.release)"

sudo rm -rf "$INITRAMFS_DIR"
mkdir -p "$INITRAMFS_DIR"/{bin,sbin,etc,proc,sys,dev,run,mnt,newroot,lib/modules/"$KREL"}

# Copy BusyBox & blkid from Alpine rootfs
sudo cp -a "$ROOTFS/bin/busybox" "$INITRAMFS_DIR/bin/busybox"
sudo cp -a "$ROOTFS/lib/"*musl* "$INITRAMFS_DIR/lib/"
sudo cp -a "$ROOTFS/sbin/blkid" "$INITRAMFS_DIR/sbin/blkid" 2>/dev/null || true
sudo cp -a "$ROOTFS/lib/libblkid.so"* "$ROOTFS/lib/libuuid.so"* "$ROOTFS/lib/libeconf.so"* "$INITRAMFS_DIR/lib/" 2>/dev/null || true
sudo cp -a "$ROOTFS/usr/lib/libblkid.so"* "$ROOTFS/usr/lib/libuuid.so"* "$ROOTFS/usr/lib/libeconf.so"* "$INITRAMFS_DIR/lib/" 2>/dev/null || true

# Create BusyBox applets
sudo chroot "$INITRAMFS_DIR" /bin/busybox --install -s /bin || true
for cmd in sh mount umount switch_root mdev modprobe insmod sleep cat grep awk mkdir; do
  sudo ln -sf /bin/busybox "$INITRAMFS_DIR/bin/$cmd"
done
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/mdev"
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/modprobe"
sudo ln -sf /bin/busybox "$INITRAMFS_DIR/sbin/switch_root"

# Copy Plymouth binary & OLED theme into initramfs when available in rootfs
if [[ -x "$ROOTFS/sbin/plymouthd" ]]; then
  sudo mkdir -p "$INITRAMFS_DIR/usr/sbin" "$INITRAMFS_DIR/usr/lib/plymouth/renderers" \
    "$INITRAMFS_DIR/usr/share/plymouth/themes/samiros" "$INITRAMFS_DIR/etc/plymouth"
  sudo cp -a "$ROOTFS/sbin/plymouthd" "$INITRAMFS_DIR/sbin/"
  sudo cp -a "$ROOTFS/bin/plymouth" "$INITRAMFS_DIR/bin/"
  sudo cp -a "$ROOTFS/usr/lib/libply"* "$INITRAMFS_DIR/lib/" 2>/dev/null || true
  sudo cp -a "$ROOTFS/usr/lib/plymouth/"* "$INITRAMFS_DIR/usr/lib/plymouth/" 2>/dev/null || true
  sudo cp -a "$ROOTFS/usr/share/plymouth/themes/samiros/"* "$INITRAMFS_DIR/usr/share/plymouth/themes/samiros/"
  sudo cp -a "$ROOTFS/etc/plymouth/plymouthd.conf" "$INITRAMFS_DIR/etc/plymouth/"
fi

# Copy essential storage/FS modules if modularized
if [[ -d "$ROOTFS/lib/modules/$KREL" ]]; then
  sudo cp -a "$ROOTFS/lib/modules/$KREL/modules."* "$INITRAMFS_DIR/lib/modules/$KREL/" 2>/dev/null || true
  for sub in kernel/fs kernel/drivers/block kernel/drivers/usb/storage kernel/drivers/ata kernel/drivers/nvme kernel/drivers/virtio kernel/drivers/gpu/drm/i915; do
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
