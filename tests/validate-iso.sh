#!/usr/bin/env bash
set -euo pipefail

echo "=== SamirOS ISO & RootFS Automated Validation ==="

if [[ ! -f SamirOS.iso ]]; then
  echo "FAIL: SamirOS.iso does not exist."
  exit 1
fi

ISO_SIZE=$(stat -c%s SamirOS.iso)
echo "ISO size: ${ISO_SIZE} bytes ($(du -h SamirOS.iso | cut -f1))"
if (( ISO_SIZE < 50000000 )); then
  echo "FAIL: SamirOS.iso is unexpectedly small (${ISO_SIZE} bytes)."
  exit 1
fi

# Verify ISO9660 + El Torito BIOS/UEFI boot catalog via xorriso
ISO_REPORT="$(xorriso -indev SamirOS.iso -report_el_torito plain 2>&1)"
echo "$ISO_REPORT"
echo "$ISO_REPORT" | grep -qi "El Torito" || { echo "FAIL: Missing El Torito boot record."; exit 1; }

# Verify required files exist inside the ISO image
ISO_LIST="$(xorriso -indev SamirOS.iso -find / -exec echo -- 2>/dev/null)"
for req in "/boot/vmlinuz-samiros" "/boot/initramfs-samiros.img" "/live/rootfs.squashfs" "/boot/grub/grub.cfg"; do
  echo "$ISO_LIST" | grep -q "$req" || { echo "FAIL: Missing $req inside SamirOS.iso"; exit 1; }
done

# Verify kernel architecture is x86_64 bzImage
file build/boot/vmlinuz-samiros | grep -qiE "Linux kernel.*x86" || { echo "FAIL: Kernel is not x86/x86_64 bzImage."; exit 1; }

# Verify SquashFS integrity and required desktop/browser/system utilities
ROOTFS="build/rootfs"
for bin in \
  "$ROOTFS/usr/bin/openbox" \
  "$ROOTFS/usr/bin/tint2" \
  "$ROOTFS/usr/bin/jgmenu" \
  "$ROOTFS/usr/bin/pcmanfm" \
  "$ROOTFS/usr/bin/lxterminal" \
  "$ROOTFS/usr/local/bin/samir-settings" \
  "$ROOTFS/usr/local/bin/samir-monitor" \
  "$ROOTFS/usr/local/bin/samir-network" \
  "$ROOTFS/usr/local/bin/samir-software" \
  "$ROOTFS/usr/local/bin/samir-installer" \
  "$ROOTFS/usr/local/bin/samir-power" \
  "$ROOTFS/usr/local/bin/samir-about" \
  "$ROOTFS/usr/local/bin/samir-browser" \
  "$ROOTFS/usr/local/bin/samir-menu" \
  "$ROOTFS/usr/share/icons/SamirOS-Mono/index.theme" \
  "$ROOTFS/usr/share/plymouth/themes/samiros/samiros.plymouth" \
  "$ROOTFS/usr/share/samiros/branding/start-logo.png"; do
  if [[ ! -e "$bin" ]]; then
    echo "FAIL: Missing required rootfs component: $bin"
    exit 1
  fi
done

# Verify Chromium binary exists
if [[ ! -x "$ROOTFS/usr/bin/chromium" && ! -x "$ROOTFS/usr/bin/chromium-browser" ]]; then
  echo "FAIL: Chromium browser missing from rootfs."
  exit 1
fi

# Verify x86-64 ELF architecture of compiled SamirOS utilities
file "$ROOTFS/usr/local/bin/samir-settings" | grep -q "x86-64" || { echo "FAIL: samir-settings is not x86-64 ELF."; exit 1; }

unsquashfs -s build/iso-root/live/rootfs.squashfs >/dev/null
echo "PASS: ISO structure, kernel, initramfs, SquashFS, desktop, browser, and utilities verified."
