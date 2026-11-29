#!/bin/bash
# Installs the built fairydust kernel next to the stock one. Run as root (pkexec).
set -euo pipefail
src=${1:-$HOME/linux-fairydust}
cd "$src"
KVER=$(make -s kernelrelease)
STOCK=$(readlink -f /boot/dtb | sed 's#.*/dtb-##')
default=$(grubby --default-kernel)
echo "==> $KVER (stock: $STOCK, default: $default)"

make INSTALL_MOD_STRIP=1 modules_install
make dtbs_install INSTALL_DTBS_PATH="/boot/dtb-$KVER"
make install   # installkernel: vmlinuz, initramfs, BLS entry
# make install leaves the entry without the stock kernel's extra args: no show_notch = screen cut below the notch
grubby --update-kernel="/boot/vmlinuz-$KVER" --args="appledrm.show_notch=1 rhgb quiet vt.global_cursor_default=0"

# m1n1 loads one device tree set for every kernel: use fairydust's (DP on USB-C Left Front)
echo "$STOCK" > /boot/dtb.stock-kernel
ln -sfn "dtb-$KVER" /boot/dtb
update-m1n1

# keep the stock kernel as default; fairydust picked by hand in the menu
grubby --set-default "$default"
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/; s/^GRUB_TIMEOUT_STYLE=.*/GRUB_TIMEOUT_STYLE=menu/' /etc/default/grub
grep -q '^GRUB_TIMEOUT_STYLE=' /etc/default/grub || echo 'GRUB_TIMEOUT_STYLE=menu' >> /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1

echo typec_displayport > /etc/modules-load.d/fairydust-typec.conf
echo "==> done"; grubby --info=ALL | grep -E '^(title|kernel)='; grubby --default-kernel
