#!/bin/bash

# Simple user onboarding script using users.csv
INPUT="users.csv"
LOG="/var/log/user_onboarding_audit.log"

sudo touch "$LOG"
sudo chmod 600 "$LOG"

log() {
  echo "$(date '+%F %T') - $1" | sudo tee -a "$LOG" > /dev/null
}

[ ! -f "$INPUT" ] && echo "Missing $INPUT" && exit 1

tail -n +2 "INPUT" | while IFS=',' read -r user group shell; do
  [[ -z "$user" || -z "$group" || -z "$shell" ]] && log "Invalid: $user,$group,$shell" && continue
  [[ ! "$user" =~ ^[a-zA-Z0-9_]+$ || ! "$group" =~ ^[a-zA-Z0-9_]+$ ]] && log "Bad chars in $user or $group" && continue

  sudo getent group "$group" > /dev/null || { sudo groupadd "$group"; log "Group created: $group"; }

  if id "$user" &>/dev/null; then
    sudo usermod -s "$shell" "$user"
    log "Shell updated: $user"
  else
    sudo useradd -m -d "/home/$user" -s "$shell" -g "$group" "$user"
    log "User created: $user"
  fi

  sudo chown "$user:$group" "/home/$user"
  sudo chmod 700 "/home/$user"
  log "Home fixed: /home/$user"

  sudo mkdir -p "/opt/projects/$user"
  sudo chown "$user:$group" "/opt/projects/$user"
  sudo chmod 750 "/opt/projects/$user"
  log "Project dir set: /opt/projects/$user"

done < "$INPUT"

echo "Done. Check $LOG"
