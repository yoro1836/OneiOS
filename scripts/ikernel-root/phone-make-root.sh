#!/system/bin/sh
# Make the native runtime's iOS root (iPhone18,2 = V54AP, iOS 27.2.1 24B156) on the phone itself, with no PC and no
# server: the installed runtime's oneios-tool fetches the three IPSW members (11.7 GB) by range from Apple's CDN,
# this folder's fwprep (static, from the ikernel-root-tools release) makes /data/local/tmp/oneios/ikernel-root and
# the runtime's ikernel formats its data disk. Run as root, with iOS stopped; resumable (run it again after a stop):
#
#   su -c 'sh /sdcard/Download/ikernel-root-tools/phone-make-root.sh'
#
# Then: sh phone-sync-v54.sh (in Termux, as the Termux user).
set -eu
H=$(cd "$(dirname "$0")" && pwd)
S=/data/local/tmp/oneios
T=$S/runtime/bin/oneios-tool
IK=$S/runtime/bin/ikernel
W=$S/ikernel-make
URL='https://updates.cdn-apple.com/2026FallFCS/5cf23110-0e1e-4f62-aef3-746ff41c71f4/iPhone18,2_27.2.1_24B156_Restore.ipsw'

[ "$(id -u)" = 0 ] || { echo "run as root (su)"; exit 2; }
[ -x "$T" ] && [ -x "$IK" ] || { echo "no $T or $IK: install a OneiOS runtime with ikernel in the app first"; exit 2; }
if [ -e "$S/ikernel-root/sbin/launchd" ] && [ -e "$S/disks/disk0s1" ]; then
    echo "already made: $S/ikernel-root (remove it and $S/disks to make it again)"; exit 0
fi
mkdir -p "$W"
cp "$H/fwprep" "$W/fwprep"
chmod 755 "$W/fwprep"
if [ ! -e "$W/root/sbin/launchd" ]; then
    free=$(df -k /data | awk 'NR == 2 {print $4}')
    [ "$free" -ge 38000000 ] || { echo "/data has $((free / 1000000)) GB free, needs about 38 GB"; exit 2; }
    echo "== download (three IPSW members, resumable)"
    "$T" remotezip get "$URL" "$W/fw" -j 8 \
        'Firmware/all_flash/DeviceTree.v54ap.im4p' '141-10617-235.dmg.aea' '141-10103-223.dmg.aea'
    echo "== install"
    "$W/fwprep" install -firmware "$W/fw" -root "$W/root" -ikernel "$IK" -device iPhone18,2
    [ -e "$W/root/sbin/launchd" ] || { echo "no sbin/launchd in $W/root"; exit 1; }
    [ -s "$W/disks/disk0s1" ] || { echo "fwprep made no data disk ($W/disks/disk0s1)"; exit 1; }
    rm -rf "$W/fw"
fi
echo "== put in place"
mkdir -p "$S/disks"
mv "$W/disks/disk0s1" "$S/disks/disk0s1"
mv "$W/root" "$S/ikernel-root"
rm -rf "$W"
du -sh "$S/ikernel-root" 2> /dev/null || true
echo "== done: $S/ikernel-root and $S/disks/disk0s1. Next, in Termux: sh phone-sync-v54.sh"
