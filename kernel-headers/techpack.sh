#!/bin/sh
# Install the techpack modules' UAPI headers next to the kernel's own, keeping
# each path below include/uapi/. Headers the kernel already provides win.
# Usage: techpack.sh <kernel source> <techpack root> <headers_install O= dir>
set -e
ksrc=$1
modsrc=$2
out=$(cd "$3" && pwd)
top=$(cd "$(dirname "$0")/../../../.." && pwd)

# This kernel's copy also defines struct sched_param, which clashes with
# bionic's sched.h. Use bionic's own version of the header.
cp "$top/bionic/libc/kernel/uapi/linux/sched/types.h" "$out/usr/include/linux/sched/types.h"

cd "$out"
find "$modsrc" -path '*/include/uapi/*' -name '*.h' | LC_ALL=C sort | while read -r src; do
    dst="$out/usr/include/${src##*/include/uapi/}"
    [ -e "$dst" ] && continue
    mkdir -p "${dst%/*}"
    sh "$ksrc/scripts/headers_install.sh" "$src" "$dst"
done
