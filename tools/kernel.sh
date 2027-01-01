#!/bin/sh
# Run from the Bloody Linux source root. An existing, verified tarball allows a local build.
set -eu

version=6.18.62
base=https://cdn.kernel.org/pub/linux/kernel/v6.x
# linux-6.18.62.tar.xz in https://cdn.kernel.org/pub/linux/kernel/v6.x/sha256sums.asc
digest=490a7aedf1b355c565d3a6c05333ccccb5da82064eca46b590448a7099d7d651
archive=linux-$version.tar.xz
src=$PWD/build/linux-$version
out=$PWD/build/kernel-$version
fragment=$PWD/tools/kernel.config
jobs=${JOBS:-4}

case "$jobs" in
    ''|0*|*[!0-9]*) echo "JOBS must be a positive integer." >&2; exit 2 ;;
esac
case "$PWD" in
    *[[:space:]]*) echo "Linux Kbuild needs a directory without spaces." >&2; exit 2 ;;
esac
test -r "$fragment"
mkdir -p "$out"
stage=$(mktemp -d "$PWD/build/.kernel.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM

# An offline build can start with the pinned tarball in build/.
tarball=$PWD/build/$archive
if [ ! -f "$tarball" ]; then
    curl -fSL --retry 3 --proto '=https' -o "$stage/$archive" "$base/$archive"
    tarball=$stage/$archive
fi
printf '%s  %s\n' "$digest" "$tarball" | sha256sum --check -
if [ "$tarball" = "$stage/$archive" ]; then
    mv "$tarball" "build/$archive"
fi
if [ ! -d "$src" ]; then
    tar -xJf "build/$archive" -C "$stage"
    mv "$stage/linux-$version" "$src"
fi

# Keep the kernel tree clean. Discard local Kconfig overrides on each build.
unset KCONFIG_CONFIG KCONFIG_ALLCONFIG
kmake() {
    make -C "$src" O="$out" ARCH=x86_64 "$@"
}
kmake tinyconfig
sh "$src/scripts/kconfig/merge_config.sh" -m -Q -O "$out" "$out/.config" "$fragment"
kmake olddefconfig

# Kconfig silently drops selections with missing dependencies. Catch that
# before compiling, including changes to the initramfs or module settings.
while IFS= read -r setting; do
    case "$setting" in
        CONFIG_*=*|'# CONFIG_'*' is not set') ;;
        *) continue ;;
    esac
    if ! grep -Fxq -- "$setting" "$out/.config"; then
        echo "Kernel configuration did not retain $setting" >&2
        exit 1
    fi
done < "$fragment"

kmake -j"$jobs" bzImage
cp "$out/arch/x86/boot/bzImage" "$stage/bzImage"
mv -f "$stage/bzImage" build/bzImage
