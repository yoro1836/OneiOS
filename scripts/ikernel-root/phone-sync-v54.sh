#!/system/bin/sh
# `oneios-tool phone ikernel sync-v54` run on the phone itself (Termux, rooted), with no PC: the iPhone18,2 (V54AP)
# registry, identity, preferences and launchd jobs written into /data/local/tmp/oneios/ikernel-root. Run it after
# phone-install-root.sh, with iOS stopped. Extra options go to sync-v54 (oneios-tool phone ikernel sync-v54 --help).
#
#   sh phone-sync-v54.sh
set -eu
H=$(cd "$(dirname "$0")" && pwd)
export ADB="$H/adb-local.sh" ANDROID_SERIAL=local
export ONEIOS_IKERNEL_MODELS="${ONEIOS_IKERNEL_MODELS:-SM-S921,SM-S926,SM-S928}"
exec "$H/oneios-tool" phone ikernel sync-v54 "$@"
