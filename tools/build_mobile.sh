#!/usr/bin/env bash
# The renderer uses Godot for memory and needs no Android runtime libraries.
# Build with Godot 4.7.2, clang 19 and lld. No SDK or external headers needed.
set -euo pipefail
cd "$(dirname "$0")/.."
dest=$(mktemp -d)
(cd "$dest" && godot --headless --dump-gdextension-interface)
flags=(-shared -std=c11 -O3 -fno-math-errno -ffreestanding -fPIC -fvisibility=hidden -fno-strict-aliasing
       -fno-stack-protector -nostdlib -Wl,-z,defs,-z,max-page-size=16384,-z,relro,-z,now,-z,noexecstack
       -fuse-ld=lld -I"$dest" -Wall -Wextra -Werror)
for arch in arm64 x86_64; do
    target=aarch64-linux-android24
    if [[ $arch == x86_64 ]]; then target=x86_64-linux-gnu; fi
    lib=libstarfall.$arch.so
    "${CLANG:-clang}" --target="$target" "${flags[@]}" -Wl,-soname,"$lib" -o "native/$lib" tools/print.c
done
