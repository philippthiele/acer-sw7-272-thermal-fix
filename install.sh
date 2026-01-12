#!/bin/bash
#
# Install script for Acer Aspire Switch 12S thermal fix
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}Acer Aspire Switch 12S (SW7-272) Thermal Fix Installer${NC}"
echo "========================================================"
echo

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Error: This script must be run as root (use sudo)${NC}"
    exit 1
fi

# Get the directory where the script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Verify we're on the right hardware (optional check)
if [ -f /sys/class/dmi/id/product_name ]; then
    PRODUCT=$(cat /sys/class/dmi/id/product_name)
    if [[ "$PRODUCT" != *"SW7-272"* ]]; then
        echo -e "${YELLOW}Warning: This fix is designed for Acer Aspire Switch 12S (SW7-272)${NC}"
        echo -e "${YELLOW}Detected device: $PRODUCT${NC}"
        read -p "Continue anyway? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
fi

echo "Step 1: Adding kernel boot parameter..."
if grep -q "thermal.act=-1" /etc/default/grub; then
    echo "  - Kernel parameter already present, skipping"
else
    # Backup original grub config
    cp /etc/default/grub /etc/default/grub.backup

    # Add thermal.act=-1 to kernel parameters
    sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="\([^"]*\)"/GRUB_CMDLINE_LINUX_DEFAULT="\1 thermal.act=-1"/' /etc/default/grub

    # Update GRUB
    if command -v update-grub &> /dev/null; then
        update-grub
    elif command -v grub2-mkconfig &> /dev/null; then
        grub2-mkconfig -o /boot/grub2/grub.cfg
    elif command -v grub-mkconfig &> /dev/null; then
        grub-mkconfig -o /boot/grub/grub.cfg
    else
        echo -e "${RED}Error: Could not find grub update command${NC}"
        exit 1
    fi
    echo -e "  - ${GREEN}Done${NC}"
fi

echo "Step 2: Installing thermald configuration..."
if [ ! -d /etc/thermald ]; then
    mkdir -p /etc/thermald
fi
cp "$SCRIPT_DIR/thermal-conf.xml" /etc/thermald/thermal-conf.xml
echo -e "  - ${GREEN}Done${NC}"

echo "Step 3: Installing systemd override..."
mkdir -p /etc/systemd/system/thermald.service.d
cp "$SCRIPT_DIR/thermald-override.conf" /etc/systemd/system/thermald.service.d/override.conf
echo -e "  - ${GREEN}Done${NC}"

echo "Step 4: Reloading systemd and restarting thermald..."
systemctl daemon-reload
systemctl restart thermald
echo -e "  - ${GREEN}Done${NC}"

echo
echo -e "${GREEN}Installation complete!${NC}"
echo
echo "Please reboot your system to apply the kernel parameter:"
echo "  sudo reboot"
echo
echo "After reboot, verify the fix with:"
echo "  cat /proc/cmdline | grep thermal.act"
echo "  systemctl status thermald"
