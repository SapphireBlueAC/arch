#!/bin/bash

set -e

# --- VARIABLES ---
DISK="/dev/nvme0n1"
HOST="sapphireblue"
HOSTPASS="1234"    # Change this if you want
ROOTPASS="1234"    # Change this if you want

# --- PARTITIONS (Fixed for your Dual Boot) ---
EFI="${DISK}p4"
SWAP="${DISK}p5"
ROOT="${DISK}p6"

echo "==> Formatting partitions (Wiping p4, p5, p6)..."
# This prepares the empty partitions for use
mkfs.fat -F32 $EFI
mkswap $SWAP
mkfs.ext4 $ROOT

echo "==> Mounting filesystems..."
# Mount Root first
mount $ROOT /mnt

# Create EFI folder and mount
mkdir -p /mnt/boot/efi
mount $EFI /mnt/boot/efi

# Enable Swap
swapon $SWAP

echo "==> Installing base system..."
# Added 'os-prober' and 'ntfs-3g' for Windows detection
pacstrap /mnt base linux linux-firmware sof-firmware grub efibootmgr networkmanager base-devel nano os-prober ntfs-3g

echo "==> Generating fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo "==> Setting up chroot..."
arch-chroot /mnt /bin/bash << EOF

# Timezone and Clock
ln -sf /usr/share/zoneinfo/Asia/Kolkata /etc/localtime
hwclock --systohc

# Localization
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Network and Users
echo $HOST > /etc/hostname
echo root:$ROOTPASS | chpasswd

# Create user sapphireblue and give sudo rights
useradd -m -G wheel -s /bin/bash $HOST
echo $HOST:$HOSTPASS | chpasswd
echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers

# --- GRUB BOOTLOADER (Fixed for UEFI) ---
# 1. Enable OS Prober so it sees Windows
echo "GRUB_DISABLE_OS_PROBER=false" >> /etc/default/grub

# 2. Install GRUB for UEFI systems
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB

# 3. Generate Config
grub-mkconfig -o /boot/grub/grub.cfg

# Enable Internet on boot
systemctl enable NetworkManager

EOF

echo "==> Unmounting and done!"
umount -R /mnt
echo "Arch installation complete. Type 'reboot' to finish!"
