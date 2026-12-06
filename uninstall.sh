
#!/bin/bash

set -e

# ==========================================
# AWS LOGIN MONITOR UNINSTALLER
# ==========================================

SERVICE_NAME="login-monitor"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
INSTALL_DIR="/opt/login-monitor"

# Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "Please run this uninstaller using sudo."
    exit 1
fi

echo "========================================"
echo "       AWS LOGIN MONITOR UNINSTALLER"
echo "========================================"

echo
echo "This will remove:"
echo "- Login Monitor systemd service"
echo "- Automatic startup configuration"
echo "- Application files"
echo "- Python virtual environment"
echo "- Application configuration and API token"

echo
read -r -p "Are you sure you want to uninstall? (y/n): " CONFIRM

if [[ ! "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "Uninstallation cancelled."
    exit 0
fi

# ==========================================
# STOP SERVICE
# ==========================================

echo
echo "[1/4] Stopping Login Monitor service..."

if systemctl is-active --quiet "$SERVICE_NAME"; then
    systemctl stop "$SERVICE_NAME"
    echo "Service stopped."
else
    echo "Service is not running."
fi

# ==========================================
# DISABLE SERVICE
# ==========================================

echo
echo "[2/4] Disabling automatic startup..."

if systemctl is-enabled --quiet "$SERVICE_NAME" 2>/dev/null; then
    systemctl disable "$SERVICE_NAME"
    echo "Automatic startup disabled."
else
    echo "Service was not enabled."
fi

# ==========================================
# REMOVE SYSTEMD SERVICE
# ==========================================

echo
echo "[3/4] Removing systemd service..."

if [[ -f "$SERVICE_FILE" ]]; then
    rm -f "$SERVICE_FILE"
    echo "Systemd service file removed."
else
    echo "Systemd service file not found."
fi

systemctl daemon-reload
systemctl reset-failed "$SERVICE_NAME" 2>/dev/null || true

# ==========================================
# REMOVE APPLICATION
# ==========================================

echo
echo "[4/4] Removing Login Monitor application..."

if [[ -d "$INSTALL_DIR" ]]; then
    rm -rf "$INSTALL_DIR"
    echo "Application directory removed."
else
    echo "Application directory not found."
fi

# ==========================================
# UNINSTALLATION SUMMARY
# ==========================================

echo
echo "========================================"
echo "  UNINSTALLATION COMPLETED"
echo "========================================"

echo "Login Monitor has been removed."
echo
echo "Python and existing system packages were left untouched."
echo "Your SSH configuration and authentication logs were not modified."

echo
echo "Thank you for using AWS Login Monitor!"

