import configparser
import requests
import time

path = "/var/log/auth.log"

with open(path, "r") as file:
    file.seek(0,2)
    
    while True:
        line = file.readline()
        
        if not line:
            time.sleep(1)
            continue
        else:
            line = line.split()
            if 'Disconnecting' in line:
                user_index = line.index('user')
                user_name = line[user_index + 1]
                ip = line[user_index + 2]

                print(f"Failed logins by {user_name} from IP {ip}")

            
        
