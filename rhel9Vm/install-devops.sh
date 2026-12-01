
#!/usr/bin/env bash
set -Eeuo pipefail

export DEBIAN_FRONTEND=noninteractive

JENKINS_PORT=8080

echo "======================================"
echo " Installing Jenkins + Docker"
echo "======================================"

# Check root privileges
if [[ "$EUID" -ne 0 ]]; then
    echo "Run this script using sudo."
    exit 1
fi

# Check Ubuntu
if ! grep -qi ubuntu /etc/os-release; then
    echo "This script supports Ubuntu only."
    exit 1
fi

echo "[1/7] Updating system packages..."
apt-get update -y
apt-get upgrade -y

echo "[2/7] Installing prerequisites..."
apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    fontconfig \
    openjdk-21-jre

echo "[3/7] Adding Docker repository..."
install -m 0755 -d /etc/apt/keyrings

curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    -o /etc/apt/keyrings/docker.asc

chmod a+r /etc/apt/keyrings/docker.asc

. /etc/os-release

echo \
"deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
${UBUNTU_CODENAME:-$VERSION_CODENAME} stable" \
> /etc/apt/sources.list.d/docker.list

echo "[4/7] Installing Docker and Docker Compose..."
apt-get update -y

apt-get install -y \
    docker-ce \
    docker-ce-cli \
    containerd.io \
    docker-buildx-plugin \
    docker-compose-plugin

echo "[5/7] Enabling Docker..."
systemctl enable --now docker

# Add the sudo-invoking user to Docker group
if [[ -n "${SUDO_USER:-}" && "$SUDO_USER" != "root" ]]; then
    usermod -aG docker "$SUDO_USER"
    echo "Added $SUDO_USER to docker group."
fi

echo "[6/7] Installing Jenkins..."
install -m 0755 -d /etc/apt/keyrings

curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
    -o /etc/apt/keyrings/jenkins-keyring.asc

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
    > /etc/apt/sources.list.d/jenkins.list

apt-get update -y

apt-get install -y jenkins

echo "[7/7] Configuring Jenkins..."
systemctl enable --now jenkins

# Allow Jenkins to use Docker
usermod -aG docker jenkins

systemctl restart jenkins

echo
echo "======================================"
echo " Installation completed!"
echo "======================================"

echo "Architecture: $(uname -m)"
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
echo "Jenkins URL: http://YOUR_VM_IP:${JENKINS_PORT}"
echo "Default Jenkins port: ${JENKINS_PORT}"
echo
echo "IMPORTANT: Log out and log back in for Docker group membership."
