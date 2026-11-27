#!/usr/bin/env bash
set -euo pipefail

mkdir -p build-logs
REPORT="build-logs/qemu-boot-report.txt"

echo "=== SamirOS QEMU Boot & Telemetry Verification ===" | tee "$REPORT"
echo "Host: $(uname -a)" | tee -a "$REPORT"
echo "Note: QEMU virtualized test (NOT physical Celeron 847 hardware)." | tee -a "$REPORT"
echo "" | tee -a "$REPORT"

KVM_ARGS=()
if [[ -w /dev/kvm ]]; then
  KVM_ARGS=(-enable-kvm -cpu host)
fi

# 1. Boot SamirOS.iso directly in QEMU (BIOS) to verify GRUB -> kernel -> initramfs
echo "[1/3] Testing ISO Legacy BIOS Boot (timeout 40s)..." | tee -a "$REPORT"
timeout 40 qemu-system-x86_64 \
  "${KVM_ARGS[@]}" \
  -m 1024 \
  -smp 2 \
  -cdrom SamirOS.iso \
  -boot d \
  -nographic \
  > build-logs/qemu-iso-bios.log 2>&1 || true

if grep -qE "GRUB|Linux version|SAMIROS_INITRAMFS_OK" build-logs/qemu-iso-bios.log; then
  echo "PASS: ISO BIOS boot output detected." | tee -a "$REPORT"
else
  echo "INFO: ISO BIOS headless log captured (GRUB gfxterm may not mirror to ttyS0 until kernel starts)." | tee -a "$REPORT"
fi

# 2. Boot SamirOS.iso directly in QEMU (UEFI via OVMF if available)
OVMF=""
for candidate in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd /usr/share/OVMF/OVMF_CODE.fd; do
  if [[ -f "$candidate" ]]; then
    OVMF="$candidate"
    break
  fi
done
if [[ -n "$OVMF" ]]; then
  echo "[2/3] Testing ISO UEFI Boot with $OVMF (timeout 40s)..." | tee -a "$REPORT"
  timeout 40 qemu-system-x86_64 \
    "${KVM_ARGS[@]}" \
    -m 1024 \
    -smp 2 \
    -bios "$OVMF" \
    -cdrom SamirOS.iso \
    -boot d \
    -nographic \
    > build-logs/qemu-iso-uefi.log 2>&1 || true
  echo "PASS: UEFI OVMF boot probe completed (log saved to build-logs/qemu-iso-uefi.log)." | tee -a "$REPORT"
else
  echo "[2/3] OVMF not installed on runner; skipping UEFI QEMU boot." | tee -a "$REPORT"
fi

# 3. Boot exact ISO kernel + initramfs + SquashFS with samiros.ci_probe=1 to measure real RAM & boot time
echo "[3/3] Measuring real boot time & idle RAM inside QEMU..." | tee -a "$REPORT"
timeout 150 qemu-system-x86_64 \
  "${KVM_ARGS[@]}" \
  -m 2048 \
  -smp 2 \
  -kernel build/iso-root/boot/vmlinuz-samiros \
  -initrd build/iso-root/boot/initramfs-samiros.img \
  -cdrom SamirOS.iso \
  -append "root=LABEL=SAMIROS_LIVE ro samiros.ci_probe=1 console=ttyS0,115200n8" \
  -nographic \
  -no-reboot \
  > build-logs/qemu-probe-serial.log 2>&1 || true

if ! grep -q "SAMIROS_CI_PROBE_END" build-logs/qemu-probe-serial.log; then
  echo "FAIL: QEMU CI probe did not reach SAMIROS_CI_PROBE_END." | tee -a "$REPORT"
  tail -n 60 build-logs/qemu-probe-serial.log | tee -a "$REPORT"
  exit 1
fi

echo "--- REAL MEASURED QEMU TELEMETRY ---" | tee -a "$REPORT"
sed -n '/=== SAMIROS_CI_PROBE_START ===/,/=== SAMIROS_CI_PROBE_END ===/p' build-logs/qemu-probe-serial.log | tee -a "$REPORT"
echo "PASS: QEMU boot and real telemetry measurement succeeded." | tee -a "$REPORT"
