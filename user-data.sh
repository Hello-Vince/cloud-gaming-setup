#!/bin/bash
set -e

# Log all output to console and file
exec > >(tee /var/log/user-data.log) 2>&1

echo "Starting gaming instance setup..."

# Update system packages
apt-get update
apt-get upgrade -y

# Install essential packages
apt-get install -y \
    wget \
    curl \
    git \
    build-essential \
    software-properties-common \
    ubuntu-drivers-common \
    mesa-vulkan-drivers \
    vulkan-tools \
    x11-apps \
    xorg \
    openbox \
    pulseaudio \
    alsa-utils

# Install NVIDIA drivers for GPU instances
if lspci | grep -i nvidia; then
    echo "NVIDIA GPU detected, installing drivers..."
    ubuntu-drivers autoinstall

    # Install CUDA toolkit for gaming optimization
    wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-keyring_1.1-1_all.deb
    dpkg -i cuda-keyring_1.1-1_all.deb
    apt-get update
    apt-get install -y cuda-toolkit-12-2

    # Create NVIDIA runtime script
    cat > /usr/local/bin/setup-nvidia.sh << 'EOF'
#!/bin/bash
# Load NVIDIA modules
modprobe nvidia
modprobe nvidia_uvm
modprobe nvidia_drm

# Start NVIDIA persistence daemon
nvidia-persistenced --user nvidia

# Set NVIDIA as primary GPU
nvidia-xconfig --query-gpu-info > /dev/null 2>&1 || true
EOF

    chmod +x /usr/local/bin/setup-nvidia.sh
else
    echo "No NVIDIA GPU detected, installing AMD/Intel GPU drivers..."
    apt-get install -y \
        mesa-vulkan-drivers \
        libvulkan1 \
        vulkan-tools
fi

# Create gaming user
useradd -m -s /bin/bash gamer
usermod -aG sudo,audio,video gamer

# Set password for gaming user (change this!)
echo "gamer:password123" | chpasswd

# Configure sudo for gaming user
echo "gamer ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/gamer

# Setup persistent storage for games and data
echo "Setting up persistent storage..."

# Wait for the EBS volume to be attached
while [ ! -e /dev/nvme1n1 ]; do
    echo "Waiting for EBS volume to be attached..."
    sleep 5
done

# Format the volume if it's not already formatted
if ! blkid /dev/nvme1n1 > /dev/null 2>&1; then
    echo "Formatting persistent volume..."
    mkfs.ext4 /dev/nvme1n1
fi

# Create mount point and mount the volume
mkdir -p /mnt/games-data
mount /dev/nvme1n1 /mnt/games-data

# Add to fstab for automatic mounting on reboot
echo "/dev/nvme1n1 /mnt/games-data ext4 defaults,nofail 0 2" >> /etc/fstab

# Set proper permissions
chown gamer:gamer /mnt/games-data

# Create gaming directory structure on persistent volume
mkdir -p /mnt/games-data/Games
mkdir -p /mnt/games-data/Launchers
mkdir -p /mnt/games-data/Screenshots
mkdir -p /mnt/games-data/Steam
mkdir -p /mnt/games-data/Lutris
mkdir -p /mnt/games-data/Wine

# Create symlinks from home directory to persistent storage
ln -sf /mnt/games-data/Games /home/gamer/Games
ln -sf /mnt/games-data/Launchers /home/gamer/Launchers
ln -sf /mnt/games-data/Screenshots /home/gamer/Screenshots

# Set ownership of all directories
chown -R gamer:gamer /mnt/games-data
chown -R gamer:gamer /home/gamer

# Install Steam
echo "Installing Steam..."
add-apt-repository multiverse -y
dpkg --add-architecture i386
apt-get update
apt-get install -y steam

# Install Lutris for additional game launchers
echo "Installing Lutris..."
add-apt-repository ppa:lutris-team/lutris -y
apt-get update
apt-get install -y lutris

# Install Parsec for streaming
echo "Installing Parsec..."
wget https://builds.parsec.app/package/parsec-linux.deb -O /tmp/parsec.deb
dpkg -i /tmp/parsec.deb || apt-get install -f -y

# Configure X11 for headless gaming
cat > /etc/X11/xorg.conf << EOF
Section "Device"
    Identifier "NVIDIA Card"
    Driver "nvidia"
    Option "AllowEmptyInitialConfiguration"
EndSection

Section "Screen"
    Identifier "Default Screen"
    Device "NVIDIA Card"
    Monitor "Default Monitor"
EndSection

Section "Monitor"
    Identifier "Default Monitor"
    Option "DPMS" "false"
EndSection
EOF

# Create virtual display for headless operation
cat > /usr/local/bin/start-virtual-display.sh << 'EOF'
#!/bin/bash
# Start virtual display for gaming
export DISPLAY=:99
Xvfb :99 -screen 0 1920x1080x24 &
sleep 2

# Set display environment
echo "export DISPLAY=:99" >> /home/gamer/.bashrc
chown gamer:gamer /home/gamer/.bashrc
EOF

chmod +x /usr/local/bin/start-virtual-display.sh

# Install additional gaming tools
apt-get install -y \
    gamemode \
    mangohud \
    protontricks \
    winetricks \
    wine \
    playonlinux

# Security hardening
echo "🔒 Hardening security..."

# Install fail2ban for SSH protection
apt-get install -y fail2ban

