#!/system/bin/sh
# An `adb` for oneios-tool's `phone` commands run ON the phone itself (Termux, rooted): ADB=this script. Each
# `adb shell` command runs here through su (as root, so it reaches /data/local/tmp like adb's shell user and more);
# push and pull copy through su. Only what oneios-phone uses: devices, shell, exec-out, push, pull.
if [ "${1:-}" = devices ]; then
    printf 'List of devices attached\nlocal\tdevice\n'
    exit 0
fi
[ "${1:-}" != -s ] || shift 2
cmd=${1:-}
[ $# -eq 0 ] || shift
tmp=${TMPDIR:-/data/data/com.termux/files/usr/tmp}
case "$cmd" in
    shell | exec-out)
        t=$(mktemp "$tmp/adb-local.XXXXXX")
        printf '%s\n' "$*" > "$t"
        chmod 644 "$t"
        su -c "sh $t"
        rc=$?
        rm -f "$t"
        exit $rc
        ;;
    push) su -c "cp '$1' '$2' && chmod 644 '$2'" ;;
    pull) su -c "cat '$1'" > "$2" ;;
    *)
        echo "adb-local: '$cmd' is not done on the phone itself" >&2
        exit 1
        ;;
esac
