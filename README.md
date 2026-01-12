# Acer Aspire Switch 12S (SW7-272) Thermal Fix for Linux

This repository contains a fix for random shutdowns that occur shortly after booting Linux on the Acer Aspire Switch 12S (model SW7-272).

## The Problem

The Acer Aspire Switch 12S has broken ACPI thermal zones in its firmware. Specifically, thermal zones GEN2, GEN3, and GEN4 report bogus critical trip points of 0.05°C (50 millidegrees) and cannot actually read temperature values.

During early boot, the thermal daemon (thermald) detects these zones and may trigger "critical temp reached" events, causing the system to shut down unexpectedly. This happens intermittently because sometimes the kernel disables these broken zones quickly enough, and sometimes it doesn't.

## Symptoms

- System randomly shuts off a few seconds after reaching the desktop
- Shutdowns only happen at boot; once the system stays on, it works fine
- `journalctl -b -1 | grep thermald` shows "critical temp reached" messages
- `/sys/class/thermal/thermal_zone*/type` shows GEN2, GEN3, GEN4 zones with trip points of 50 millidegrees

## The Fix

This fix has three components:

1. **Kernel boot parameter** (`thermal.act=-1`): Disables ACPI thermal actions so the kernel won't shut down based on bogus trip points

2. **Custom thermald configuration**: Configures thermald to only monitor working thermal zones (x86_pkg_temp, B0D4, pch_skylake) and ignore the broken ones

3. **Systemd service override**: Forces thermald to use the custom configuration instead of auto-generating one

## Installation

### Automatic Installation

```bash
git clone https://github.com/YOUR_USERNAME/acer-sw7-272-thermal-fix.git
cd acer-sw7-272-thermal-fix
sudo ./install.sh
```

Then reboot your system.

### Manual Installation

1. **Add kernel parameter**

   Edit `/etc/default/grub` and add `thermal.act=-1` to `GRUB_CMDLINE_LINUX_DEFAULT`:

   ```bash
   GRUB_CMDLINE_LINUX_DEFAULT="quiet splash thermal.act=-1"
   ```

   Then update GRUB:

   ```bash
   sudo update-grub
   ```

2. **Install thermald configuration**

   ```bash
   sudo cp thermal-conf.xml /etc/thermald/thermal-conf.xml
   ```

3. **Install systemd override**

   ```bash
   sudo mkdir -p /etc/systemd/system/thermald.service.d
   sudo cp thermald-override.conf /etc/systemd/system/thermald.service.d/override.conf
   sudo systemctl daemon-reload
   sudo systemctl restart thermald
   ```

4. **Reboot**

   ```bash
   sudo reboot
   ```

## Verification

After rebooting, verify the fix is working:

```bash
# Check kernel parameter is active
cat /proc/cmdline | grep thermal.act

# Check thermald is using custom config
systemctl status thermald | grep "config-file"

# Check for critical temp warnings (should be none)
journalctl -u thermald -b | grep -i critical
```

## Compatibility

- **Device**: Acer Aspire Switch 12S (SW7-272)
- **CPU**: Intel Core m5-6Y54 (Skylake)
- **Tested on**: Linux Mint 22, Ubuntu 24.04, kernel 6.x
- **Should work on**: Any Linux distribution with thermald and systemd

This fix is specific to the Acer Aspire Switch 12S hardware. Other devices will have different thermal zone configurations and may not need this fix.

## Uninstallation

```bash
sudo ./uninstall.sh
```

Or manually:

```bash
# Remove thermald override
sudo rm /etc/systemd/system/thermald.service.d/override.conf
sudo systemctl daemon-reload
sudo systemctl restart thermald

# Remove custom thermald config
sudo rm /etc/thermald/thermal-conf.xml

# Edit /etc/default/grub and remove thermal.act=-1
sudo update-grub
sudo reboot
```

## Technical Details

### Broken Thermal Zones

```
thermal_zone3 (GEN2): trip_point_3_temp = 50 (0.05°C), cannot read temperature
thermal_zone4 (GEN3): trip_point_3_temp = 50 (0.05°C), cannot read temperature
thermal_zone5 (GEN4): trip_point_3_temp = 50 (0.05°C), cannot read temperature
```

### Working Thermal Zones

```
thermal_zone0 (x86_pkg_temp): CPU package temperature
thermal_zone1 (B0D4): Intel DPTF sensor
thermal_zone2 (pch_skylake): PCH temperature
```

## License

MIT License - feel free to use, modify, and distribute.

## Contributing

If you have improvements or have tested this on other Linux distributions, please open an issue or pull request.
