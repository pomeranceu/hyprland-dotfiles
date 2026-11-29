#!/bin/bash
# Návrat na původní jádro Asahi: vrátí strom zařízení (m1n1) a smaže fairydust jádro. Spouštět jako root (pkexec)
# z NORMÁLNÍHO jádra, ne z fairydust.
set -euo pipefail
KVER=${1:-7.3.4-fairydust+}
[[ $(uname -r) == "$KVER" ]] && { echo "Běží $KVER: nejdřív nastartuj normální jádro." >&2; exit 1; }
stock=$(cat /boot/dtb.stock-kernel 2>/dev/null || uname -r)
ln -sfn "dtb-$stock" /boot/dtb
update-m1n1
kernel-install remove "$KVER" 2>/dev/null || grubby --remove-kernel="/boot/vmlinuz-$KVER"
rm -rf "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" "/boot/System.map-$KVER" "/boot/config-$KVER" \
       "/boot/dtb-$KVER" "/lib/modules/$KVER" /etc/modules-load.d/fairydust-typec.conf /boot/dtb.stock-kernel
grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1
echo "Zpět na $stock."
