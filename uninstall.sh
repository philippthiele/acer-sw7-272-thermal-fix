#!/bin/bash
#
# Uninstall script for Acer Aspire Switch 12S thermal fix
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Acer Aspire Switch 12S (SW7-272) Thermal Fix Uninstaller${NC}"
echo "=========================================================="
echo

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Error: This script must be run as root (use sudo)${NC}"
    exit 1
fi

echo "Step 1: Removing systemd override..."
if [ -f /etc/systemd/system/thermald.service.d/override.conf ]; then
    rm /etc/systemd/system/thermald.service.d/override.conf
    rmdir --ignore-fail-on-non-empty /etc/systemd/system/thermald.service.d 2>/dev/null || true
    echo -e "  - ${GREEN}Done${NC}"
else
    echo "  - Not found, skipping"
fi

echo "Step 2: Removing thermald configuration..."
if [ -f /etc/thermald/thermal-conf.xml ]; then
    rm /etc/thermald/thermal-conf.xml
    echo -e "  - ${GREEN}Done${NC}"
else
    echo "  - Not found, skipping"
fi

echo "Step 3: Removing kernel boot parameter..."
if grep -q "thermal.act=-1" /etc/default/grub; then
    # Remove thermal.act=-1 from kernel parameters
    sed -i 's/ thermal.act=-1//g' /etc/default/grub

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
else
    echo "  - Kernel parameter not found, skipping"
fi

echo "Step 4: Reloading systemd and restarting thermald..."
systemctl daemon-reload
systemctl restart thermald
echo -e "  - ${GREEN}Done${NC}"

echo
echo -e "${GREEN}Uninstallation complete!${NC}"
echo
echo -e "${YELLOW}Warning: The random shutdown issue may return after reboot.${NC}"
echo
echo "Please reboot your system to apply changes:"
echo "  sudo reboot"
