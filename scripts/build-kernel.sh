#!/usr/bin/env bash
set -euo pipefail
source config/samiros.conf

mkdir -p build/kernel-src build/boot build/kernel-modules build-logs
rm -rf build/boot/* build/kernel-modules/*

TARBALL="build/kernel-src/linux-${KERNEL_VERSION}.tar.xz"
SRC_DIR="build/kernel-src/linux-${KERNEL_VERSION}"

if [[ ! -f "$TARBALL" ]]; then
  echo "Downloading Linux kernel ${KERNEL_VERSION} from kernel.org..."
  curl -fL --retry 3 -o "$TARBALL" "$KERNEL_URL"
  curl -fL --retry 3 -o "build/kernel-src/sha256sums.asc" \
    "https://cdn.kernel.org/pub/linux/kernel/${KERNEL_MAJOR}/sha256sums.asc"
  EXPECTED_SHA="$(grep "linux-${KERNEL_VERSION}.tar.xz" build/kernel-src/sha256sums.asc | awk '{print $1}')"
  if [[ -z "$EXPECTED_SHA" ]]; then
    echo "ERROR: Could not find SHA256 for linux-${KERNEL_VERSION}.tar.xz in kernel.org sha256sums.asc"
    exit 1
  fi
  echo "${EXPECTED_SHA}  ${TARBALL}" | sha256sum -c -
fi

if [[ ! -d "$SRC_DIR" ]]; then
  echo "Extracting Linux ${KERNEL_VERSION}..."
  tar -xf "$TARBALL" -C build/kernel-src
fi

pushd "$SRC_DIR" >/dev/null
KBUILD_OUTPUT="$(pwd)/out"
mkdir -p "$KBUILD_OUTPUT"

echo "Generating merged SamirOS x86_64 Celeron 847 config..."
make O="$KBUILD_OUTPUT" x86_64_defconfig
./scripts/kconfig/merge_config.sh -m -O "$KBUILD_OUTPUT" \
  "$KBUILD_OUTPUT/.config" \
  "$(realpath ../../../kernel/configs/samiros-x86_64-celeron847.config)"
make O="$KBUILD_OUTPUT" olddefconfig

echo "Compiling kernel bzImage and modules with $(nproc) threads..."
make O="$KBUILD_OUTPUT" -j"$(nproc)" bzImage modules 2>&1 | tee ../../../build-logs/kernel-build.log

cp "$KBUILD_OUTPUT/arch/x86/boot/bzImage" ../../../build/boot/vmlinuz-samiros
make O="$KBUILD_OUTPUT" INSTALL_MOD_PATH="$(realpath ../../../build/kernel-modules)" modules_install
KREL="$(make -s O="$KBUILD_OUTPUT" kernelrelease)"
echo "$KREL" > ../../../build/boot/kernel.release

# Reclaim source build space on CI runners after extracting artifacts
rm -rf "$KBUILD_OUTPUT"
popd >/dev/null

echo "Kernel built successfully: $(cat build/boot/kernel.release)"
