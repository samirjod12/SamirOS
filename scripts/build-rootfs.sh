#!/usr/bin/env bash
set -euo pipefail
source config/samiros.conf

ROOTFS="build/rootfs"
mkdir -p "$ROOTFS" build/iso-root/live build/apk-cache

echo "Fetching Alpine ${ALPINE_BRANCH} minirootfs..."
LATEST_FILE="$(curl -fsSL "${ALPINE_MIRROR}/${ALPINE_BRANCH}/releases/x86_64/latest-releases.yaml" \
  | awk '/file: alpine-minirootfs-.*-x86_64\.tar\.gz/{print $2; exit}' || true)"
MINI_FILE="${LATEST_FILE:-alpine-minirootfs-${ALPINE_MINIROOTFS_VERSION}-x86_64.tar.gz}"
MINI_TAR="build/${MINI_FILE}"
MINI_URL="${ALPINE_MIRROR}/${ALPINE_BRANCH}/releases/x86_64/${MINI_FILE}"
if [[ ! -f "$MINI_TAR" ]]; then
  curl -fL --retry 3 -o "$MINI_TAR" "$MINI_URL"
  curl -fL --retry 3 -o "${MINI_TAR}.sha256" "${MINI_URL}.sha256"
  (cd build && sha256sum -c "$(basename "${MINI_TAR}.sha256")")
fi

sudo rm -rf "$ROOTFS"
mkdir -p "$ROOTFS"
sudo tar -xzf "$MINI_TAR" -C "$ROOTFS"

# Configure Alpine repositories
sudo tee "$ROOTFS/etc/apk/repositories" >/dev/null <<EOF
${ALPINE_MIRROR}/${ALPINE_BRANCH}/main
${ALPINE_MIRROR}/${ALPINE_BRANCH}/community
EOF

sudo cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

# Mount chroot pseudo-filesystems
cleanup_mounts() {
  sudo umount -lf "$ROOTFS/dev/pts" 2>/dev/null || true
  sudo umount -lf "$ROOTFS/dev" 2>/dev/null || true
  sudo umount -lf "$ROOTFS/proc" 2>/dev/null || true
  sudo umount -lf "$ROOTFS/sys" 2>/dev/null || true
}
trap cleanup_mounts EXIT

sudo mount --bind /dev "$ROOTFS/dev"
sudo mount --bind /dev/pts "$ROOTFS/dev/pts"
sudo mount --bind /proc "$ROOTFS/proc"
sudo mount --bind /sys "$ROOTFS/sys"

# Build space-separated package list from config/packages.list
PKGS="$(grep -vE '^\s*(#|$)' config/packages.list | tr '\n' ' ')"

echo "Installing Alpine packages into rootfs..."
sudo chroot "$ROOTFS" /sbin/apk update
# shellcheck disable=SC2086
sudo chroot "$ROOTFS" /sbin/apk add --no-cache $PKGS

echo "Compiling SamirOS native C/GTK3 applications inside Alpine musl chroot..."
sudo chroot "$ROOTFS" /sbin/apk add --no-cache --virtual .samiros-build \
  gcc musl-dev make pkgconf gtk+3.0-dev
