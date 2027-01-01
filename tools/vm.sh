#!/bin/sh
set -eu
mode=$1
kernel=$2
image=$3
disk=$4
vm=${QEMU:-qemu-system-x86_64}
command -v "$vm" >/dev/null 2>&1 || {
    echo 'Install QEMU with x86 system emulation, then run sh start.sh again.' >&2
    exit 1
}
set -- -machine pc -cpu max -m 256M -display none -nic none -monitor none \
    -chardev stdio,id=console,signal=off -serial chardev:console
args='console=ttyS0 quiet panic=1 rdinit=/init -- bloody-linux-boot'
case "$mode" in
    live)
        exec "$vm" "$@" -drive "file=$disk,format=raw,if=ide,snapshot=on" -boot c
        ;;
    direct)
        exec "$vm" "$@" -kernel "$kernel" -initrd "$image" -append "$args"
        ;;
    saved)
        umask 077
        state=./bloody-linux-data.img
        if [ ! -e "$state" ] && [ ! -L "$state" ]; then
            temp=$(mktemp ./bloody-linux-data.XXXXXXXX)
            trap 'rm -f "$temp"' EXIT
            gzip -dc boot/empty.img.gz > "$temp"
            ln "$temp" "$state"
            rm -f "$temp"
            trap - EXIT
        fi
        if [ ! -f "$state" ] || [ -L "$state" ] ||
           [ "$(wc -c < "$state" | tr -d ' ')" != 8388608 ] ||
           [ "$(dd if="$state" bs=1 skip=1144 count=12 2>/dev/null)" != BLOODY_STATE ]; then
            echo 'Unrecognised bloody-linux-data.img. Leaving it alone. Try sh start.sh live.' >&2
            exit 1
        fi
        exec "$vm" "$@" -kernel "$kernel" -initrd "$image" -append "$args saved" \
            -drive "if=virtio,format=raw,file=$state"
        ;;
    *) echo 'Use sh start.sh or sh start.sh live.' >&2; exit 2 ;;
esac
