#!/bin/bash
# Shellcheck passed

# 5.1 Users and groups configuration

set -euo pipefail   

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Help functions for colored output  
info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1" >&2; exit 1; }

# check root privileges
[[ $EUID -ne 0 ]] && error "This script must be run as root (sudo)."

# configuration
USERS=("nenne" "william" "sam" "mohammed" "mikael" "dennis")
GROUP_NAME="group1"
SHARED_DIR="/opt/$GROUP_NAME"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSH_KEYS_FILE="$SCRIPT_DIR/../config/ssh_public.sh"

# 5.1.2 - create group (check if it exists first)
if ! getent group "$GROUP_NAME" >/dev/null 2>&1; then
    groupadd "$GROUP_NAME"
    info "Group $GROUP_NAME created."
else
    info "Group $GROUP_NAME already exists."
fi


# 5.1.3 - ask for initial password (loop until non-empty)
while true; do
    read -rsp "Enter initial password for new users: " PASSWORD 
    echo ""
    if [ -n "$PASSWORD" ]; then
        break
    else
        warn "Password cannot be empty. Try again."
    fi
done

# 5.1. 1,2,3 - create users, assign group, set password
for USER in "${USERS[@]}"; do
    # Check if user already exists
    if id -u "$USER" >/dev/null 2>&1; then
        info "User $USER already exists. Skipping creation."
        USER_HOME=$(getent passwd "$USER" | cut -d: -f6)
    else
        useradd -m -g "$GROUP_NAME" -s /bin/bash "$USER"
        echo "$USER:$PASSWORD" | chpasswd
        passwd --expire "$USER"  # force password change on first login
        USER_HOME=$(getent passwd "$USER" | cut -d: -f6)
        info "User $USER created"
    fi
       
  
    # Add SSH key safely
    if [ -f "$SSH_KEYS_FILE" ]; then
        # Extract key from file                           
        USER_KEY=$(grep "^${USER}:" "$SSH_KEYS_FILE"| cut -d: -f2- | sed 's/^[[:space:]]*//' | head -n1)
       
        if [ -n "$USER_KEY" ]; then
            mkdir -p "$USER_HOME/.ssh"
            chmod 700 "$USER_HOME/.ssh"

            # check if key already exists to avoid duplicates
            if ! grep -qF "$USER_KEY" "$USER_HOME/.ssh/authorized_keys" 2>/dev/null; then
                echo "$USER_KEY" >> "$USER_HOME/.ssh/authorized_keys"
                chmod 600 "$USER_HOME/.ssh/authorized_keys"
                chown -R "$USER:$GROUP_NAME" "$USER_HOME/.ssh"
                info "SSH key added for $USER."
            fi
        fi
    else
        warn "SSH keys not found at $SSH_KEYS_FILE"
    fi

done

# 5.1.4 - Create shared directory 
if [ ! -d "$SHARED_DIR" ]; then
    mkdir -p "$SHARED_DIR"
fi

# Ensure permissions are  correct
chown root:"$GROUP_NAME" "$SHARED_DIR"
chmod 770 "$SHARED_DIR"
chmod g+s "$SHARED_DIR"  # Set SGID bit
info "Shared directory created at $SHARED_DIR with group ownership (SGID)."

# 5.1.5 - sudo rights 
SUDO_FILE="/etc/sudoers.d/$GROUP_NAME"
if [ ! -f "$SUDO_FILE" ]; then
    echo "%$GROUP_NAME ALL=(ALL) NOPASSWD:ALL" > "$SUDO_FILE"
    chmod 0440 "$SUDO_FILE"
    info "Sudo privlegs configures."
fi