sudo mkdir -p "$ROOTFS/tmp/samiros-apps"
sudo cp -r applications/* "$ROOTFS/tmp/samiros-apps/"
sudo chroot "$ROOTFS" /bin/sh -c "cd /tmp/samiros-apps && make && install -m 0755 samir-settings samir-monitor samir-network samir-software samir-installer samir-power samir-about /usr/local/bin/"
sudo rm -rf "$ROOTFS/tmp/samiros-apps"
sudo chroot "$ROOTFS" /sbin/apk del .samiros-build

echo "Installing kernel modules..."
sudo mkdir -p "$ROOTFS/lib/modules"
sudo cp -a build/kernel-modules/lib/modules/* "$ROOTFS/lib/modules/"
KREL="$(cat build/boot/kernel.release)"
sudo chroot "$ROOTFS" depmod "$KREL"

echo "Installing SamirOS configs, desktop environment, icons, branding, and browser policies..."
sudo install -m 0755 applications/bin/samir-menu "$ROOTFS/usr/local/bin/samir-menu"
sudo install -m 0755 applications/bin/samir-tray "$ROOTFS/usr/local/bin/samir-tray"
sudo install -m 0755 browser/samir-browser.sh "$ROOTFS/usr/local/bin/samir-browser"
sudo install -m 0755 browser/check-vaapi.sh "$ROOTFS/usr/local/bin/samir-check-vaapi"
sudo install -m 0755 installer/install-samiros.sh "$ROOTFS/usr/local/bin/samir-installer-backend"

sudo mkdir -p "$ROOTFS/usr/share/applications"
sudo cp applications/desktop-entries/*.desktop "$ROOTFS/usr/share/applications/"

# Chromium policy
sudo mkdir -p "$ROOTFS/etc/chromium/policies/managed"
sudo cp browser/policies/managed/samiros_policies.json "$ROOTFS/etc/chromium/policies/managed/"

# Branding assets
sudo mkdir -p "$ROOTFS/usr/share/samiros/branding"
sudo cp build/branding/*.png "$ROOTFS/usr/share/samiros/branding/"
sudo cp build/branding/status.env "$ROOTFS/usr/share/samiros/branding/status.env"

# Plymouth theme
sudo mkdir -p "$ROOTFS/usr/share/plymouth/themes/samiros"
sudo cp boot/plymouth/samiros/* "$ROOTFS/usr/share/plymouth/themes/samiros/"
sudo cp build/branding/plymouth-logo.png "$ROOTFS/usr/share/plymouth/themes/samiros/logo.png"
sudo cp build/branding/progress-track.png "$ROOTFS/usr/share/plymouth/themes/samiros/progress-track.png"
sudo cp build/branding/progress-fill.png "$ROOTFS/usr/share/plymouth/themes/samiros/progress-fill.png"
sudo mkdir -p "$ROOTFS/etc/plymouth"
sudo tee "$ROOTFS/etc/plymouth/plymouthd.conf" >/dev/null <<'EOF'
[Daemon]
Theme=samiros
ShowDelay=0
EOF

# Monochrome XDG Icon Theme
sudo mkdir -p "$ROOTFS/usr/share/icons/SamirOS-Mono"
sudo cp -r desktop/icons/SamirOS-Mono/* "$ROOTFS/usr/share/icons/SamirOS-Mono/"
sudo ln -sf samir-files.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/system-file-manager.svg"
sudo ln -sf samir-browser.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/web-browser.svg"
sudo ln -sf samir-settings.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/preferences-system.svg"
sudo ln -sf samir-terminal.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/utilities-terminal.svg"
sudo ln -sf samir-monitor.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/utilities-system-monitor.svg"
sudo ln -sf samir-software.svg "$ROOTFS/usr/share/icons/SamirOS-Mono/scalable/apps/system-software-install.svg"
sudo chroot "$ROOTFS" gtk-update-icon-cache -f /usr/share/icons/SamirOS-Mono 2>/dev/null || true

# Desktop Environment Configs
sudo mkdir -p "$ROOTFS/etc/xdg/openbox" "$ROOTFS/usr/share/themes/SamirOS-OLED/openbox-3" \
  "$ROOTFS/etc/xdg/tint2" "$ROOTFS/etc/xdg/jgmenu" "$ROOTFS/etc/xdg/dunst" \
  "$ROOTFS/etc/xdg/gtk-3.0" "$ROOTFS/etc/xdg/lxterminal" "$ROOTFS/etc/lightdm"
sudo cp desktop/openbox/rc.xml "$ROOTFS/etc/xdg/openbox/rc.xml"
sudo cp desktop/openbox/autostart "$ROOTFS/etc/xdg/openbox/autostart"
sudo chmod +x "$ROOTFS/etc/xdg/openbox/autostart"
sudo cp desktop/openbox/themerc "$ROOTFS/usr/share/themes/SamirOS-OLED/openbox-3/themerc"
sudo cp desktop/tint2/tint2rc "$ROOTFS/etc/xdg/tint2/tint2rc"
sudo cp desktop/jgmenu/jgmenurc "$ROOTFS/etc/xdg/jgmenu/jgmenurc"
sudo cp desktop/jgmenu/prepend.csv "$ROOTFS/etc/xdg/jgmenu/prepend.csv"
sudo cp desktop/dunst/dunstrc "$ROOTFS/etc/xdg/dunst/dunstrc"
sudo cp desktop/gtk-3.0/settings.ini "$ROOTFS/etc/xdg/gtk-3.0/settings.ini"
sudo cp desktop/gtk-3.0/gtk.css "$ROOTFS/etc/xdg/gtk-3.0/gtk.css"
sudo cp desktop/lxterminal/lxterminal.conf "$ROOTFS/etc/xdg/lxterminal/lxterminal.conf"
sudo cp desktop/lightdm/lightdm-gtk-greeter.conf "$ROOTFS/etc/lightdm/lightdm-gtk-greeter.conf"

# Security, firewall, sysctl, zram, doas
sudo cp config/sysctl-samiros.conf "$ROOTFS/etc/sysctl.d/99-samiros.conf"
sudo cp config/nftables.conf "$ROOTFS/etc/nftables.nft"
sudo cp config/zram.conf "$ROOTFS/etc/conf.d/zram-init"
sudo cp config/doas.conf "$ROOTFS/etc/doas.d/samiros.conf"
sudo chmod 0400 "$ROOTFS/etc/doas.d/samiros.conf"

# Hostname, release info, non-root daily user
echo "$SAMIROS_HOSTNAME" | sudo tee "$ROOTFS/etc/hostname" >/dev/null
source build/branding/status.env
sudo tee "$ROOTFS/etc/samiros-release" >/dev/null <<EOF
SamirOS ${SAMIROS_VERSION} (${SAMIROS_CODENAME})
Base: Alpine Linux ${ALPINE_BRANCH} (musl + BusyBox + OpenRC)
Kernel: ${KREL}
Architecture: ${SAMIROS_ARCH}
Logo Placeholder Active: ${BRANDING_PLACEHOLDER_ACTIVE}
EOF

sudo chroot "$ROOTFS" /bin/sh -c "
  addgroup -S wheel 2>/dev/null || true
  addgroup -S audio 2>/dev/null || true
  addgroup -S video 2>/dev/null || true
  addgroup -S input 2>/dev/null || true
  addgroup -S netdev 2>/dev/null || true
  addgroup -S plugdev 2>/dev/null || true
  adduser -D -s /bin/ash -G wheel ${SAMIROS_USER}
  adduser ${SAMIROS_USER} audio
  adduser ${SAMIROS_USER} video
  adduser ${SAMIROS_USER} input
  adduser ${SAMIROS_USER} netdev
  adduser ${SAMIROS_USER} plugdev
  echo '${SAMIROS_USER}:samiros' | chpasswd
  echo 'root:samiros' | chpasswd
  mkdir -p /home/${SAMIROS_USER}/.config/openbox /home/${SAMIROS_USER}/.config/gtk-3.0 /home/${SAMIROS_USER}/.config/lxterminal
  cp /etc/xdg/openbox/rc.xml /home/${SAMIROS_USER}/.config/openbox/
  cp /etc/xdg/openbox/autostart /home/${SAMIROS_USER}/.config/openbox/
  cp /etc/xdg/gtk-3.0/settings.ini /home/${SAMIROS_USER}/.config/gtk-3.0/
  cp /etc/xdg/gtk-3.0/gtk.css /home/${SAMIROS_USER}/.config/gtk-3.0/
  cp /etc/xdg/lxterminal/lxterminal.conf /home/${SAMIROS_USER}/.config/lxterminal/
  echo 'exec openbox-session' > /home/${SAMIROS_USER}/.xinitrc
  chown -R ${SAMIROS_USER}:${SAMIROS_USER} /home/${SAMIROS_USER}
"

# Configure LightDM default session & Live auto-login
sudo tee "$ROOTFS/etc/lightdm/lightdm.conf" >/dev/null <<EOF
[Seat:*]
user-session=openbox
autologin-user=${SAMIROS_USER}
autologin-user-timeout=0
greeter-session=lightdm-gtk-greeter
EOF

# Enable essential OpenRC services only (minimal background services)
sudo chroot "$ROOTFS" /bin/sh -c "
  rc-update add devfs sysinit
  rc-update add dmesg sysinit
  rc-update add mdev sysinit 2>/dev/null || true
  rc-update add udev sysinit
  rc-update add udev-trigger sysinit
  rc-update add hostname boot
  rc-update add bootmisc boot
  rc-update add sysctl boot
  rc-update add zram-init boot
  rc-update add dbus default
  rc-update add elogind default
  rc-update add networkmanager default
  rc-update add bluetooth default
  rc-update add nftables default
  rc-update add chronyd default
  rc-update add lightdm default
  rc-update add local default
"

# CI QEMU boot probe (inactive unless samiros.ci_probe=1 is passed on kernel cmdline)
sudo mkdir -p "$ROOTFS/etc/local.d"
sudo tee "$ROOTFS/etc/local.d/samiros-ci-probe.start" >/dev/null <<'EOF'
#!/bin/sh
if grep -q "samiros.ci_probe=1" /proc/cmdline; then
    {
        echo "=== SAMIROS_CI_PROBE_START ==="
        uname -a
        echo "--- UPTIME ---"
        cat /proc/uptime
        echo "--- FREE_MB ---"
        free -m
        echo "--- MEMINFO_SUMMARY ---"
        grep -E "MemTotal|MemFree|MemAvailable|Buffers|Cached|SwapTotal|SwapFree" /proc/meminfo
        echo "--- DF ---"
        df -h /
        echo "--- SERVICES ---"
        rc-status -a
        echo "--- CHROMIUM_CHECK ---"
        which chromium || which chromium-browser || true
        echo "=== SAMIROS_CI_PROBE_END ==="
    } > /dev/ttyS0 2>&1
    sleep 1
    poweroff -f
fi
EOF
sudo chmod +x "$ROOTFS/etc/local.d/samiros-ci-probe.start"

# Enable serial console on ttyS0 for diagnostics
sudo sed -i 's/^#ttyS0/ttyS0/' "$ROOTFS/etc/inittab" 2>/dev/null || true

cleanup_mounts
trap - EXIT

echo "Cleaning package cache and packing rootfs.squashfs (${SQUASHFS_COMP})..."
sudo rm -rf "$ROOTFS/var/cache/apk/"* "$ROOTFS/tmp/"*
sudo mksquashfs "$ROOTFS" build/iso-root/live/rootfs.squashfs \
  -comp "$SQUASHFS_COMP" -Xcompression-level "$SQUASHFS_COMP_LEVEL" -noappend

echo "Rootfs built: $(du -h build/iso-root/live/rootfs.squashfs | cut -f1)"
