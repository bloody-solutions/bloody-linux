#!/bin/sh
set -eu
# Emit native, standalone ELF binaries. No loader or host library goes in the image.
src=$1
out=$2
set --
for f in "$src"/*.ll; do
    if [ -n "${LLVM_OBJECT:-}" ]; then
        "$LLVM_OBJECT" "$f" "$f.o"
    else
        "${CLANG:-clang}" -O2 -fPIC -c "$f" -o "$f.o"
    fi
    set -- "$@" "$f.o"
done
"${CC:-cc}" -static -Wl,--build-id=none -s -o "$out" "$@" -lm -pthread
