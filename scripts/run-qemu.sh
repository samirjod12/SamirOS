#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-bios}"
RAM_MB="${2:-2048}"

if [[ ! -f SamirOS.iso ]]; then
  echo "ERROR: SamirOS.iso not found. Build it first or download from GitHub Actions."
  exit 1
fi

UEFI_ARGS=()
if [[ "$MODE" == "uefi" ]]; then
  OVMF="/usr/share/ovmf/OVMF.fd"
  [[ -f /usr/share/OVMF/OVMF_CODE.fd ]] && OVMF="/usr/share/OVMF/OVMF_CODE.fd"
  UEFI_ARGS=(-bios "$OVMF")
fi

exec qemu-system-x86_64 \
  -m "$RAM_MB" \
  -smp 2 \
  -cdrom SamirOS.iso \
  -boot d \
  -vga std \
  -device intel-hda -device hda-duplex \
  -nic user,model=e1000 \
  "${UEFI_ARGS[@]}"
