# Jádro fairydust: monitor přes USB-C (experimentální)

Běžné jádro Asahi neumí na M1 Pro obraz přes USB-C (DisplayPort alt mode), jen HDMI port. Větev `fairydust`
jádra Asahi ho umí, ale **jen na portu „USB-C Left Front“** (vlevo, blíž k trackpadu), a monitor musí být
zapojený už při startu.

Sestaveno 29.11.2026 z `fairydust` (commit v `fairydust-commit`, `7.3.4`) s konfigurací běžného jádra
`7.3.4-401.asahi.fc45` a navíc `TYPEC_DP_ALTMODE`, `TYPEC_TBT_ALTMODE` a `DRM_APPLE` jako moduly
(`config-7.3.4-fairydust`).

## Sestavení a instalace

```bash
sudo dnf install -y gcc make bc bison flex dwarves clang llvm lld openssl openssl-devel elfutils-libelf-devel \
    rust rust-src rust-std-static bindgen-cli perl
git clone --branch fairydust --single-branch --filter=blob:none https://github.com/AsahiLinux/linux.git ~/linux-fairydust
cd ~/linux-fairydust && git checkout "$(cat <repo>/fedora-nightdrive/kernel-fairydust/fairydust-commit)"
cp <repo>/fedora-nightdrive/kernel-fairydust/config-7.3.4-fairydust .config && make olddefconfig
make -j"$(nproc)"                      # ~1 h na M1 Pro
pkexec bash <repo>/fedora-nightdrive/kernel-fairydust/install.sh
```

`install.sh` nainstaluje jádro vedle běžného, přepne `/boot/dtb` (m1n1 bere jeden strom zařízení pro všechna jádra)
na fairydust a výchozím nechá běžné jádro. GRUB ukáže menu na 5 s: fairydust se vybírá ručně.

## Když se něco pokazí

- Fairydust nenaběhne: dlouze podržet vypínač, zapnout, v GRUBu nechat běžné jádro.
- Návrat úplně: z běžného jádra `pkexec bash rollback.sh` (vrátí strom zařízení, smaže fairydust jádro).
