# Hardware Compatibility & Sandy Bridge Notes

## Primary Target Hardware

- **CPU**: Intel Celeron 847 @ 1.10 GHz (2 cores, x86_64)
- **RAM**: 2 GB DDR3
- **GPU**: Intel HD Graphics (Sandy Bridge Gen6, PCI vendor 8086)
- **Display**: 1366x768

## Graphics & Hardware Video Acceleration (Intel Sandy Bridge)

1. **Kernel Driver**: `i915` (`CONFIG_DRM_I915=m`) with `linux-firmware-i915`.
2. **OpenGL / Mesa**: `mesa-dri-gallium` provides the `crocus` Gallium driver for Intel Gen4–Gen7 (Sandy Bridge).
3. **VA-API Video Decoding**:
   - Sandy Bridge uses **`libva-intel-driver` (`i965_drv_video.so`)**, NOT `intel-media-driver` (`iHD`), which only supports Broadwell (Gen8) and newer.
   - Sandy Bridge hardware decode supports **H.264 (AVC)** and MPEG-2/VC-1. It does **NOT** have hardware decoding for **VP9** or **AV1**.
   - Therefore, smooth YouTube playback on Celeron 847 requires YouTube to serve **H.264** streams (via `h264ify` or Chromium media codec selection) at **360p/480p** (and **720p** where thermal/CPU headroom permits).
   - `browser/samir-browser.sh` checks `vainfo` at runtime rather than assuming hardware decode is available. Inside VMs (QEMU/VirtualBox/VMware) or systems without VA-API, it automatically falls back to low-CPU software decoding.
   - Run `samir-check-vaapi` inside Samir Terminal on physical hardware to inspect `i915`, `/dev/dri/renderD128`, and `vainfo` output.

## Wi-Fi, Audio & Power Management

- **Wi-Fi**: Includes `linux-firmware-iwlwifi`, `linux-firmware-atheros`, `linux-firmware-rtlwifi`, `linux-firmware-realtek`, `linux-firmware-brcm` + `NetworkManager`.
- **Audio**: `snd_hda_intel` + Realtek/Conexant/HDMI codecs + `pipewire` + `wireplumber`.
- **Memory Compression**: `zram-init` configures a 50% RAM (`~1 GB` on a 2 GB machine) `zstd`-compressed swap device to prevent out-of-memory browser tab crashes during YouTube playback.
