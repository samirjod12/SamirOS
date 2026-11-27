#!/usr/bin/env bash
set -euo pipefail
source config/samiros.conf

ISO_ROOT="build/iso-root"
mkdir -p "$ISO_ROOT/boot/grub" "$ISO_ROOT/isolinux" build-logs

cp boot/grub/grub.cfg "$ISO_ROOT/boot/grub/grub.cfg"
cp boot/isolinux/isolinux.cfg "$ISO_ROOT/isolinux/isolinux.cfg"

# Copy ISOLINUX BIOS files if present
for p in /usr/lib/ISOLINUX/isolinux.bin /usr/lib/syslinux/modules/bios/ldlinux.c32 \
         /usr/lib/syslinux/modules/bios/menu.c32 /usr/lib/syslinux/modules/bios/libutil.c32 \
         /usr/lib/syslinux/modules/bios/libcom32.c32; do
  if [[ -f "$p" ]]; then
    cp "$p" "$ISO_ROOT/isolinux/"
  fi
done

echo "Generating hybrid BIOS + UEFI bootable SamirOS.iso..."
grub-mkrescue \
  --output=SamirOS.iso \
  "$ISO_ROOT" \
  -- -volid "$SAMIROS_ISO_LABEL" \
  2>&1 | tee build-logs/iso-build.log

if [[ ! -s SamirOS.iso ]]; then
  echo "ERROR: SamirOS.iso failed to generate."
  exit 1
fi

sha256sum SamirOS.iso > SamirOS-checksums.txt
sha512sum SamirOS.iso >> SamirOS-checksums.txt

echo "Generated SamirOS.iso ($(du -h SamirOS.iso | cut -f1))"
cat SamirOS-checksums.txt
