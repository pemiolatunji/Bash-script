#!/bin/bash

################################################################################
# Script: check_powermax_failed_disks.sh
# Description: Checks Dell EMC PowerMax 8500 storage array for failed disks
# Author: Generated for PowerMax monitoring
# Date: 2026-01-15
################################################################################

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ARRAY_ID="${POWERMAX_ARRAY_ID:-}"
LOG_FILE="/var/log/powermax_disk_check.log"
EMAIL_ALERT="${EMAIL_ALERT:-}"
SYMCLI_PATH="/opt/emc/SYMCLI/bin"

# Add SYMCLI to PATH if it exists
if [ -d "$SYMCLI_PATH" ]; then
    export PATH="$SYMCLI_PATH:$PATH"
fi

################################################################################
# Functions
################################################################################

# Print usage information
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Check Dell EMC PowerMax 8500 storage array for failed disks.

OPTIONS:
    -a, --array-id ARRAY_ID    Specify PowerMax array ID (e.g., 000123456789)
    -e, --email EMAIL          Send alert email to specified address
    -l, --log-file FILE        Specify custom log file path
    -v, --verbose              Enable verbose output
    -h, --help                 Display this help message

ENVIRONMENT VARIABLES:
    POWERMAX_ARRAY_ID          Default array ID if not specified with -a
    EMAIL_ALERT                Default email address for alerts

EXAMPLES:
    $0 -a 000123456789
    $0 -a 000123456789 -e admin@example.com
    POWERMAX_ARRAY_ID=000123456789 $0 -v

REQUIREMENTS:
    - Dell EMC SYMCLI tools must be installed
    - Proper credentials configured for array access
    - symdisk command must be available

EOF
    exit 0
}

