#! /vendor/bin/sh
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Set up swap on zram. On stock, the ColorOS script init.oplus.nandswap.sh
# (product) does this through odm/etc/init.oplus.mm-sys.sh; the sizes, the
# algorithm and the priority are taken from there. Its hybridswap part, which
# swaps to a flash partition, is left out on purpose.
#

ZRAM=/sys/block/zram0

if [ ! -e ${ZRAM}/disksize ]; then
	echo "zram: no zram0, is oplus_bsp_hybridswap_zram loaded?"
	exit 1
fi
if grep -q zram0 /proc/swaps; then
	exit 0
fi

while read -r key value unit; do
	if [ "${key}" = "MemTotal:" ]; then
		mem_total_kb=${value}
		break
	fi
done < /proc/meminfo

size_mb=12288
if [ "${mem_total_kb}" -le 8388608 ]; then
	size_mb=7680
fi

echo lz4 > ${ZRAM}/comp_algorithm
echo "${size_mb}M" > ${ZRAM}/disksize
mkswap /dev/block/zram0 && swapon /dev/block/zram0 -p 32758
