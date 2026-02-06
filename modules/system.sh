#!/bin/bash
# 5.2 System setup (FINAL ROBUST VERSION)
# Shellcheck passed

set -euo pipefail

# --- Configuration ---
SSH_CONFIG="/etc/ssh/sshd_config"
SSH_CONFIG_DIR="/etc/ssh/sshd_config.d"
SSH_PORT="2222"
GROUP_NAME="group1"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Help functions for colored output
info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1" >&2; exit 1; }

# Function to wait for apt lock to be released
wait_for_apt_lock() {
    local timeout=300 elapsed=0
    while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1 || fuser /var/lib/dpkg/lock >/dev/null 2>&1; do
        if [ $elapsed -ge $timeout ]; then
            error "Timeout waiting for apt lock."
        fi
        echo -e "${YELLOW}[WAIT] wait for apt...(${elapsed}s)${NC}"
        sleep 5
        elapsed=$((elapsed + 5))
    done
}

# --- Initial checks ---
[[ $EUID -ne 0 ]] && error "This script must be run as root (sudo)."

# --- Fetch Users ---
if ! getent group "$GROUP_NAME" >/dev/null 2>&1; then
    error "Group $GROUP_NAME does not exist. Run users.sh first."
fi

# --- Fetch Users ---
GROUP_GID=$(getent group "$GROUP_NAME" | cut -d: -f3)
ALLOW_USERS=$(awk -F: -v gid="$GROUP_GID" '$4 == gid {print $1}' /etc/passwd | tr '\n' ' '| xargs)

if [ -z "$ALLOW_USERS" ]; then
    error  "Group '$GROUP_NAME' exists but contains no users. Cannot configure SSH."
fi

for user in $ALLOW_USERS; do
    if ! id -u "$user" >/dev/null 2>&1; then
        error "User $user does not exist. Run users.sh first."
    fi
done

info "SSH AllowUsers will be set to: $ALLOW_USERS"

# --- System update ---
wait_for_apt_lock
info "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive 
apt-get update -y -qq > /dev/null
apt-get upgrade -y -qq > /dev/null
 



# --- SSH Setup ---
if ! command -v sshd >/dev/null 2>&1; then
    wait_for_apt_lock
    apt-get install -y openssh-server -qq > /dev/null
fi

info "Configuring SSH..."

# Clean up old configurations
sed -i "/^Port /d" "$SSH_CONFIG"
sed -i "/^PasswordAuthentication /d" "$SSH_CONFIG"
sed -i "/^PubkeyAuthentication /d" "$SSH_CONFIG"
sed -i "/^AllowUsers /d" "$SSH_CONFIG"
sed -i "/^Include /d" "$SSH_CONFIG"

if [ -d "$SSH_CONFIG_DIR" ]; then
    find "$SSH_CONFIG_DIR" -type f -name "*.conf" -exec sed -i 's/^Port /#Port /g' {} +
fi

# Append new configuration
{
    echo ""
    echo "# --- Setup Script Config ---"
    echo "Port $SSH_PORT"
    echo "PasswordAuthentication no"
    echo "PubkeyAuthentication yes"
    echo "AllowUsers $ALLOW_USERS"
    echo "# -------------------------"
} >> "$SSH_CONFIG"

# Firewall setup
info "Configuring firewall..."
if ! command -v firewall-cmd >/dev/null 2>&1; then
    wait_for_apt_lock
    apt-get install firewalld -y -qq > /dev/null
fi

# Stopp other firewalls active
if systemctl is-active --quiet ufw 2>/dev/null; then
    systemctl stop ufw
    systemctl disable ufw
    info "UFW stopped and disabled."
fi
    systemctl enable --now firewalld > /dev/null
    sleep 2


if ! firewall-cmd --list-ports 2>/dev/null | grep -q "${SSH_PORT}/tcp"; then
    firewall-cmd --permanent --add-port="${SSH_PORT}/tcp" > /dev/null 
    firewall-cmd --reload > /dev/null 
    info "Firewall updated to allow SSH on port $SSH_PORT."
else
    info "Firewall already allows SSH on port $SSH_PORT."
fi

# --- FIX: SSH START & PERSISTENS ---
info "Restarting SSH service..."

# 1. Disable ssh.socket (Ubuntu 24.04 fix)
if systemctl is-active --quiet ssh.socket; then
    systemctl stop ssh.socket || true
    systemctl disable ssh.socket || true
fi

# 2. Ensure /run/sshd exists via systemd override
mkdir -p /etc/systemd/system/ssh.service.d
cat <<EOF >/etc/systemd/system/ssh.service.d/override.conf
[Service]
RuntimeDirectory=sshd
RuntimeDirectoryMode=0755
EOF

systemctl daemon-reload

# Ensure directory exists right now
mkdir -p /run/sshd
chmod 0755 /run/sshd



# 3. Enable and restart 
systemctl unmask ssh || true
if sshd -t; then
    systemctl enable ssh  # <--- This was the missing part!
    systemctl restart ssh

info "Verifying SSH port..."
    sleep 2
    if ss -tlnp 2>/dev/null | grep -q ":${SSH_PORT} .*sshd"; then
        info "SSH listening to $SSH_PORT."
    else
        error "SSH started but verifying failed!"
    fi
else
    error "SSH-configuration is invalid!"
fi

# Clean upp firewall old rules
firewall-cmd --permanent --remove-service=ssh > /dev/null 2>&1 || true
firewall-cmd --reload > /dev/null 2>&1

info "Firewall ready. Port $SSH_PORT open."

# --- Docker Setup ---
if ! command -v docker >/dev/null 2>&1; then
    info "Installing Docker..."
    wait_for_apt_lock

    for pkg in docker.io docker-compose docker-compose-v2 docker-doc podman-docker containerd runc; do
        apt-get remove -y $pkg -qq > /dev/null 2>&1 || true
    done
    
    apt-get install -y ca-certificates curl -qq > /dev/null
    install -m 0755 -d /etc/apt/keyrings

if [ ! -f /etc/apt/keyrings/docker.asc ]; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc
else
    info "Docker GPG key already exists."
fi

if [ ! -f /etc/apt/sources.list.d/docker.sources ]; then
    VERSION_CODENAME=$(grep "^VERSION_CODENAME=" /etc/os-release | cut -d= -f2 | tr -d '"')
    echo "Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $VERSION_CODENAME
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc" | tee /etc/apt/sources.list.d/docker.sources 
    info "Docker repository added."
else
    info "Docker repository already exists."
fi

    apt-get update -qq > /dev/null
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -qq > /dev/null
    info "Docker installation complete."
fi


for user in $ALLOW_USERS; do
    usermod -aG docker "$user" || true
done

echo -e "\n${GREEN}--- SETUP Finished ---${NC}"
echo -e "SSH is now running on port: ${YELLOW}$SSH_PORT${NC}"