# Configure fail2ban for SSH
cat > /etc/fail2ban/jail.local << EOF
[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600
EOF

# Restart fail2ban
systemctl restart fail2ban
systemctl enable fail2ban

# Disable root SSH login
sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config

# Disable password authentication (use key-only)
sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config

# Restart SSH service
systemctl restart sshd

# Install and configure UFW firewall
apt-get install -y ufw

# Reset UFW and configure rules
ufw --force reset
ufw default deny incoming
ufw default allow outgoing

# Allow SSH (restrict to specific IP if configured)
if [ "${ALLOWED_SSH_CIDR}" != "0.0.0.0/0" ]; then
    ufw allow from ${ALLOWED_SSH_CIDR} to any port 22
else
    ufw allow ssh
fi

# Allow gaming ports
if [ "${ALLOWED_GAMING_CIDR}" != "0.0.0.0/0" ]; then
    ufw allow from ${ALLOWED_GAMING_CIDR} to any port 8000
    ufw allow from ${ALLOWED_GAMING_CIDR} to any port 27031:27036
else
    ufw allow 8000/tcp
    ufw allow 8000/udp
    ufw allow 27031:27036/tcp
    ufw allow 27031:27036/udp
fi

# Enable UFW
ufw --force enable

# Install security updates automatically
apt-get install -y unattended-upgrades
cat > /etc/apt/apt.conf.d/50unattended-upgrades << EOF
Unattended-Upgrade::Allowed-Origins {
    "\${distro_id}:\${distro_codename}";
    "\${distro_id}:\${distro_codename}-security";
    "\${distro_id}ESMApps:\${distro_codename}-apps-security";
    "\${distro_id}ESM:\${distro_codename}-infra-security";
};
Unattended-Upgrade::Package-Blacklist {
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::InstallOnShutdown "false";
Unattended-Upgrade::Mail "root";
Unattended-Upgrade::MailOnlyOnError "true";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Automatic-Reboot-WithUsers "true";
EOF

# Enable automatic updates
cat > /etc/apt/apt.conf.d/20auto-upgrades << EOF
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOF

# Install auditd for system monitoring
apt-get install -y auditd audispd-plugins

# Configure audit rules for security monitoring
cat > /etc/audit/rules.d/gaming-security.rules << EOF
# Monitor SSH logins
-w /var/log/auth.log -p wa -k ssh_logins

# Monitor sudo usage
-w /var/log/sudo.log -p wa -k sudo_log

# Monitor file system changes in critical directories
-w /etc/passwd -p wa -k passwd_changes
-w /etc/shadow -p wa -k shadow_changes
-w /etc/sudoers -p wa -k sudoers_changes

# Monitor gaming user home directory
-w /home/gamer -p wa -k gamer_home
EOF

# Restart auditd
systemctl restart auditd
systemctl enable auditd

# Install NVIDIA container toolkit (optional, for Docker gaming)
if lspci | grep -i nvidia; then
    distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
    curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
    curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list
    apt-get update && sudo apt-get install -y nvidia-docker2
    systemctl restart docker
fi

# Configure audio for gaming
cat > /etc/pulse/default.pa << 'EOF'
.include /etc/pulse/default.pa.d/
load-module module-null-sink sink_name=VirtualSink
load-module module-virtual-sink sink_name=VirtualSink
set-default-sink VirtualSink
EOF

# Create gaming startup script
cat > /usr/local/bin/start-gaming.sh << 'EOF'
#!/bin/bash
echo "Starting gaming environment..."

# Setup NVIDIA if available
if [ -f /usr/local/bin/setup-nvidia.sh ]; then
    /usr/local/bin/setup-nvidia.sh
fi

# Start virtual display
/usr/local/bin/start-virtual-display.sh

# Start PulseAudio
pulseaudio --start --disallow-exit --exit-idle-time=-1

# Switch to gaming user and start services
su - gamer -c "
    export DISPLAY=:99
    export XAUTHORITY=/home/gamer/.Xauthority

    # Start Parsec if not running
    if ! pgrep parsecd; then
        parsecd &
    fi

    # Start Steam if not running
    if ! pgrep steam; then
        steam &
    fi
"

echo "Gaming environment started!"
echo "Connect using Parsec or Steam Remote Play"
echo "Public IP: $(curl -s ifconfig.me)"
EOF

chmod +x /usr/local/bin/start-gaming.sh

# Create stop script
cat > /usr/local/bin/stop-gaming.sh << 'EOF'
#!/bin/bash
echo "Stopping gaming environment..."

# Stop Parsec
pkill parsecd || true

# Stop Steam
pkill steam || true

# Stop virtual display
pkill Xvfb || true

# Stop PulseAudio
pkill pulseaudio || true

echo "Gaming environment stopped!"
EOF

chmod +x /usr/local/bin/stop-gaming.sh

# Create systemd service for gaming
cat > /etc/systemd/system/gaming.service << 'EOF'
[Unit]
Description=Gaming Environment
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/start-gaming.sh
ExecStop=/usr/local/bin/stop-gaming.sh
RemainAfterExit=yes
User=root

[Install]
WantedBy=multi-user.target
EOF

# Enable and start gaming service
systemctl enable gaming.service
systemctl start gaming.service

# Configure firewall (ufw)
apt-get install -y ufw
ufw allow ssh
ufw allow 8000/tcp  # Parsec
ufw allow 8000/udp  # Parsec
ufw allow 27031:27036/tcp  # Steam Remote Play
ufw allow 27031:27036/udp  # Steam Remote Play
ufw --force enable

# Final system update and cleanup
apt-get autoremove -y
apt-get autoclean -y

echo "Gaming instance setup complete!"
echo "Instance is ready for gaming!"
echo ""
echo "Next steps:"
echo "1. Connect via SSH: ssh gamer@$(curl -s ifconfig.me)"
echo "2. Use Parsec to connect for gaming"
echo "3. Install games through Steam or Lutris"
echo ""
echo "To start/stop gaming environment:"
echo "sudo systemctl start gaming"
echo "sudo systemctl stop gaming"
