#!/usr/bin/env bash
# radeon-bundle.sh - the Xclipse Metal bundle under the name the kernel's AMD accelerator publishes.
#
#   userland/metal-xclipse/radeon-bundle.sh [OUT]      (macOS: codesign, plutil)
#
# OUT (default out/userland-xclipse) holds NativeAdrenoMetal.bundle from `build-linux.sh --xclipse`, whose device class
# is already OneiOSRadeonMetalDevice (build-linux.sh's xclipse_stage). On an amdgpu host the guest kernel publishes the
# RADEON accelerator (kernel/patches/oneios-hosted/gpu/OneiOSGpuChoice.h), which names MetalPluginName
# OneiOSRadeonMetal and MetalPluginClassName OneiOSRadeonMetalDevice, and xnuhost takes its amdgpu renderer only when
# the gpuaddon has addons/OneiOSRadeonMetal.bundle/OneiOSRadeonMetal with its oneios-target
# (runtime/xnuhost/src/gpu3d_amdgpu/addon.rs). This makes OUT/OneiOSRadeonMetal.bundle: the same files, the executable
# renamed, Info.plist naming it and the class, and the bundle signed again ad hoc with 4 KiB pages. RADV
# (libvulkan_freedreno.dylib) keeps its own signature. Prints each Mach-O's CDHash.
set -euo pipefail
OUT=${1:-out/userland-xclipse}
say() { echo "radeon-bundle: $*"; }
die() { echo "radeon-bundle: $*" >&2; exit 1; }
src=$OUT/NativeAdrenoMetal.bundle
dst=$OUT/OneiOSRadeonMetal.bundle
[ -f "$src/NativeAdrenoMetal" ] || die "no $src/NativeAdrenoMetal: run build-linux.sh --xclipse first"
[ "$(/usr/libexec/PlistBuddy -c 'Print :NSPrincipalClass' "$src/Info.plist")" = OneiOSRadeonMetalDevice ] \
  || die "$src's principal class is not OneiOSRadeonMetalDevice: the bundle was built without the rename"
nm -m "$src/NativeAdrenoMetal" | grep -q '_OBJC_CLASS_$_OneiOSRadeonMetalDevice' \
  || die "$src/NativeAdrenoMetal defines no OneiOSRadeonMetalDevice class"
rm -rf "$dst"
cp -R "$src" "$dst"
rm -rf "$dst/_CodeSignature"
mv "$dst/NativeAdrenoMetal" "$dst/OneiOSRadeonMetal"
plutil -replace CFBundleExecutable -string OneiOSRadeonMetal "$dst/Info.plist"
plutil -replace CFBundleIdentifier -string org.oneios.OneiOSRadeonMetal.radv-xclipse "$dst/Info.plist"
plutil -convert xml1 "$dst/Info.plist"
codesign --force --sign - --pagesize 4096 --identifier org.oneios.OneiOSRadeonMetal.radv-xclipse "$dst"
codesign --verify --strict "$dst"
codesign --verify --strict "$dst/libvulkan_freedreno.dylib"
for f in "$dst/OneiOSRadeonMetal" "$dst/libvulkan_freedreno.dylib"; do
  d=$(codesign --display --verbose=4 "$f" 2>&1)
  grep -q '^Page size=4096$' <<< "$d" || die "$f: not signed with 4 KiB pages"
  say "$(basename "$f"): $(sed -n 's/^CDHash=//p' <<< "$d" | head -1) $(sed -n 's/^Identifier=//p' <<< "$d")"
done
say "target $(cat "$dst/oneios-target"); $(find "$dst" -type f | wc -l | tr -d ' ') files in $dst"
