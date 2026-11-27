#!/bin/sh
# SamirOS Real HDD/SSD Installer Backend
# Runs with elevated privileges after explicit destructive format warning confirmation.
set -eu

TARGET_DISK="${1:-}"
TARGET_USER="${2:-samir}"
TARGET_PASS="${3:-samiros}"
TARGET_HOST="${4:-samiros}"

if [ -z "$TARGET_DISK" ] || [ ! -b "$TARGET_DISK" ]; then
    echo "ERROR: Invalid target block device: '$TARGET_DISK'"
    exit 1
fi

if [ ! -f /mnt/live-media/live/rootfs.squashfs ]; then
    echo "ERROR: Live SquashFS image not found at /mnt/live-media/live/rootfs.squashfs"
    exit 1
fi

echo "[1/7] Unmounting any existing partitions on $TARGET_DISK..."
for p in "${TARGET_DISK}"*; do
    [ "$p" = "$TARGET_DISK" ] && continue
    umount -lf "$p" 2>/dev/null || true
done

echo "[2/7] Creating GPT partition table (BIOS Boot + EFI + Root EXT4)..."
parted -s "$TARGET_DISK" mklabel gpt
parted -s "$TARGET_DISK" mkpart biosboot 1MiB 3MiB
parted -s "$TARGET_DISK" set 1 bios_grub on
parted -s "$TARGET_DISK" mkpart ESP fat32 3MiB 259MiB
parted -s "$TARGET_DISK" set 2 esp on
parted -s "$TARGET_DISK" mkpart primary ext4 259MiB 100%

sleep 1
if echo "$TARGET_DISK" | grep -qE "nvme|mmcblk|loop"; then
    PART_EFI="${TARGET_DISK}p2"
    PART_ROOT="${TARGET_DISK}p3"
else
    PART_EFI="${TARGET_DISK}2"
    PART_ROOT="${TARGET_DISK}3"
fi

echo "[3/7] Formatting EFI ($PART_EFI) and Root ($PART_ROOT)..."
mkfs.fat -F32 -n SAMIROS_EFI "$PART_EFI"
mkfs.ext4 -F -L SAMIROS_ROOT "$PART_ROOT"

MNT="/mnt/install_target"
mkdir -p "$MNT"
mount "$PART_ROOT" "$MNT"
mkdir -p "$MNT/boot/efi"
mount "$PART_EFI" "$MNT/boot/efi"

echo "[4/7] Extracting SamirOS root filesystem to $TARGET_DISK..."
unsquashfs -f -d "$MNT" /mnt/live-media/live/rootfs.squashfs

echo "[5/7] Copying kernel and generating installed initramfs..."
cp -a /mnt/live-media/boot/vmlinuz-samiros "$MNT/boot/vmlinuz-samiros"
cp -a /mnt/live-media/boot/initramfs-samiros.img "$MNT/boot/initramfs-samiros.img"

ROOT_UUID="$(blkid -s UUID -o value "$PART_ROOT")"
EFI_UUID="$(blkid -s UUID -o value "$PART_EFI")"

cat > "$MNT/etc/fstab" <<EOF
UUID=${ROOT_UUID}  /          ext4  defaults,noatime  0 1
UUID=${EFI_UUID}   /boot/efi  vfat  umask=0077        0 2
tmpfs              /tmp       tmpfs defaults,nosuid,nodev 0 0
EOF

echo "$TARGET_HOST" > "$MNT/etc/hostname"

echo "[6/7] Configuring user account & bootloader..."
echo "${TARGET_USER}:${TARGET_PASS}" | chroot "$MNT" chpasswd || true
echo "root:${TARGET_PASS}" | chroot "$MNT" chpasswd || true

mount --bind /dev "$MNT/dev"
mount --bind /proc "$MNT/proc"
mount --bind /sys "$MNT/sys"

# Install GRUB for BIOS and/or UEFI
chroot "$MNT" grub-install --target=i386-pc "$TARGET_DISK" 2>/dev/null || true
if [ -d /sys/firmware/efi ]; then
    chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=SamirOS --removable || true
fi

cat > "$MNT/boot/grub/grub.cfg" <<EOF
set timeout=3
set default=0
menuentry "SamirOS" {
    linux /boot/vmlinuz-samiros root=UUID=${ROOT_UUID} rw quiet splash i915.enable_fbc=1 i915.enable_psr=0 zswap.enabled=1
    initrd /boot/initramfs-samiros.img
}
menuentry "SamirOS Recovery" {
    linux /boot/vmlinuz-samiros root=UUID=${ROOT_UUID} rw single
    initrd /boot/initramfs-samiros.img
}
EOF

echo "[7/7] Cleaning up mounts..."
umount -lf "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/boot/efi" "$MNT"

echo "SAMIROS_INSTALL_COMPLETE"
