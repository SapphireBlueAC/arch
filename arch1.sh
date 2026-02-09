#!/bin/bash

set -e

# --- VARIABLES ---
DISK="/dev/nvme0n1"
HOSTNAME="sapphireblue"
USERNAME="sapphireblue" # Setup user same as hostname per your previous script
USERPASS="1234"         # Change this!
ROOTPASS="1234"         # Change this!

# --- PARTITIONS (Based on your GParted Screenshot) ---
# NEW Arch Partition (Likely p1 since you deleted the start of the drive)
# CHECK THIS with 'lsblk' before running!
ROOT="${DISK}p1"  

# EXISTING Kali Partitions (DO NOT CHANGE THESE)
EFI="${DISK}p5"   # Existing EFI (Do not format!)
SWAP="${DISK}p7"  # Existing Swap (Do not format!)

echo "==> SAFETY CHECK: Installing Arch to $ROOT using EFI at $EFI"
echo "==> WARNING: This will FORMAT $ROOT but preserve $EFI (Kali Boot)"
echo "Press Ctrl+C to cancel within 5 seconds..."
sleep 5

echo "==> Formatting Arch Root only..."
# ONLY format the new Arch partition. 
# NEVER format the EFI (p5) or you lose Kali's bootloader.
mkfs.ext4 $ROOT

echo "==> Mounting filesystems..."
# 1. Mount Arch Root
mount $ROOT /mnt

# 2. Mount EFI Partition
# We use /boot because it's standard and easier for os-prober in some setups,
# but /boot/efi is also fine. Let's stick to /boot/efi to match your Grub command.
mkdir -p /mnt/boot/efi
mount $EFI /mnt/boot/efi

# 3. Enable Swap (Do not mkswap, just enable existing Kali swap)
swapon $SWAP

echo "==> Installing base system..."
# Added 'os-prober' to find Kali
# Added 'intel-ucode' since you have an 11th Gen Intel CPU (Dell G15)
pacstrap /mnt base linux linux-firmware intel-ucode grub efibootmgr networkmanager base-devel nano os-prober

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
# Allow wheel group sudo access (uncommenting the line)
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

# --- GRUB BOOTLOADER ---
# 1. Enable OS Prober so it sees KALI LINUX
# We append this setting to the config file
echo "GRUB_DISABLE_OS_PROBER=false" >> /etc/default/grub

# 2. Install GRUB
# We use --bootloader-id=Arch so it doesn't conflict with "kali" folder in EFI
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch

# 3. Generate Config
# This should output "Found Kali GNU/Linux..."
grub-mkconfig -o /boot/grub/grub.cfg

# Enable Networking
systemctl enable NetworkManager

EOF

echo "==> Unmounting and done!"
umount -R /mnt
echo "Arch installation complete. Reboot and select 'Arch' in BIOS!"
