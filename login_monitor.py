
import configparser
import requests
import time

config = configparser.ConfigParser()
config.read("config.ini")

path = config.get("settings", "log_path")
recipient = config.get("settings", "recipient_email")
api_url = config.get("settings", "api_url")
api_token = config.get("settings", "api_token")
attempt_window = config.getint("settings", "attempt_window")

attempts = {}
last_alert_time = {}

with open(path, "r") as file:
    file.seek(0, 2)

    while True:
        line = file.readline()

        if not line:
            time.sleep(1)
            continue

        if 'pam_unix(sshd:auth): authentication failure' in line:

            parts = line.split()

            user = None
            ip = None

            for item in parts:
                if item.startswith("user="):
                    user = item.split("=")[1]

                if item.startswith("rhost="):
                    ip = item.split("=")[1]

            if not ip:
                continue

            if ip not in attempts:
                attempts[ip] = []

            attempts[ip].append(time.time())

            current_time = time.time()

            attempts[ip] = [
                timestamp for timestamp in attempts[ip]
                if current_time - timestamp <= attempt_window
            ]

            print(f"Failed login by {user} from IP {ip}")
            print(
                f"Attempts in last {attempt_window} seconds:",
                len(attempts[ip])
            )

            if len(attempts[ip]) >= 3:

                if ip not in last_alert_time:
                    last_alert_time[ip] = 0

                if current_time - last_alert_time[ip] >= 60:

                    print("WARNING: 3 failed login attempts detected!")

                    payload = {
                        "recipient": recipient,
                        "subject": "SSH Security Alert",
                        "message": f"Three failed SSH login attempts detected from IP {ip}. Username: {user}"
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
