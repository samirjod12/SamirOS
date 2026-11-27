#!/bin/sh
# Sandy Bridge Graphics & VA-API Hardware Decode Verification Utility

echo "=== SamirOS Graphics & Hardware Decode Diagnostics ==="
echo "Kernel: $(uname -r)"
echo ""
echo "[1] Loaded DRM / i915 Kernel Driver:"
lsmod 2>/dev/null | grep -E "i915|drm|virtio_gpu|vboxvideo|vmwgfx" || echo "  No DRM module listed in lsmod"
echo ""
echo "[2] DRM Render Nodes:"
ls -l /dev/dri/ 2>/dev/null || echo "  /dev/dri not present"
echo ""
echo "[3] VA-API (LIBVA_DRIVER_NAME=i965 for Sandy Bridge):"
if command -v vainfo >/dev/null 2>&1; then
    LIBVA_DRIVER_NAME=i965 vainfo 2>&1 || echo "  vainfo failed (expected on VMs without GPU passthrough)"
else
    echo "  vainfo not installed"
fi
echo ""
echo "[4] FFmpeg H.264 / VP9 Codec Support:"
if command -v ffmpeg >/dev/null 2>&1; then
    ffmpeg -hide_banner -decoders 2>/dev/null | grep -E "h264|vp9|av1" | head -n 12
else
    echo "  ffmpeg not installed"
fi
