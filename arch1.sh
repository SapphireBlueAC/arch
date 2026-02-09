#!/bin/bash

set -e

# --- VARIABLES ---
DISK="/dev/nvme0n1"
HOSTNAME="kabira"
USERNAME="kartik"
USERPASS="Kar98"
ROOTPASS="Kar98"

# --- PARTITIONS ---
# ⚠️ CHECK THIS WITH 'lsblk' FIRST!
# Assuming p1 because you deleted the start of the drive.
ROOT="${DISK}p1"  

# EXISTING Kali Partitions (DO NOT CHANGE)
EFI="${DISK}p5"   # Kali's EFI
SWAP="${DISK}p7"  # Kali's Swap

echo "==> SAFETY CHECK: Installing Arch to $ROOT using EFI at $EFI"
echo "==> WARNING: This will FORMAT $ROOT but preserve $EFI (Kali Boot)"
echo "Press Ctrl+C to cancel within 5 seconds..."
sleep 5

echo "==> Formatting Arch Root only..."
mkfs.ext4 $ROOT

echo "==> Mounting filesystems..."
mount $ROOT /mnt
mkdir -p /mnt/boot/efi
mount $EFI /mnt/boot/efi
swapon $SWAP

echo "==> Installing base system..."
# CHANGED: 'amd-ucode' for Ryzen 5500U
# ADDED: 'mesa' for AMD Graphics support
pacstrap /mnt base linux linux-firmware amd-ucode mesa grub efibootmgr networkmanager base-devel nano os-prober

echo "==> Generating fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo "==> Setting up chroot..."
arch-chroot /mnt /bin/bash << EOF

# Timezone
ln -sf /usr/share/zoneinfo/Asia/Kolkata /etc/localtime
hwclock --systohc

# Localization
echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Network and Users
echo $HOSTNAME > /etc/hostname
echo root:$ROOTPASS | chpasswd

# Create user
useradd -m -G wheel -s /bin/bash $USERNAME
echo $USERNAME:$USERPASS | chpasswd
# Allow wheel group sudo access
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# --- GRUB BOOTLOADER ---
# 1. Enable OS Prober so it sees KALI LINUX
echo "GRUB_DISABLE_OS_PROBER=false" >> /etc/default/grub

# 2. Install GRUB
# Using ID 'Arch' to keep it separate from Kali
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch

# 3. Generate Config
grub-mkconfig -o /boot/grub/grub.cfg

# Enable Networking
systemctl enable NetworkManager

EOF

echo "==> Unmounting and done!"
umount -R /mnt
echo "Arch installation complete. Reboot and select 'Arch' in BIOS!"
