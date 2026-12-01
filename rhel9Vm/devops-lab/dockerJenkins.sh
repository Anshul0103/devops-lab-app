
#!/usr/bin/env bash
set -Eeuo pipefail

JENKINS_PORT=8080

echo "======================================"
echo " Installing Jenkins + Docker + AlmaLinux 9 "
echo "======================================"

# Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "Run this script using sudo."
    exit 1
fi

# Check AlmaLinux 9
source /etc/os-release

if [[ "$ID" != "almalinux" || "$VERSION_ID" != 9* ]]; then
    echo "This script supports AlmaLinux 9 only."
    exit 1
fi

echo "[1/7] Updating system packages..."
dnf update -y

echo "[2/7] Installing prerequisites..."
dnf install -y \
    ca-certificates \
    curl \
    wget \
    unzip \
    gnupg2 \
    fontconfig \
    java-21-openjdk \
    dnf-plugins-core

echo "[3/7] Adding Docker repository..."

dnf config-manager --add-repo \
    https://download.docker.com/linux/rhel/docker-ce.repo

echo "[4/7] Installing Docker and Docker Compose..."

dnf install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

echo "[5/7] Enabling Docker..."

systemctl enable --now docker

# Add sudo-invoking user to Docker group
if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
    usermod -aG docker "$SUDO_USER"
    echo "Added $SUDO_USER to docker group."
fi

# echo "[6/7] Installing Jenkins..."

# # Add Jenkins LTS repository
# wget -O /etc/yum.repos.d/jenkins.repo \
#     https://pkg.jenkins.io/rpm-stable/jenkins.repo

# # Import Jenkins signing key
# rpm --import \
#     https://pkg.jenkins.io/rpm-stable/jenkins.io-2026.key

# # Install Jenkins
# dnf install -y jenkins

# echo "[7/7] Configuring Jenkins..."

# # Allow Jenkins to use Docker
# usermod -aG docker jenkins

# # Enable and start Jenkins
# systemctl daemon-reload
# systemctl enable --now jenkins

# # Restart Jenkins to apply Docker group membership
# systemctl restart jenkins

# # Open Jenkins port if firewalld is running
# if systemctl is-active --quiet firewalld; then
#     firewall-cmd --permanent --add-port=${JENKINS_PORT}/tcp
#     firewall-cmd --reload
# fi

echo
echo "======================================"
echo " Installation completed!"
echo "======================================"

echo "Architecture: $(uname -m)"

echo
echo "Java version:"
java -version

echo
echo "Docker version:"
docker --version

echo
echo "Docker Compose version:"
docker compose version

echo
echo "Jenkins service:"
systemctl is-active jenkins

echo
echo "Docker service:"
systemctl is-active docker

echo
echo "Jenkins initial admin password:"

if [[ -f /var/lib/jenkins/secrets/initialAdminPassword ]]; then
    cat /var/lib/jenkins/secrets/initialAdminPassword
else
    echo "Password file not available yet."
fi

echo
echo "VM IP Address:"
hostname -I

echo
echo "Jenkins URL: http://YOUR_VM_IP:${JENKINS_PORT}"

echo
echo "IMPORTANT:"
echo "Log out and log back in to apply Docker group membership."
