import configparser
import requests
import time

path = "/var/log/auth.log"
count = []
user = ""
ip = ""

with open(path, "r") as file:
    file.seek(0,2)
    
    while True:
        line = file.readline()
        
        if not line:
            time.sleep(1)
            continue
        
        if 'pam_unix(sshd:auth): authentication failure' in line:

            parts = line.split()

            for item in parts:
                if item.startswith('user='):
                    user = item.split("=")[1]

                elif item.startswith('rhost='):
                    ip = item.split("=")[1]

            print(f"Failed login by {user} from IP {ip}")
            
        
