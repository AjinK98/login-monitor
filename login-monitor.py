import configparser
import requests
import time

path = "/var/log/auth.log"

count = []

with open(path, "r") as file:
    file.seek(0,2)
    
    while True:
        line = file.readline()
        
        if not line:
            time.sleep(1)
            continue
        
        if 'pam_unix(sshd:auth): authentication failure' in line:

            print(f"SSH authentication failure detected")

            print(line)

            
        
