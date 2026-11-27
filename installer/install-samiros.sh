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

SQUASH_PATH="/mnt/live-media/live/rootfs.squashfs"
BOOT_DIR="/mnt/live-media/boot"
if [ ! -f "$SQUASH_PATH" ]; then
    for cand in /mnt/*/live/rootfs.squashfs /media/*/live/rootfs.squashfs; do
        if [ -f "$cand" ]; then
            SQUASH_PATH="$cand"
            BOOT_DIR="$(dirname "$(dirname "$cand")")/boot"
            break
        fi
    done
fi

if [ ! -f "$SQUASH_PATH" ]; then
    echo "ERROR: Live SquashFS image not found at /mnt/live-media/live/rootfs.squashfs"
    exit 1
fi

echo "[1/7] Unmounting any existing partitions on $TARGET_DISK..."
for p in "${TARGET_DISK}"*; do
    [ "$p" = "$TARGET_DISK" ] && continue
    umount -lf "$p" 2>/dev/null || true
done
swapoff -a 2>/dev/null || true

echo "[2/7] Creating GPT partition table (BIOS Boot + EFI + Root EXT4)..."
parted -s "$TARGET_DISK" mklabel gpt
parted -s "$TARGET_DISK" mkpart biosboot 1MiB 3MiB
parted -s "$TARGET_DISK" set 1 bios_grub on
parted -s "$TARGET_DISK" mkpart ESP fat32 3MiB 259MiB
parted -s "$TARGET_DISK" set 2 esp on
parted -s "$TARGET_DISK" mkpart primary ext4 259MiB 100%

partprobe "$TARGET_DISK" 2>/dev/null || blockdev --rereadpt "$TARGET_DISK" 2>/dev/null || true
udevadm settle 2>/dev/null || mdev -s 2>/dev/null || true
sleep 2

if echo "$TARGET_DISK" | grep -qE "nvme|mmcblk|loop"; then
    PART_EFI="${TARGET_DISK}p2"
    PART_ROOT="${TARGET_DISK}p3"
else
    PART_EFI="${TARGET_DISK}2"
    PART_ROOT="${TARGET_DISK}3"
fi

if [ ! -b "$PART_EFI" ] || [ ! -b "$PART_ROOT" ]; then
    echo "ERROR: Partition device nodes $PART_EFI / $PART_ROOT did not appear."
    exit 1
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
unsquashfs -f -d "$MNT" "$SQUASH_PATH"

echo "[5/7] Copying kernel and initramfs..."
cp -a "${BOOT_DIR}/vmlinuz-samiros" "$MNT/boot/vmlinuz-samiros"
cp -a "${BOOT_DIR}/initramfs-samiros.img" "$MNT/boot/initramfs-samiros.img"

ROOT_UUID="$(blkid -s UUID -o value "$PART_ROOT")"
EFI_UUID="$(blkid -s UUID -o value "$PART_EFI")"

cat > "$MNT/etc/fstab" <<EOF
UUID=${ROOT_UUID}  /          ext4  defaults,noatime  0 1
UUID=${EFI_UUID}   /boot/efi  vfat  umask=0077        0 2
tmpfs              /tmp       tmpfs defaults,nosuid,nodev 0 0
EOF

echo "$TARGET_HOST" > "$MNT/etc/hostname"
rm -f "$MNT/etc/local.d/samiros-ci-probe.start"
touch "$MNT/.samiros-root-${ROOT_UUID}"

echo "[6/7] Configuring user account & bootloader..."
if [ "$TARGET_USER" != "samir" ]; then
    chroot "$MNT" sh -c "
      addgroup ${TARGET_USER} 2>/dev/null || true
      adduser -D -s /bin/ash -G ${TARGET_USER} ${TARGET_USER}
      for g in wheel audio video input netdev plugdev vboxsf; do adduser ${TARGET_USER} \$g 2>/dev/null || true; done
      cp -a /home/samir/. /home/${TARGET_USER}/
      chown -R ${TARGET_USER}:${TARGET_USER} /home/${TARGET_USER}
    "
fi
echo "${TARGET_USER}:${TARGET_PASS}" | chroot "$MNT" chpasswd
echo "root:${TARGET_PASS}" | chroot "$MNT" chpasswd

cat > "$MNT/etc/lightdm/lightdm.conf" <<EOF
[Seat:*]
user-session=openbox
autologin-user=${TARGET_USER}
autologin-user-timeout=0
greeter-session=lightdm-gtk-greeter
EOF

mount --bind /dev "$MNT/dev"
mount --bind /proc "$MNT/proc"
mount --bind /sys "$MNT/sys"

BIOS_OK=0
EFI_OK=0
if chroot "$MNT" grub-install --target=i386-pc --boot-directory=/boot "$TARGET_DISK"; then
    BIOS_OK=1
fi
if chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/boot/efi --boot-directory=/boot --bootloader-id=SamirOS --removable --no-nvram; then
    EFI_OK=1
fi
if [ -d /sys/firmware/efi ]; then
    chroot "$MNT" grub-install --target=x86_64-efi --efi-directory=/boot/efi --boot-directory=/boot --bootloader-id=SamirOS || true
fi

if [ "$BIOS_OK" -eq 0 ] && [ "$EFI_OK" -eq 0 ]; then
    echo "ERROR: Both BIOS and UEFI GRUB installations failed."
    umount -lf "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/boot/efi" "$MNT" 2>/dev/null || true
    exit 1
fi

mkdir -p "$MNT/boot/grub"
cat > "$MNT/boot/grub/grub.cfg" <<EOF
set timeout=3
set default=0
menuentry "SamirOS" {
    linux /boot/vmlinuz-samiros root=UUID=${ROOT_UUID} rw quiet loglevel=3 i915.enable_fbc=1 i915.enable_psr=0 zswap.enabled=1
    initrd /boot/initramfs-samiros.img
}
menuentry "SamirOS Recovery" {
    linux /boot/vmlinuz-samiros root=UUID=${ROOT_UUID} rw single
    initrd /boot/initramfs-samiros.img
}
EOF

echo "[7/7] Syncing disk and cleaning up mounts..."
sync
umount -lf "$MNT/dev" "$MNT/proc" "$MNT/sys" "$MNT/boot/efi" "$MNT"
eject /dev/sr0 2>/dev/null || true

echo "SAMIROS_INSTALL_COMPLETE"
echo "Remove the installation ISO / USB pendrive from your VM or PC, then reboot."
