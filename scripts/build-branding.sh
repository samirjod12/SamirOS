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
convert "build/branding/master-logo.png" -trim +repage -resize 152x152 -gravity center -background none -extent 160x160 "build/branding/plymouth-logo.png"
convert "build/branding/master-logo.png" -trim +repage -resize 44x44   -gravity center -background none -extent 48x48   "build/branding/start-logo.png"
convert "build/branding/master-logo.png" -trim +repage -resize 120x120 -gravity center -background none -extent 128x128 "build/branding/login-logo.png"
convert "build/branding/master-logo.png" -trim +repage -resize 88x88   -gravity center -background none -extent 96x96   "build/branding/about-logo.png"

# Desktop & Greeter Wallpaper (1920x1080 16:9 landscape from assets/branding/samir-wallpaper.jpg)
SRC_WALLPAPER="assets/branding/samir-wallpaper.jpg"
if [[ -f "$SRC_WALLPAPER" ]]; then
  convert "$SRC_WALLPAPER" -auto-orient -resize 1920x1080^ -gravity center -extent 1920x1080 -quality 92 -strip "build/branding/wallpaper.jpg"
else
  convert -size 1920x1080 xc:"#000000" "build/branding/wallpaper.jpg"
fi

# OLED black fallback & Plymouth minimal progress bar pixel textures
convert -size 1x1 xc:"#000000" "build/branding/oled-black.png"
convert -size 4x2 xc:"#262626" "build/branding/progress-track.png"
convert -size 4x2 xc:"#FFFFFF" "build/branding/progress-fill.png"

echo "BRANDING_PLACEHOLDER_ACTIVE=${PLACEHOLDER_ACTIVE}" > build/branding/status.env
echo "Branding assets prepared (placeholder=${PLACEHOLDER_ACTIVE})."
