#!/system/bin/sh
# Put the iOS root made by server-make-root.sh in place on the phone, as root (KernelSU / Magisk `su`), then format
# its data disk with the installed runtime's ikernel. The root arrives as a tar stream on stdin, so nothing but the
# root itself is written to /data. From Termux, with ssh access to the server:
#
#   ssh USER@SERVER 'tar -C oneios-root -cf - ikernel-root | zstd -T0 -3' | zstd -dc | su -c 'sh /sdcard/Download/phone-install-root.sh'
#
# Or with a tar file already on the phone:   su -c 'sh phone-install-root.sh < ikernel-root.tar'
set -eu
S=/data/local/tmp/oneios
IK=$S/runtime/bin/ikernel
[ "$(id -u)" = 0 ] || { echo "run as root (su)"; exit 2; }
[ -x "$IK" ] || { echo "no $IK: install a OneiOS runtime with ikernel in the app first"; exit 2; }
[ ! -e "$S/ikernel-root/sbin/launchd" ] || { echo "$S/ikernel-root is there already (remove it to put a new one)"; exit 2; }
free=$(df -k /data | awk 'NR == 2 {print $4}')
[ "$free" -ge 30000000 ] || { echo "/data has $((free / 1000000)) GB free, needs about 30 GB"; exit 2; }

echo "== receive the root into $S/ikernel-root.new"
rm -rf "$S/ikernel-root.new"
mkdir -p "$S/ikernel-root.new"
tar -x -C "$S/ikernel-root.new" -f -
[ -e "$S/ikernel-root.new/ikernel-root/sbin/launchd" ] || { echo "the stream had no ikernel-root/sbin/launchd"; exit 1; }
chown -R 0:0 "$S/ikernel-root.new/ikernel-root"
mv "$S/ikernel-root.new/ikernel-root" "$S/ikernel-root"
rmdir "$S/ikernel-root.new"

echo "== format the data disk (newfs_apfs under ikernel)"
mkdir -p "$S/disks"
rm -f "$S/disks/disk0s1"
truncate -s 128G "$S/disks/disk0s1"
rm -rf "$S/fwprep-scratch"
mkdir -p "$S/fwprep-scratch"
(cd "$S" && "$IK" --root "$S/ikernel-root" --scratch "$S/fwprep-scratch" --panel-port 0 \
    /sbin/newfs_apfs -C -v System /dev/disk0s1) || true
rm -rf "$S/fwprep-scratch"
magic=$(dd if="$S/disks/disk0s1" bs=1 skip=32 count=4 2> /dev/null)
if [ "$magic" != NXSB ]; then
    rm -f "$S/disks/disk0s1"
    echo "newfs_apfs did not format $S/disks/disk0s1"; exit 1
fi
du -sh "$S/ikernel-root" 2> /dev/null || true
echo "== done: $S/ikernel-root and $S/disks/disk0s1"
