#!/usr/bin/env bash
set -euo pipefail

echo "=== Validating SamirOS repository configuration ==="

required_files=(
  "config/samiros.conf"
  "config/packages.list"
  "config/sysctl-samiros.conf"
  "config/nftables.conf"
  "config/zram.conf"
  "config/doas.conf"
  "kernel/configs/samiros-x86_64-celeron847.config"
  "boot/grub/grub.cfg"
  "boot/isolinux/isolinux.cfg"
  "boot/initramfs/init"
  "boot/plymouth/samiros/samiros.plymouth"
  "boot/plymouth/samiros/samiros.script"
  "desktop/openbox/rc.xml"
  "desktop/openbox/autostart"
  "desktop/openbox/themerc"
  "desktop/tint2/tint2rc"
  "desktop/jgmenu/jgmenurc"
  "desktop/jgmenu/prepend.csv"
  "desktop/icons/SamirOS-Mono/index.theme"
  "desktop/xorg/10-input.conf"
  "desktop/pcmanfm/pcmanfm.conf"
  "assets/branding/samir-logo.png"
  "assets/branding/samir-wallpaper.jpg"
  "browser/samir-browser.sh"
  "browser/policies/managed/samiros_policies.json"
  "installer/install-samiros.sh"
  "applications/Makefile"
)

for f in "${required_files[@]}"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: Missing required file: $f"
    exit 1
  fi
done

# Validate shell scripts syntax
for sh_file in scripts/*.sh tests/*.sh browser/*.sh installer/*.sh desktop/openbox/autostart boot/initramfs/init applications/bin/*; do
  [[ -f "$sh_file" ]] || continue
  if head -n1 "$sh_file" | grep -q "bash"; then
    bash -n "$sh_file"
  else
    sh -n "$sh_file"
  fi
done

# Validate Chromium JSON policy
python3 -m json.tool browser/policies/managed/samiros_policies.json >/dev/null

# Validate Openbox XML
python3 -c "import xml.etree.ElementTree as ET; ET.parse('desktop/openbox/rc.xml')"

# Validate all SVG icons parse as valid XML
for svg in desktop/icons/SamirOS-Mono/scalable/*/*.svg; do
  python3 -c "import xml.etree.ElementTree as ET; ET.parse('$svg')"
done

echo "Configuration validation passed."
