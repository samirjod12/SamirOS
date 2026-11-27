#!/bin/sh
# Samir Browser — Real Chromium launcher optimized for 2 GB RAM & Sandy Bridge (i915)

export LIBVA_DRIVER_NAME="${LIBVA_DRIVER_NAME:-i965}"

BROWSER_BIN=""
for candidate in /usr/bin/chromium /usr/bin/chromium-browser; do
    if [ -x "$candidate" ]; then
        BROWSER_BIN="$candidate"
        break
    fi
done

if [ -z "$BROWSER_BIN" ]; then
    notify-send "Samir Browser" "Chromium binary not found." 2>/dev/null || true
    exit 1
fi

VAAPI_FLAGS=""
if [ -e /dev/dri/renderD128 ] && command -v vainfo >/dev/null 2>&1; then
    if vainfo 2>/dev/null | grep -qE "VAProfileH264(Main|High)"; then
        VAAPI_FLAGS="--enable-features=VaapiVideoDecoder,VaapiVideoDecodeLinuxGL --ignore-gpu-blocklist --enable-zero-copy"
    fi
fi

# Low-RAM tuning for 2 GB Celeron 847 systems, with sandboxing intact
exec "$BROWSER_BIN" \
    --disable-background-mode \
    --disable-background-networking \
    --no-default-browser-check \
    --no-first-run \
    --renderer-process-limit=2 \
    --disk-cache-size=67108864 \
    --media-cache-size=33554432 \
    --js-flags="--max-old-space-size=384" \
    --enable-low-end-device-mode \
    $VAAPI_FLAGS \
    "$@"
