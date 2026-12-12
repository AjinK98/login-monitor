
import configparser
import requests
import time
import re
import socket

config = configparser.ConfigParser()
config.read("config.ini")

path = config.get("settings", "log_path")
recipient = config.get("settings", "recipient_email")
api_url = config.get("settings", "api_url")
api_token = config.get("settings", "api_token")
attempt_window = config.getint("settings", "attempt_window")

# Identify the server generating the alert.
hostname = socket.gethostname()

attempts = {}
last_alert_time = {}

# Detect individual failed SSH password authentication attempts.
failed_login_pattern = re.compile(
    r"Failed password for (?:invalid user )?(.+?) from (\S+)"
)

with open(path, "r") as file:
    file.seek(0, 2)

    while True:
        line = file.readline()

        if not line:
            time.sleep(1)
            continue

        match = failed_login_pattern.search(line)

        if not match:
            continue

        user = match.group(1)
        ip = match.group(2)

        current_time = time.time()

        if ip not in attempts:
            attempts[ip] = []

        attempts[ip].append(current_time)

        attempts[ip] = [
            timestamp for timestamp in attempts[ip]
            if current_time - timestamp <= attempt_window
        ]

        print(f"Failed password login by {user} from IP {ip}")
        print(
            f"Attempts in last {attempt_window} seconds:",
            len(attempts[ip])
        )

        if len(attempts[ip]) >= 3:

            if ip not in last_alert_time:
                last_alert_time[ip] = 0

            if current_time - last_alert_time[ip] >= 60:

                print("WARNING: 3 failed password attempts detected!")

                payload = {
                    "recipient": recipient,
                    "subject": f"SSH Security Alert - {hostname}",
                    "message": (
                        "Three failed SSH password authentication "
                        "attempts detected.\n\n"
                        f"Hostname: {hostname}\n"
                        f"Source IP: {ip}\n"
                        f"Username: {user}\n"
                        f"Detection Window: {attempt_window} seconds"
                    )
                }

                headers = {
                    "Authorization": f"Bearer {api_token}"
                }

                try:
                    response = requests.post(
                        api_url,
                        json=payload,
                        headers=headers,
                        timeout=10
                    )

                    response.raise_for_status()

                    print("Email alert sent successfully")

                    last_alert_time[ip] = current_time

                except requests.exceptions.Timeout:
                    print("Error: API request timed out")

                except requests.exceptions.ConnectionError:
                    print("Error: Could not connect to API")

                except requests.exceptions.HTTPError:
                    print(
                        "API returned an error:",
                        response.status_code
                    )

                except requests.exceptions.RequestException as e:
                    print("Request error:", str(e))

