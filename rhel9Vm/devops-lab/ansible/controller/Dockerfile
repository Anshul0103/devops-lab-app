
FROM almalinux:9

# Install required packages
RUN dnf install -y epel-release \
    && dnf install -y \
       ansible-core \
       openssh-clients \
       openssh-server \
       sudo \
       python3 \
    && dnf clean all

# Create deploy user and configure sudo
RUN useradd -m -s /bin/bash deploy \
    && mkdir -p /home/deploy/.ssh \
    && echo "deploy ALL=(root) NOPASSWD: /usr/bin/ansible-playbook" \
       > /etc/sudoers.d/deploy \
    && chmod 440 /etc/sudoers.d/deploy

# Copy Jenkins public SSH key
COPY ssh/jenkins_to_ansible.pub /tmp/jenkins.pub

# Configure SSH authentication
RUN install -o deploy -g deploy -m 600 \
    /tmp/jenkins.pub \
    /home/deploy/.ssh/authorized_keys \
    && chown deploy:deploy /home/deploy/.ssh \
    && chmod 700 /home/deploy/.ssh \
    && chmod 700 /home/deploy \
    && ssh-keygen -A \
    && mkdir -p /run/sshd

# IMPORTANT: Allow Jenkins deploy user
RUN mkdir -p /etc/ssh/sshd_config.d \
    && echo "AllowUsers deploy" \
       > /etc/ssh/sshd_config.d/00-lab.conf

# Validate SSH configuration during build
RUN /usr/sbin/sshd -t

WORKDIR /ansible

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D", "-e"]
