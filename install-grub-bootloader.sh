#!/bin/bash

set -e

mapfile -t PARTITIONS < <(
    lsblk -lpno NAME,SIZE,TYPE | awk '$3=="part"'
)

echo
echo "Select Root Partition:"
select ROOT_ENTRY in "${PARTITIONS[@]}"; do
    [ -n "$ROOT_ENTRY" ] && break
done

ROOT_PART=$(echo "$ROOT_ENTRY" | awk '{print $1}')

echo
echo "Select EFI Partition:"
select EFI_ENTRY in "${PARTITIONS[@]}"; do
    [ -n "$EFI_ENTRY" ] && break
done

EFI_PART=$(echo "$EFI_ENTRY" | awk '{print $1}')

echo
echo "Mounting partitions..."

mount "$ROOT_PART" /mnt

mkdir -p /mnt/boot/efi
mount "$EFI_PART" /mnt/boot/efi

echo
echo "Installing GRUB packages..."

arch-chroot /mnt pacman -Sy --noconfirm grub efibootmgr os-prober

echo
echo "Installing GRUB..."

arch-chroot /mnt grub-install \
    --target=x86_64-efi \
    --efi-directory=/boot/efi \
    --bootloader-id=GRUB

echo
echo "Generating GRUB config..."

arch-chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg

echo
echo "GRUB installation completed successfully."

echo
read -rp "Unmount and reboot now? (y/n): " CHOICE

if [[ "$CHOICE" =~ ^[Yy]$ ]]; then
    umount -R /mnt
    reboot
fi
