
#!/bin/bash

set -e

# ==========================================
# AWS LOGIN MONITOR INSTALLER
# ==========================================

DEST_DIR="/opt/login-monitor"
SERVICE_NAME="login-monitor"
API_URL="https://api.heytheremister.in/send-alert"

# Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "Please run this installer using sudo."
    exit 1
fi

# Find installer directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================"
echo "       AWS LOGIN MONITOR INSTALLER"
echo "========================================"

# ==========================================
# CHECK REQUIRED FILES
# ==========================================

if [[ ! -f "$SCRIPT_DIR/login_monitor.py" ]]; then
    echo "Error: login_monitor.py not found."
    exit 1
fi

if [[ ! -f "$SCRIPT_DIR/requirements.txt" ]]; then
    echo "Error: requirements.txt not found."
    exit 1
fi

if [[ ! -f "$SCRIPT_DIR/.api_token" ]]; then
    echo "Error: .api_token file not found."
    echo "Create .api_token and place your API token inside it."
    exit 1
fi

API_TOKEN="$(tr -d '\r\n' < "$SCRIPT_DIR/.api_token")"

if [[ -z "$API_TOKEN" ]]; then
    echo "Error: API token is empty."
    exit 1
fi

# ==========================================
# GET USER INPUT
# ==========================================

echo
echo "Configuration"

read -r -p "Enter recipient email address: " RECIPIENT_EMAIL

while [[ ! "$RECIPIENT_EMAIL" =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]]; do
    echo "Invalid email address. Please try again."
    read -r -p "Enter recipient email address: " RECIPIENT_EMAIL
done

read -r -p "Enter failed login detection window (seconds): " ATTEMPT_WINDOW

while ! [[ "$ATTEMPT_WINDOW" =~ ^[1-9][0-9]*$ ]]; do
    echo "Please enter a positive whole number."
    read -r -p "Enter failed login detection window (seconds): " ATTEMPT_WINDOW
done

# ==========================================
# DETECT LINUX DISTRIBUTION
# ==========================================

echo
echo "[1/8] Detecting Linux distribution..."

if [[ ! -f /etc/os-release ]]; then
    echo "Error: Cannot identify Linux distribution."
    exit 1
fi

source /etc/os-release

OS_INFO="$ID $ID_LIKE"

if [[ "$OS_INFO" =~ (debian|ubuntu) ]]; then

    LOG_PATH="/var/log/auth.log"
    PACKAGE_MANAGER="apt"

elif [[ "$OS_INFO" =~ (rhel|rocky|almalinux|centos|fedora) ]]; then

    LOG_PATH="/var/log/secure"
    PACKAGE_MANAGER="dnf"

else

    echo "Unsupported Linux distribution: $ID"
    exit 1

fi

echo "Distribution: $PRETTY_NAME"
echo "Package manager: $PACKAGE_MANAGER"
echo "SSH log file: $LOG_PATH"

if [[ ! -f "$LOG_PATH" ]]; then
    echo "Error: SSH authentication log not found: $LOG_PATH"
    exit 1
fi

# ==========================================
# INSTALL PYTHON
# ==========================================

echo
echo "[2/8] Installing Python dependencies..."

if [[ "$PACKAGE_MANAGER" == "apt" ]]; then

    apt-get update
    apt-get install -y python3 python3-venv

elif [[ "$PACKAGE_MANAGER" == "dnf" ]]; then

    if command -v dnf >/dev/null 2>&1; then
        dnf install -y python3 python3-pip
    elif command -v yum >/dev/null 2>&1; then
        yum install -y python3 python3-pip
    else
        echo "Error: No supported package manager found."
        exit 1
    fi

fi

# ==========================================
# INSTALL APPLICATION
# ==========================================

echo
echo "[3/8] Installing Login Monitor application..."

mkdir -p "$DEST_DIR"

cp "$SCRIPT_DIR/login_monitor.py" "$DEST_DIR/"
cp "$SCRIPT_DIR/requirements.txt" "$DEST_DIR/"

# ==========================================
# CREATE VIRTUAL ENVIRONMENT
# ==========================================

echo
echo "[4/8] Creating Python virtual environment..."

python3 -m venv "$DEST_DIR/venv"

# ==========================================
# INSTALL PYTHON PACKAGES
# ==========================================

echo
echo "[5/8] Installing Python packages..."

"$DEST_DIR/venv/bin/pip" install --upgrade pip

"$DEST_DIR/venv/bin/pip" install -r "$DEST_DIR/requirements.txt"

# ==========================================
# GENERATE CONFIGURATION
# ==========================================

echo
echo "[6/8] Creating Login Monitor configuration..."

cat > "$DEST_DIR/config.ini" <<EOF
[settings]
log_path = $LOG_PATH
recipient_email = $RECIPIENT_EMAIL
api_url = $API_URL
api_token = $API_TOKEN
attempt_window = $ATTEMPT_WINDOW
EOF

chmod 600 "$DEST_DIR/config.ini"

# ==========================================
# CREATE SYSTEMD SERVICE
# ==========================================

echo
echo "[7/8] Creating systemd service..."

cat > "/etc/systemd/system/$SERVICE_NAME.service" <<EOF
[Unit]
Description=AWS Login Monitor - SSH Failed Login Alert Service
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=$DEST_DIR
ExecStart=$DEST_DIR/venv/bin/python -u $DEST_DIR/login_monitor.py
Restart=on-failure
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

chmod 644 "/etc/systemd/system/$SERVICE_NAME.service"

# ==========================================
# ENABLE AND START SERVICE
# ==========================================

echo
echo "[8/8] Enabling and starting Login Monitor..."

systemctl daemon-reload

systemctl enable "$SERVICE_NAME"

systemctl restart "$SERVICE_NAME"

# ==========================================
# INSTALLATION SUMMARY
# ==========================================

echo
echo "========================================"
echo "  LOGIN MONITOR INSTALLATION COMPLETE"
echo "========================================"

echo "Application: $DEST_DIR"
echo "Configuration: $DEST_DIR/config.ini"
echo "Service: $SERVICE_NAME"
echo "Recipient: $RECIPIENT_EMAIL"
echo "Detection window: $ATTEMPT_WINDOW seconds"
echo "SSH log: $LOG_PATH"

echo
echo "Service status:"
systemctl --no-pager --full status "$SERVICE_NAME" || true

echo
echo "Useful commands:"
echo "Check status: sudo systemctl status login-monitor"
echo "View logs:    sudo journalctl -u login-monitor -f"
echo "Stop:         sudo systemctl stop login-monitor"
echo "Restart:      sudo systemctl restart login-monitor"

echo
echo "Login Monitor is now running in the background."

