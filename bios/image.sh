#!/bin/sh
# Build a raw file for a QEMU PC guest. Never open a device for writing.
set -eu
fail() { printf '%s\n' "$*" >&2; exit 1; }
[ "$#" = 3 ] || fail "Usage: sh bios/image.sh bzImage bloody-linux.cpio.gz bloody-linux.img"
kernel=$1
initrd=$2
output=$3
[ -f "$kernel" ] && [ -f "$initrd" ] || fail "Expected kernel and initramfs files."
if [ -L "$output" ] || { [ -e "$output" ] && [ ! -f "$output" ]; } ||
    [ "$output" -ef "$kernel" ] || [ "$output" -ef "$initrd" ]; then
    fail "Choose a separate regular file for the output."
fi

# Inspect the Linux setup header. The fixed layout targets the x86-64
# bzImage 16-bit entry protocol, with its protected payload at 1 MiB.
field() {
    od --endian=little -An -tu"$2" -j "$1" -N "$2" -- "$kernel" | tr -d ' '
}
kernel_bytes=$(wc -c < "$kernel")
[ "$kernel_bytes" -ge 32768 ] &&
    [ "$(field 0x1fe 2)" = "$((0xaa55))" ] &&
    [ "$(field 0x202 4)" = "$((0x53726448))" ] &&
    [ "$(field 0x206 2)" -ge "$((0x20c))" ] &&
    [ "$(( $(field 0x211 1) & 1 ))" = 1 ] &&
    [ "$(( $(field 0x236 2) & 1 ))" = 1 ] &&
    [ "$(field 0x214 4)" = 1048576 ] || fail "Expected a Linux x86-64 bzImage (protocol 2.12 or newer)."
setup=$((1 + $(field 0x1f1 1)))
[ "$setup" -gt 1 ] && [ "$setup" -le 64 ] || fail "Invalid setup size."
payload=$((kernel_bytes - setup * 512))
[ "$payload" -ge "$(( $(field 0x1f4 4) * 16 - 15 ))" ] || fail "Truncated Linux image."
gzip -t -- "$initrd"
initrd_bytes=$(wc -c < "$initrd")
kernel_chunks=$(((payload + 32767) / 32768))
initrd_chunks=$(((initrd_bytes + 32767) / 32768))
initrd_addr=$((192 * 1024 * 1024))
[ "$kernel_chunks" -gt 0 ] && [ "$kernel_chunks" -le 4096 ] &&
    [ "$(( $(field 0x258 8) + $(field 0x260 4) ))" -le "$initrd_addr" ] ||
    fail "Kernel is too large for the 256 MiB guest."
[ "$initrd_chunks" -le 1024 ] &&
    [ "$((initrd_addr + initrd_bytes - 1))" -le "$(field 0x22c 4)" ] ||
    fail "The initramfs must fit at 192 MiB and be at most 32 MiB."

stage=$(mktemp -d -- "$(dirname -- "$output")/.bloody-linux-bios.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM
as --64 --defsym SETUP_SECTORS="$setup" --defsym KERNEL_CHUNKS="$kernel_chunks" \
    --defsym INITRD_CHUNKS="$initrd_chunks" --defsym INITRD_ADDR="$initrd_addr" \
    --defsym INITRD_BYTES="$initrd_bytes" -o "$stage/boot.o" bios/boot.S
ld -m elf_x86_64 -Ttext 0x7c00 --oformat binary -e _start -o "$stage/boot.bin" "$stage/boot.o"
[ "$(wc -c < "$stage/boot.bin")" = 512 ] || fail "Boot sector has the wrong size."
# Pad the protected payload and compressed initramfs independently so each
# BIOS transfer reads a full 32 KiB. Linux sees the original initramfs size.
disk=$stage/image
cat -- "$stage/boot.bin" "$kernel" > "$disk"
offset=$(((1 + setup) * 512 + kernel_chunks * 32768))
truncate -s "$offset" "$disk"
cat -- "$initrd" >> "$disk"
truncate -s "$((offset + initrd_chunks * 32768))" "$disk"
mv -fT -- "$disk" "$output"
