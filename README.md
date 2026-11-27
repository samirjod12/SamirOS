# SamirOS

**SamirOS** is an ultra-lightweight, independently bootable x86_64 Linux distribution engineered for legacy hardware such as the Intel Celeron 847 @ 1.10 GHz (Sandy Bridge) with 2 GB RAM.

## Architecture Summary

- **Linux Kernel**: Custom-configured Linux 6.12 LTS (`kernel/configs/samiros-x86_64-celeron847.config`) compiled from official `kernel.org` source, retaining Intel `i915` graphics, HD Audio, Wi-Fi (`iwlwifi`, `ath9k`, `rtw88`, `rtl8xxxu`), Bluetooth, ZRAM, AppArmor/Seccomp/Namespaces, and `nftables`.
- **Userland Base**: Alpine Linux v3.21 (`musl` libc + BusyBox + OpenRC) for low idle memory overhead and deterministic service startup.
- **Desktop Environment**: Openbox (`SamirOS-OLED` theme) + `tint2` OLED-black taskbar + `jgmenu` Start Menu + `dunst` notifications + `SamirOS-Mono` thin white outline SVG icon set.
- **Browser**: Chromium (`browser/samir-browser.sh`) with runtime VA-API probe (`i965_drv_video.so` for Sandy Bridge H.264), 2 GB RAM flags, memory saver, and optional uBlock Origin policy.
- **Native Utilities**: Compiled C + GTK3 tools (`samir-settings`, `samir-monitor`, `samir-network`, `samir-software`, `samir-installer`, `samir-power`, `samir-about`) paired with `pcmanfm` (Samir Files) and `lxterminal` (Samir Terminal).
- **Boot & Installation**: Hybrid Legacy BIOS + UEFI `SamirOS.iso`, Plymouth OLED black boot splash in initramfs, persistent USB overlay (`SAMIROS_PERSIST`), and GPT HDD/SSD installer (`installer/install-samiros.sh`).

## Official Logo Setup (Required Action)

No image attachment was received in the initial workspace generation turn. Before triggering a final branded release:

1. Place your exact white-on-transparent PNG logo at:
   `assets/branding/samir-logo.png`
2. Push to `main`. `scripts/build-branding.sh` preserves its aspect ratio and transparency for Plymouth, the bottom-left taskbar Start button, LightDM login, Installer, and About SamirOS.

Until `assets/branding/samir-logo.png` is provided, `scripts/build-branding.sh` generates a temporary neutral monochrome mark and sets `BRANDING_PLACEHOLDER_ACTIVE=1`.

## Automated GitHub Actions Build

1. Push this repository to GitHub.
2. Open the **Actions** tab and run **Build SamirOS ISO** (`.github/workflows/build-samiros.yml`).
3. Download the generated artifacts:
   - `SamirOS.iso`
   - `SamirOS-build-logs.zip`
   - `SamirOS-checksums.txt`
4. To publish a versioned release, push a tag such as `git tag v0.1.0 && git push origin v0.1.0`. `.github/workflows/release-samiros.yml` will build, verify, and attach `SamirOS.iso` to the GitHub Release.

## Verification Status

- **Configuration & Script Validation**: Verified locally via `scripts/validate-config.sh`.
- **Full ISO Compilation & QEMU Boot Test**: Executed on GitHub Actions `ubuntu-24.04` runners (`build-samiros.yml` -> `tests/validate-iso.sh` + `tests/test-qemu-boot.sh`).
- **Physical Hardware (Intel Celeron 847 / Sandy Bridge)**: Not yet tested on physical hardware. Flash `SamirOS.iso` to USB and verify real hardware RAM, VA-API (`samir-check-vaapi`), and YouTube playback directly on the target machine.
