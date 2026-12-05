
import configparser
import requests
import time

path = "/var/log/auth.log"

count = []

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

            count.append(time.time())

            current_time = time.time()

            new_count = []

            for timestamp in count:
                if current_time - timestamp <= 10:
                    new_count.append(timestamp)

            count = new_count

            print(f"Failed login by {user} from IP {ip}")
            print("Attempts in last 10 seconds:", len(count))

            if len(count) >= 3:
                print("WARNING: 3 failed login attempts detected!")