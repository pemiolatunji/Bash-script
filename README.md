# PowerMax Storage Monitoring Scripts

Automated scripts to reduce manual effort in monitoring Dell EMC PowerMax storage arrays.

## Scripts

### check_powermax_failed_disks.sh

A comprehensive bash script to check Dell EMC PowerMax 8500 storage arrays for failed disks.

#### Features

- **Automatic Discovery**: Discovers available PowerMax arrays automatically
- **Failed Disk Detection**: Identifies and reports any failed disks in the array
- **Detailed Reporting**: Provides detailed information about failed disks
- **Email Alerts**: Sends email notifications when failures are detected
- **Logging**: Maintains logs of all check operations
- **Color-Coded Output**: Easy-to-read console output with status indicators
- **Flexible Configuration**: Support for command-line arguments and environment variables

#### Requirements

- Dell EMC SYMCLI tools installed
- Proper credentials configured for PowerMax array access
- Bash 4.0 or higher
- Optional: `mail` or `sendmail` for email alerts

#### Installation

1. Clone this repository:
   ```bash
   git clone <repository-url>
   cd Bash-script
   ```

2. Ensure the script is executable:
   ```bash
   chmod +x check_powermax_failed_disks.sh
   ```

3. Install Dell EMC SYMCLI tools if not already installed:
   - Download from [Dell EMC Support](https://support.emc.com)
   - Follow Dell's installation guide for your platform

#### Usage

**Basic usage with array ID:**
```bash
./check_powermax_failed_disks.sh -a 000123456789
```

**With email alerts:**
```bash
./check_powermax_failed_disks.sh -a 000123456789 -e admin@example.com
```

**Verbose output:**
```bash
./check_powermax_failed_disks.sh -a 000123456789 -v
```

**Using environment variables:**
```bash
export POWERMAX_ARRAY_ID=000123456789
export EMAIL_ALERT=admin@example.com
./check_powermax_failed_disks.sh
```

**Custom log file:**
```bash
./check_powermax_failed_disks.sh -a 000123456789 -l /custom/path/powermax.log
```

#### Command-Line Options

| Option | Description |
|--------|-------------|
| `-a, --array-id ARRAY_ID` | Specify PowerMax array ID (e.g., 000123456789) |
| `-e, --email EMAIL` | Send alert email to specified address |
| `-l, --log-file FILE` | Specify custom log file path |
| `-v, --verbose` | Enable verbose output with disk summary |
| `-h, --help` | Display help message |

#### Environment Variables

- `POWERMAX_ARRAY_ID`: Default array ID if not specified with `-a`
- `EMAIL_ALERT`: Default email address for alerts

#### Exit Codes

- `0`: Success - No failed disks found
- `1`: Error - Script execution failed (connection issues, missing tools, etc.)
- `2`: Alert - Failed disks detected

#### Automated Monitoring

**Setup with cron for hourly checks:**
```bash
# Add to crontab (crontab -e)
0 * * * * /path/to/check_powermax_failed_disks.sh -a 000123456789 -e admin@example.com
```

**Setup with systemd timer:**

Create `/etc/systemd/system/powermax-check.service`:
```ini
[Unit]
Description=PowerMax Failed Disk Check

[Service]
Type=oneshot
ExecStart=/path/to/check_powermax_failed_disks.sh -a 000123456789 -e admin@example.com
```

Create `/etc/systemd/system/powermax-check.timer`:
```ini
[Unit]
Description=PowerMax Failed Disk Check Timer

[Timer]
OnCalendar=hourly
Persistent=true

[Install]
WantedBy=timers.target
```

Enable the timer:
```bash
sudo systemctl enable powermax-check.timer
sudo systemctl start powermax-check.timer
```

#### Output Example

```
╔════════════════════════════════════════════════╗
║  PowerMax 8500 Failed Disk Check Utility      ║
╚════════════════════════════════════════════════╝

Using array: 000123456789
Successfully connected to array 000123456789

========================================
Checking for failed disks on array 000123456789
========================================

✓ No failed disks found

Check completed at 2026-01-15 10:30:00
```

#### Troubleshooting

**Issue: "symdisk command not found"**
- Install Dell EMC SYMCLI tools
- Verify SYMCLI is in your PATH: `export PATH="/opt/emc/SYMCLI/bin:$PATH"`

**Issue: "Cannot connect to array"**
- Verify array ID is correct
- Check network connectivity to the array
- Ensure SYMAPI server is running: `symcfg list`
- Verify credentials are properly configured

**Issue: "Permission denied"**
- Ensure script is executable: `chmod +x check_powermax_failed_disks.sh`
- Run with appropriate permissions for SYMCLI access

#### Logs

Default log location: `/var/log/powermax_disk_check.log`

Log entries include:
- Timestamp of each check
- Array ID checked
- Results (failed disks or clean status)
- Any errors encountered

#### Security Considerations

- Store array credentials securely
- Limit script execution to authorized personnel
- Protect log files containing sensitive information
- Use secure channels for email alerts

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## License

This project is provided as-is for monitoring Dell EMC PowerMax storage arrays.
