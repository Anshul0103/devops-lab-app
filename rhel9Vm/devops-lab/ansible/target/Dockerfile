
FROM almalinux:9

# Install required packages
RUN dnf install -y \
    openssh-server \
    python3 \
    sudo \
    procps-ng \
    iproute \
    && dnf clean all

# Create Ansible user if it doesn't already exist
RUN id ansible >/dev/null 2>&1 || useradd -m -s /bin/bash ansible

# Configure passwordless sudo
RUN echo "ansible ALL=(ALL) NOPASSWD: ALL" \
    > /etc/sudoers.d/ansible \
    && chmod 440 /etc/sudoers.d/ansible

# Configure SSH directory
RUN mkdir -p /home/ansible/.ssh /run/sshd \
    && chown -R ansible:ansible /home/ansible/.ssh \
    && chmod 700 /home/ansible/.ssh

# Generate SSH host keys
# RUN ssh-keygen -A
CMD ["/bin/bash", "-lc", "ssh-keygen -A && exec /usr/sbin/sshd -D -e"]

# Allow SSH connections
EXPOSE 22

# Start SSH server when container starts
CMD ["/usr/sbin/sshd", "-D"]