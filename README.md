```markdown
# Automatic System Configuration for Ubuntu 24.04

This project contains an automation script that configures a fresh Ubuntu 24.04 system with users, SSH, firewall, Docker, and a custom systemd service.

---

## Prerequisites

- **A fresh installation of Ubuntu 24.04 Server**
- **Root/sudo access**
- **Internet connection** (for package installations)

---

## Installation and Execution

### 1. Clone the repository

```bash
git clone
```

### 2. Make the script executable and run it

```bash
chmod +x main.sh
sudo ./main.sh
```

**Note:** During execution, you will be prompted to enter an initial password for the new users. This password must be changed by each user at first login.

### 3. Wait for the script to complete

The script will:
- Create users and groups
- Install and configure SSH
- Install and configure firewall (firewalld)
- Install Docker
- Build and start a Docker container with systemd service

This may take a few minutes depending on your internet connection.

---

## What the script does

### Users & Groups
- Creates users: 
- Creates the group: `grupp1`
- Adds all users to `grupp1`
- Creates a shared directory: `/opt/grupp1` (with SGID for automatic group inheritance)
- Grants all users sudo privileges without password requirement
- Configures SSH keys for each user

### System
- Updates all system packages to the latest version
- Installs and configures SSH server on port **2222**
- Enables public key authentication only (password login disabled)
- Installs and configures firewalld
- Opens port 2222 (SSH) and 2002 (Docker service)
- Blocks all other incoming traffic

### Docker
- Installs Docker from official Docker repositories
- Adds all users to the docker group
- Builds a custom Docker image (`myservice-image`)
- Creates a systemd service that starts at boot
- The service listens on port 2002 and logs all received data to `/opt/myservice-data/data.log`

---

## After Installation

### Log in via SSH

The SSH server now runs on **port 2222**. Log in with:

```bash
ssh -p 2222 <username>@<server-ip>
```

Example:
```bash
ssh -p 2222 user@192.168.1.100
```

**At first login**, each user must change their password.

### Test the Docker service

The Docker service listens on port 2002. Test it with:

```bash
echo "Hello from client" | nc <server-ip> 2002
```

Data is saved in: `/opt/myservice-data/data.log`

### Check the service status

```bash
sudo systemctl status myservice.service
```

### View logs

```bash
sudo cat /opt/myservice-data/data.log
```

---

## Project Structure

```
.
├── main.sh                      # Main script that runs all modules
├── modules/
│   ├── users.sh                 # Creates users and groups
│   ├── system.sh                # Configures SSH and firewall
│   └── docker.sh                # Installs Docker and creates service
├── config/
│   └── ssh_public.sh            # SSH public keys for users
├── files/
│   ├── listener.sh              # Bash script that listens on port 2002
│   └── myservice.service        # systemd service file
├── Dockerfile                   # Docker image definition
└── README.md                    # This file
```

---

## ShellCheck

All scripts are validated with ShellCheck and follow best practices for Bash scripts.

To run ShellCheck yourself:

```bash
shellcheck main.sh modules/*.sh files/listener.sh
```

---
```
