#!/usr/bin/env bash
set -euo pipefail

mkdir -p build/branding

SRC_LOGO="assets/branding/samir-logo.png"
PLACEHOLDER_ACTIVE=0

if [[ ! -f "$SRC_LOGO" ]]; then
  echo "WARNING: Official logo not found at $SRC_LOGO."
  echo "WARNING: Generating temporary monochrome placeholder until user commits assets/branding/samir-logo.png."
  PLACEHOLDER_ACTIVE=1
  convert -size 512x512 xc:none \
    -stroke "#FFFFFF" -strokewidth 24 -fill "#0D0D0D" \
    -draw "polygon 256,36 452,146 452,366 256,476 60,366 60,146" \
    -stroke none -fill "#FFFFFF" -gravity center -font DejaVu-Sans-Bold -pointsize 250 \
    -annotate +0+10 "S" \
    "build/branding/master-logo.png"
else
  cp "$SRC_LOGO" "build/branding/master-logo.png"
fi

# Generate aspect-ratio-preserved transparent PNG assets without distortion or cropping
convert "build/branding/master-logo.png" -resize 160x160 -background none "build/branding/plymouth-logo.png"
convert "build/branding/master-logo.png" -resize 48x48   -background none "build/branding/start-logo.png"
convert "build/branding/master-logo.png" -resize 128x128 -background none "build/branding/login-logo.png"
convert "build/branding/master-logo.png" -resize 96x96   -background none "build/branding/about-logo.png"

# OLED black wallpaper & Plymouth minimal progress bar pixel textures
convert -size 1x1 xc:"#000000" "build/branding/oled-black.png"
convert -size 4x2 xc:"#262626" "build/branding/progress-track.png"
convert -size 4x2 xc:"#FFFFFF" "build/branding/progress-fill.png"

echo "BRANDING_PLACEHOLDER_ACTIVE=${PLACEHOLDER_ACTIVE}" > build/branding/status.env
echo "Branding assets prepared (placeholder=${PLACEHOLDER_ACTIVE})."
