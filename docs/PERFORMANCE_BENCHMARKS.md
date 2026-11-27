# SamirOS Performance Benchmarks & Measurement Policy

SamirOS **never publishes estimated or fabricated benchmark figures** as real test results.

## Measurement Targets

| Metric | Engineering Target | How Measured |
| --- | --- | --- |
| Idle RAM (booted CLI/OpenRC) | < 60 MB | `free -m` via `tests/test-qemu-boot.sh` & physical machine |
| Idle RAM (desktop logged in) | ~100 MB | `free -m` in `Samir Terminal` after Openbox + `tint2` settle |
| RAM with Browser open | Documented per run | `free -m` with 1 Chromium tab |
| RAM & CPU during YouTube 360p/480p/720p | Documented per run | `samir-monitor` / `top` on Intel Celeron 847 |
| Boot Time | Fast cold boot | `/proc/uptime` at `local.d` & LightDM ready |
| ISO & RootFS Footprint | Minimal | `du -h SamirOS.iso` & `rootfs.squashfs` |

## Automated CI Measurements (QEMU)

Each GitHub Actions build runs `tests/test-qemu-boot.sh` and attaches the real serial console output inside `SamirOS-build-logs.zip` (`build-logs/qemu-boot-report.txt`) and the GitHub Actions Step Summary.

## Physical Hardware Measurements (Pending User Run)

Physical hardware testing on **Intel Celeron 847 @ 1.10 GHz / 2 GB RAM / Sandy Bridge** cannot be executed inside cloud CI runners. After booting `SamirOS.iso` on physical hardware, record `free -m`, `samir-check-vaapi`, and `top` output during 360p/480p/720p YouTube playback here.
