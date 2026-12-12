# AWS Login Monitor

A lightweight Python-based SSH security monitoring tool for Linux servers. It monitors SSH authentication logs, detects repeated failed password authentication attempts, and automatically sends email alerts through AWS API Gateway, AWS Lambda, and Amazon SES.

## Features

- Monitors SSH authentication logs in real time.
- Detects failed SSH password authentication attempts.
- Detects password failures involving invalid usernames.
- Tracks failed attempts separately by source IP address.
- Configurable detection time window.
- Sends automatic email alerts through AWS SES.
- Includes server hostname in email alerts for easy identification.
- Applies a 60-second alert cooldown per source IP after a successful alert.
- Runs as a background systemd service.
- Automatically starts after server reboot.
- Supports Debian-based and RHEL-based Linux distributions.
- Simple installation and uninstallation scripts.

## How It Works

The application monitors Linux SSH authentication logs and sends an email alert when three failed password authentication attempts are detected from the same IP address within the configured time window.

```text
Linux SSH Authentication Logs
          |
          v
    Python Login Monitor
          |
          v
       AWS API Gateway
          |
          v
       AWS Lambda
          |
          v
       Amazon SES
          |
          v
     Recipient Email
```

### Detection Logic

- Detects individual failed SSH password authentication events.
- Counts three failed attempts from the same source IP address.
- Attempts must occur within the configured detection window.
- Each source IP address is tracked independently.
- A 60-second alert cooldown is applied per IP address after a successful alert.
- Includes the server hostname, source IP, username, and detection window in the email notification.

### Authentication Scope

AWS Login Monitor is specifically designed to monitor failed SSH password authentication attempts.

**Supported:**
- Failed password authentication.
- Failed password authentication involving invalid usernames.

**Not supported:**
- Failed public-key authentication.
- Successful SSH logins.
- General SSH connection failures or connection closures.

Public-key authentication can remain enabled on the server. The application does not modify SSH authentication settings.

Note: Password authentication must be enabled for password-based login attempts to occur. On servers configured exclusively for public-key authentication, this monitor will not detect failed key-based authentication attempts.

## Supported Operating Systems

The installer supports:

| Distribution | SSH authentication log |
|---|---|
| Ubuntu | `/var/log/auth.log` |
| Debian | `/var/log/auth.log` |
| Linux Mint | `/var/log/auth.log` |
| RHEL | `/var/log/secure` |
| Rocky Linux | `/var/log/secure` |
| AlmaLinux | `/var/log/secure` |
| CentOS | `/var/log/secure` |
| Fedora | `/var/log/secure` |

The installer automatically detects the distribution and selects the appropriate log file.

## Requirements

Before installation, ensure that:

- You have root or sudo access to the Linux server.
- SSH password authentication is enabled if you intend to monitor password failures.
- SSH authentication logging is enabled.
- The appropriate authentication log file exists.
- The server has internet connectivity.
- You have access to the AWS Login Monitor API token.

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/AjinK98/login-monitor.git
```

Navigate into the project directory:

```bash
cd login-monitor
```

### 2. Configure the AWS API token

The API token is not included in the GitHub repository.

Create a local `.api_token` file:

```bash
read -rsp "Enter your AWS API token: " API_TOKEN
echo
printf '%s' "$API_TOKEN" > .api_token
unset API_TOKEN
chmod 600 .api_token
```

Enter the shared API token provided by the project administrator.

**Important:** Never publish or share your API token. Do not commit `.api_token` to GitHub.

### 3. Run the installer

Execute:

```bash
sudo bash install.sh
```

The installer asks for two configuration values.

**Recipient email address**

Enter the email address where security alerts should be delivered.

**Failed login detection window**

Enter the time window, in seconds, within which failed password authentication attempts should be counted.

For example:

```text
Enter recipient email address: security@example.com
Enter failed login detection window (seconds): 30
```

The installer automatically:

1. Detects the Linux distribution.
2. Identifies the SSH authentication log.
3. Installs the required Python packages.
4. Copies the application to `/opt/login-monitor/`.
5. Creates a Python virtual environment.
6. Installs the Python dependencies.
7. Generates `config.ini`.
8. Creates the systemd service.
9. Enables automatic startup.
10. Starts the Login Monitor service.

Once installation completes, Login Monitor runs in the background.

## Installation Directory

The application is installed under:

```text
/opt/login-monitor/
├── login_monitor.py
├── requirements.txt
├── config.ini
└── venv/
```

The configuration file is automatically generated during installation.

It contains:

```ini
[settings]
log_path = /var/log/auth.log
recipient_email = security@example.com
api_url = https://api.heytheremister.in/send-alert
api_token = YOUR_API_TOKEN
attempt_window = 30
```

The actual log path depends on the detected Linux distribution.

The configuration file is protected with restricted permissions.

## Email Alert Example

When the detection threshold is reached, the application sends an email containing the following information.

**Subject:**

```text
SSH Security Alert - server-hostname
```

**Message:**

```text
Three failed SSH password authentication attempts detected.

