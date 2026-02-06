#!/bin/bash
# Shellcheck passed

setup_docker_service() {
    echo "--- Setting up Custom Docker Service ---"

    # Säkerhetskoll - Om Docker inte är igång, starta det
    if ! systemctl is-active --quiet docker; then
         echo "VARNING: Docker verkade inte vara igång. Försöker starta..."
         systemctl start docker
         sleep 3
    fi

    PROJECT_ROOT="$(dirname "$(dirname "$(realpath "$0")")")"
    cd "$PROJECT_ROOT" || exit 1

    echo "Building Docker image..."
    docker build -t myservice-image:latest .

    echo "Creating persistent data directory..."
    mkdir -p /opt/myservice-data
    chmod 777 /opt/myservice-data

    echo "Installing systemd service..."
    if [ -f "files/myservice.service" ]; then
        cp files/myservice.service /etc/systemd/system/
    else
        echo "ERROR: Could not find files/myservice.service"
        exit 1
    fi

    # Öppna port 2002 i brandväggen
    echo "Opening firewall port 2002..."
    firewall-cmd --permanent --add-port=2002/tcp > /dev/null 2>&1 || true
    firewall-cmd --reload > /dev/null 2>&1 || true

    echo "Enabling and starting service..."
    systemctl daemon-reload
    systemctl enable --now myservice.service

    echo "--- Docker Service Setup Complete ---"
}

setup_docker_service