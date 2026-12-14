#!/bin/sh
# Make the native runtime's iOS root (iPhone18,2 = V54AP, iOS 27.2.1 24B156) on an arm64 Linux server, beside this
# script's oneios-tool and fwprep (the ikernel-root-tools CI artifact). The three IPSW members (11.7 GB) are fetched
# by range from Apple's CDN, fwprep install makes WORKDIR/ikernel-root (about 24 GB) and the members are removed.
# The data disk (disks/disk0s1, APFS) is NOT made here: its newfs_apfs runs under ikernel, which is an Android
# program; scripts/ikernel-root/phone-install-root.sh formats it on the phone after the root arrives.
#
#   sh server-make-root.sh [WORKDIR]        (default WORKDIR: $HOME/oneios-root)
#
# Resumable: run it again after a stop. Then copy the root to the phone with phone-install-root.sh.
set -eu
H=$(cd "$(dirname "$0")" && pwd)
W=${1:-$HOME/oneios-root}
URL='https://updates.cdn-apple.com/2026FallFCS/5cf23110-0e1e-4f62-aef3-746ff41c71f4/iPhone18,2_27.2.1_24B156_Restore.ipsw'
MIN_GB=40

[ "$(uname -m)" = aarch64 ] || { echo "this needs an arm64 (aarch64) Linux server, not $(uname -m)"; exit 2; }
for t in oneios-tool fwprep; do [ -x "$H/$t" ] || { echo "no $H/$t: unpack the ikernel-root-tools artifact here"; exit 2; }; done
mkdir -p "$W"
if [ -e "$W/ikernel-root/sbin/launchd" ] && [ -e "$W/ikernel-root/.system-volume" ]; then
    echo "already made: $W/ikernel-root (remove it to make it again)"; exit 0
fi
free=$(df -Pk "$W" | awk 'NR == 2 {print $4}')
[ "$free" -ge $((MIN_GB * 1000000)) ] || { echo "$W has $((free / 1000000)) GB free, needs about $MIN_GB GB"; exit 2; }

echo "== download (three IPSW members, resumable)"
"$H/oneios-tool" remotezip get "$URL" "$W/fw" -j 8 \
    'Firmware/all_flash/DeviceTree.v54ap.im4p' '141-10617-235.dmg.aea' '141-10103-223.dmg.aea'

echo "== install"
# fwprep skips the disk when disks/disk0s1 is not empty; this placeholder is removed below and the phone makes the
# real one, so ikernel (Android only) never runs here.
mkdir -p "$W/disks"
printf x > "$W/disks/disk0s1"
rc=0
"$H/fwprep" install -firmware "$W/fw" -root "$W/ikernel-root" -ikernel /bin/false -device iPhone18,2 || rc=$?
rm -f "$W/disks/disk0s1"
rmdir "$W/disks" 2> /dev/null || true
[ "$rc" = 0 ] || { echo "fwprep install failed ($rc); run this again to retry"; exit 1; }
[ -e "$W/ikernel-root/sbin/launchd" ] || { echo "no sbin/launchd in $W/ikernel-root"; exit 1; }
rm -rf "$W/fw"
du -sh "$W/ikernel-root"
echo "== done: $W/ikernel-root. Next, on the phone: phone-install-root.sh"
