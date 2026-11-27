# SamirOS Branding Assets
#
# Place the exact official white-on-transparent SamirOS logo PNG at:
#   assets/branding/samir-logo.png
#
# Note: No image attachment was present in the initial generation prompt, so no
# invented logo was substituted. Until `assets/branding/samir-logo.png` is added,
# `scripts/build-branding.sh` generates a neutral geometric placeholder and flags
# BRANDING_PLACEHOLDER_ACTIVE=1 in build outputs.
#
# Once `assets/branding/samir-logo.png` is committed (recommended >= 512x512 RGBA PNG),
# `scripts/build-branding.sh` derives properly scaled PNGs with preserved aspect
# ratio and transparency for:
#   - Plymouth boot splash (logo.png)
#   - Desktop Start button (start-logo.png)
#   - Login manager greeter (login-logo.png)
#   - About SamirOS & Installer (about-logo.png)
