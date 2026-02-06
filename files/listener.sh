#!/bin/bash
# Shellcheck passed

DATA_DIR="/var/lib/myservice"
LOG_FILE="$DATA_DIR/data.log"

mkdir -p "$DATA_DIR"

echo "Starting listener on port 2002..."

while true; do
    nc -l -p 2002 -q 1 >> "$LOG_FILE"
done