# Log message to file and console
log_message() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# Check if required commands are available
check_requirements() {
    local missing_commands=()

    if ! command -v symdisk &> /dev/null; then
        missing_commands+=("symdisk")
    fi

    if ! command -v symcfg &> /dev/null; then
        missing_commands+=("symcfg")
    fi

    if [ ${#missing_commands[@]} -gt 0 ]; then
        echo -e "${RED}ERROR: Required commands not found: ${missing_commands[*]}${NC}"
        echo "Please install Dell EMC SYMCLI tools."
        echo "Download from: https://support.emc.com"
        exit 1
    fi
}

# Get list of available arrays
get_arrays() {
    symcfg list -output list_only 2>/dev/null
}

# Select array interactively if not specified
select_array() {
    if [ -z "$ARRAY_ID" ]; then
        echo -e "${YELLOW}No array ID specified. Discovering available arrays...${NC}"

        local arrays=$(get_arrays)

        if [ -z "$arrays" ]; then
            echo -e "${RED}ERROR: No PowerMax arrays discovered.${NC}"
            echo "Please check:"
            echo "  1. SYMCLI is properly installed"
            echo "  2. Network connectivity to the array"
            echo "  3. Array credentials are configured"
            exit 1
        fi

        echo -e "${BLUE}Available arrays:${NC}"
        echo "$arrays"

        if [ $(echo "$arrays" | wc -l) -eq 1 ]; then
            ARRAY_ID="$arrays"
            echo -e "${GREEN}Using array: $ARRAY_ID${NC}"
        else
            echo ""
            read -p "Enter array ID to check: " ARRAY_ID
        fi
    fi

    if [ -z "$ARRAY_ID" ]; then
        echo -e "${RED}ERROR: Array ID is required${NC}"
        usage
    fi
}

# Verify array connectivity
verify_array() {
    echo -e "${BLUE}Verifying connection to array $ARRAY_ID...${NC}"

    if ! symcfg -sid "$ARRAY_ID" list -v &>/dev/null; then
        echo -e "${RED}ERROR: Cannot connect to array $ARRAY_ID${NC}"
        echo "Please verify:"
        echo "  1. Array ID is correct"
        echo "  2. Network connectivity"
        echo "  3. SYMAPI server is running"
        exit 1
    fi

    echo -e "${GREEN}Successfully connected to array $ARRAY_ID${NC}"
}

# Check for failed disks
check_failed_disks() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Checking for failed disks on array $ARRAY_ID${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""

    # Get failed disk information
    local failed_output=$(symdisk -sid "$ARRAY_ID" list -failed 2>&1)
    local exit_code=$?

    if [ $exit_code -ne 0 ]; then
        echo -e "${RED}ERROR: Failed to query disk status${NC}"
        echo "$failed_output"
        log_message "ERROR" "Failed to query disk status for array $ARRAY_ID"
        return 1
    fi

    # Check if there are any failed disks
    local failed_count=$(echo "$failed_output" | grep -c "^[0-9]" || true)

    if [ "$failed_count" -eq 0 ] || echo "$failed_output" | grep -q "No disks selected"; then
        echo -e "${GREEN}✓ No failed disks found${NC}"
        log_message "INFO" "No failed disks on array $ARRAY_ID"
        return 0
    else
        echo -e "${RED}✗ ALERT: Found $failed_count failed disk(s)${NC}"
        echo ""
        echo "$failed_output"
        echo ""
        log_message "CRITICAL" "Found $failed_count failed disk(s) on array $ARRAY_ID"

        # Get detailed information for each failed disk
        echo -e "${BLUE}Detailed disk information:${NC}"
        echo "$failed_output" | grep "^[0-9]" | awk '{print $1}' | while read disk_id; do
            echo ""
            echo -e "${YELLOW}Disk ID: $disk_id${NC}"
            symdisk -sid "$ARRAY_ID" show "$disk_id" 2>/dev/null || echo "Unable to get details"
            echo "---"
        done

        return 2
    fi
}

# Check disk health summary
check_disk_summary() {
    echo ""
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Disk Health Summary${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""

    symdisk -sid "$ARRAY_ID" list -summary 2>/dev/null || echo "Summary not available"
}

# Send email alert
send_email_alert() {
    local subject="$1"
    local body="$2"

    if [ -n "$EMAIL_ALERT" ]; then
        if command -v mail &> /dev/null; then
            echo "$body" | mail -s "$subject" "$EMAIL_ALERT"
            log_message "INFO" "Email alert sent to $EMAIL_ALERT"
        elif command -v sendmail &> /dev/null; then
            echo -e "Subject: $subject\n\n$body" | sendmail "$EMAIL_ALERT"
            log_message "INFO" "Email alert sent to $EMAIL_ALERT"
        else
            log_message "WARNING" "Email requested but no mail command available"
        fi
    fi
}

################################################################################
# Main Script
################################################################################

main() {
    local verbose=0

    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -a|--array-id)
                ARRAY_ID="$2"
                shift 2
                ;;
            -e|--email)
                EMAIL_ALERT="$2"
                shift 2
                ;;
            -l|--log-file)
                LOG_FILE="$2"
                shift 2
                ;;
            -v|--verbose)
                verbose=1
                shift
                ;;
            -h|--help)
                usage
                ;;
            *)
                echo -e "${RED}Unknown option: $1${NC}"
                usage
                ;;
        esac
    done

    # Print header
    echo -e "${BLUE}╔════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  PowerMax 8500 Failed Disk Check Utility      ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════╝${NC}"
    echo ""

    # Check requirements
    check_requirements

    # Select and verify array
    select_array
    verify_array

    # Check for failed disks
    check_failed_disks
    local disk_check_result=$?

    # Show disk summary if verbose
    if [ $verbose -eq 1 ]; then
        check_disk_summary
    fi

    # Send email alert if failures found
    if [ $disk_check_result -eq 2 ]; then
        local alert_body="ALERT: Failed disks detected on PowerMax array $ARRAY_ID

Time: $(date)
Array: $ARRAY_ID

Please check the array immediately and review the log file at: $LOG_FILE

Run this command for details:
symdisk -sid $ARRAY_ID list -failed
"
        send_email_alert "CRITICAL: PowerMax Failed Disk Alert - $ARRAY_ID" "$alert_body"
    fi

    echo ""
    echo -e "${BLUE}Check completed at $(date)${NC}"

    exit $disk_check_result
}

# Run main function
main "$@"