Hostname: server-hostname
Source IP: 192.168.1.100
Username: root
Detection Window: 30 seconds
```

The hostname is retrieved automatically from the monitored Linux server.

## Managing the Service

Login Monitor runs as a systemd service named `login-monitor`.

### Check service status

```bash
sudo systemctl status login-monitor
```

### View application logs

```bash
sudo journalctl -u login-monitor -f
```

### View recent logs

```bash
sudo journalctl -u login-monitor -n 50
```

### Restart the service

```bash
sudo systemctl restart login-monitor
```

### Stop the service

```bash
sudo systemctl stop login-monitor
```

### Start the service

```bash
sudo systemctl start login-monitor
```

### Check automatic startup

```bash
sudo systemctl is-enabled login-monitor
```

The expected result is:

```text
enabled
```

## Testing

You can test the monitoring functionality by generating failed SSH password authentication attempts in a controlled environment.

For example:

```bash
ssh testuser@localhost
```

Enter an incorrect password when prompted.

Repeat this until three failed password attempts have been generated within your configured detection window.

Check the application logs:

```bash
sudo journalctl -u login-monitor -f
```

When the threshold is reached, you should see:

```text
Failed password login by testuser from IP 127.0.0.1
Attempts in last 30 seconds: 1

Failed password login by testuser from IP 127.0.0.1
Attempts in last 30 seconds: 2

Failed password login by testuser from IP 127.0.0.1
Attempts in last 30 seconds: 3

WARNING: 3 failed password attempts detected!
Email alert sent successfully
```

Check the configured recipient's inbox for the security notification.

**Note:** This test requires password authentication to be enabled on the SSH server. Avoid testing with actual production accounts. Use a test username and a controlled environment.

## Uninstallation

To completely remove Login Monitor, navigate to the cloned repository directory:

```bash
cd login-monitor
```

Run:

```bash
sudo bash uninstall.sh
```

The uninstaller asks for confirmation before removing the application.

It removes:

- Login Monitor systemd service.
- Automatic startup configuration.
- Application files.
- Python virtual environment.
- Application configuration.
- Stored API token.

It does not remove system-wide Python packages or modify SSH configuration.

## Troubleshooting

### Service is not running

Check the service status:

```bash
sudo systemctl status login-monitor
```

Check recent service logs:

```bash
sudo journalctl -u login-monitor -n 50
```

### Email alerts are not received

Check the following:

- Confirm that the configured recipient email address is correct.
- Verify that the API token is valid.
- Check that the server has internet connectivity.
- Review the service logs for API errors.

### SSH authentication log not found

Verify the expected log file.

Debian-based systems:

```bash
ls -l /var/log/auth.log
```

RHEL-based systems:

```bash
ls -l /var/log/secure
```

Ensure SSH authentication logging is configured correctly.

### No failed password attempts detected

Check the following:

- Confirm that SSH password authentication is enabled.
- Verify that the correct authentication log is being monitored.
- Generate controlled failed password attempts.
- Check the application logs.

### API authentication failure

An HTTP 401 response generally indicates an invalid or incorrect API token.

Verify the token in:

```bash
sudo nano /opt/login-monitor/config.ini
```

After correcting the configuration, restart the service:

```bash
sudo systemctl restart login-monitor
```

## Security Considerations

- The AWS API token must be kept confidential.
- The `.api_token` file is excluded from Git tracking.
- The generated `config.ini` file is restricted to root access.
- The application runs as root because it needs to read system authentication logs.
- The API validates requests using a shared Bearer token.
- Do not expose the API token in public repositories, screenshots, logs, or support requests.
- The application does not modify SSH authentication settings.

## Project Structure

```text
login-monitor/
├── install.sh
├── uninstall.sh
├── login_monitor.py
├── requirements.txt
├── README.md
├── .gitignore
└── .api_token          # Local file; not committed
```

## Technologies Used

- Python 3
- Linux SSH authentication logs
- systemd
- Bash scripting
- AWS API Gateway
- AWS Lambda
- Amazon Simple Email Service (SES)

## License

Add your preferred open-source license before distributing the project.

---

**AWS Login Monitor**

Automated SSH failed-password detection and email alerting for Linux servers using AWS services.
