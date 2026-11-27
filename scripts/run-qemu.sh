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
  OVMF=""
  for candidate in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd /usr/share/OVMF/OVMF_CODE.fd; do
    [[ -f "$candidate" ]] && { OVMF="$candidate"; break; }
  done
  if [[ -z "$OVMF" ]]; then
    echo "ERROR: OVMF firmware not found. Install ovmf."
    exit 1
  fi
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
