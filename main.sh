#!/bin/bash
# Main script for system configuration
# Shellcheck passed

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USERS_SCRIPT="$SCRIPT_DIR/modules/users.sh"
SYSTEM_SCRIPT="$SCRIPT_DIR/modules/system.sh"
DOCKER_SCRIPT="$SCRIPT_DIR/modules/docker.sh"

[[ $EUID -ne 0 ]] && { echo "This script must be run as root (sudo)."; exit 1; }

echo "=== Run users.sh ==="
bash "$USERS_SCRIPT"

echo -e "\n=== Run system.sh ==="
bash "$SYSTEM_SCRIPT"

echo -e "\n=== Run docker.sh ==="
if [ -f "$DOCKER_SCRIPT" ]; then
    bash "$DOCKER_SCRIPT"
else
    echo "Error: Could not find $DOCKER_SCRIPT"
    exit 1
fi

echo -e "\n=== All modules executed ===\n"