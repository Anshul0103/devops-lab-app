🚀 End-to-End CI/CD Automation Using Jenkins, Ansible, Docker & GitHub
1. Project Overview

This project demonstrates an end-to-end CI/CD pipeline implemented using Jenkins, Ansible, Docker, Docker Compose, and GitHub on an AlmaLinux 9 virtual machine.

The objective is to automate application deployment whenever a developer pushes new code to a GitHub repository.

Jenkins periodically checks GitHub for new commits using Poll SCM. When a new commit is detected, Jenkins checks out the latest application code, performs basic build and validation stages, and triggers Ansible deployment.

Ansible connects to two managed nodes through SSH and deploys the application using Nginx.

Project Objectives
Automate application deployment using Jenkins.
Integrate GitHub with Jenkins using Poll SCM.
Run Jenkins and Ansible inside Docker containers.
Configure passwordless SSH authentication.
Manage multiple servers using Ansible.
Deploy an HTML application on two Nginx servers.
Implement an automated CI/CD workflow.
2. Technology Stack
Technology	Purpose
AlmaLinux 9	Host operating system
Oracle VirtualBox	Virtualization
Vagrant	Virtual machine management
Docker	Containerization
Docker Compose	Multi-container management
GitHub	Source code management
Jenkins	CI/CD automation
Ansible Core	Configuration management
OpenSSH	Secure communication
Nginx	Web server
HTML	Sample application
3. Architecture Diagram

The architecture is divided into four major layers.

Layer 1: Developer and Source Code Layer

GitHub

Stores application source code.
Stores Jenkinsfile.
Maintains project documentation.
Provides version control.
Layer 2: CI/CD Automation Layer

Jenkins Container

Connects to the GitHub repository.
Periodically checks for new commits using Poll SCM.
Checks out the latest application code.
Executes the Jenkinsfile.
Performs build and test stages.
Transfers the application to the Ansible Controller.
Triggers Ansible deployment.
Layer 3: Ansible Controller Layer

Ansible Controller Container

Runs Ansible Core.
Maintains inventory and playbooks.
Receives deployment instructions from Jenkins.
Connects to managed nodes using SSH.
Installs and configures Nginx.
Deploys the application.
Layer 4: Managed Nodes Layer

Target Node 1 and Target Node 2

Run inside Docker containers.
Have OpenSSH server and Python installed.
Receive deployment instructions from Ansible.
Run Nginx.
Host the deployed application.
Complete Architecture
text
                    DEVELOPER
                        |
                        |
                  Push New Code
                        |
                        v
                 +--------------+
                 |    GitHub    |
                 |              |
                 | Source Code  |
                 | Jenkinsfile  |
                 +--------------+
                        |
                        |
                  HTTPS (443)
                    Poll SCM
                        |
                        v
           +--------------------------+
           |    Jenkins Container    |
           |                          |
           |  Pipeline Execution     |
           |  Checkout               |
           |  Build                  |
           |  Test                   |
           |  Deploy                 |
           +--------------------------+
                        |
                        |
                     SSH (22)
                Jenkins SSH Key
                        |
                        v
           +--------------------------+
           |    Ansible Controller   |
           |                          |
           |  Ansible Core           |
           |  Inventory               |
           |  Playbooks               |
           |  SSH Server              |
           +--------------------------+
                        |
                  SSH (22)
                Ansible SSH Key
                        |
               +--------+--------+
               |                 |
               v                 v
        +-------------+   +-------------+
        |  Target 1   |   |  Target 2   |
        |             |   |             |
        |  Nginx      |   |  Nginx      |
        |  Website    |   |  Website    |
        +-------------+   +-------------+
               |                 |
               v                 v
           Port 8081         Port 8082
               |                 |
               +--------+--------+
                        |
                        v
                  AlmaLinux VM
                        |
                        v
                 Windows Browser

Communication Architecture
Source	Destination	Protocol	Purpose
Jenkins	GitHub	HTTPS 443	Git polling and checkout
Jenkins	Ansible Controller	SSH 22	Trigger deployment
Ansible Controller	Target 1	SSH 22	Remote configuration
Ansible Controller	Target 2	SSH 22	Remote configuration
Windows	Jenkins	HTTP 8080	Jenkins dashboard
Windows	Target 1	HTTP 8081	Application access
Windows	Target 2	HTTP 8082	Application access

Important: GitHub does not need access to Jenkins port 8080 because this project uses Poll SCM instead of webhooks.

4. Poll SCM vs Webhook

This project uses Poll SCM.

Poll SCM

Jenkins periodically checks the GitHub repository for new commits.

Jenkinsfile configuration:

groovy
triggers {
    pollSCM('H/2 * * * *')
}


This schedules repository checks approximately every two minutes.

When Jenkins detects a new commit:

Jenkins checks out the latest code.
Jenkinsfile executes.
Application validation runs.
Ansible deployment is triggered.
Application is deployed on both managed nodes.
Webhook

A webhook works differently.

GitHub directly sends a notification to Jenkins whenever a new commit is pushed.

Poll SCM	Webhook
Jenkins checks GitHub	GitHub notifies Jenkins
Periodic checking	Event-based notification
No public Jenkins endpoint required	Requires an accessible webhook endpoint
Used in this project	Not used in this project
PHASE 1: Infrastructure Setup
5. Create Docker Network

Create a custom Docker network.

bash
docker network create devops-net


This network allows containers to communicate using Docker DNS names.

Our containers:

jenkins
ansible-controller
target-node1
target-node2

For example, the Ansible Controller can access the managed nodes using:

bash
ssh ansible@target-node1
ssh ansible@target-node2

6. Create Project Directory

Create the project directory on AlmaLinux.

bash
sudo mkdir -p /opt/devops-lab

sudo chown -R $USER:$USER /opt/devops-lab

cd /opt/devops-lab


Create the required directories.

bash
mkdir -p jenkins/ssh
mkdir -p ansible/ssh
mkdir -p ansible/controller
mkdir -p ansible/target

PHASE 2: Docker Infrastructure
7. Docker Compose Architecture

We use Docker Compose to manage four containers.

text
docker-compose.yml
        |
        +---- Jenkins
        |
        +---- Ansible Controller
        |
        +---- Target Node 1
        |
        +---- Target Node 2


The services share the Docker network devops-net.

Important configuration requirements:

Jenkins dashboard exposed on port 8080.
Target Node 1 application exposed on port 8081.
Target Node 2 application exposed on port 8082.
Ansible Controller and target nodes communicate internally.
Ansible project directory mounted correctly.
Persistent Jenkins data volume.

Start the containers:

bash
docker compose up -d


Check container status:

bash
docker compose ps


View logs:

bash
docker compose logs

Retrieve Jenkins Initial Admin Password
bash
docker exec jenkins \
cat /var/jenkins_home/secrets/initialAdminPassword


Access Jenkins:

text
http://localhost:8080

8. SSH Configuration for Ansible and Managed Nodes

Ansible uses SSH to communicate with managed nodes.

We use SSH key-based authentication instead of passwords.

There are two keys:

Private key: Stored in the Ansible Controller.
Public key: Installed on both managed nodes.
Generate Ansible SSH Key

On the AlmaLinux VM:

bash
cd /opt/devops-lab

ssh-keygen -t ed25519 \
-f ansible/ssh/id_ed25519 \
-N "" \
-C "ansible-lab"


Copy the public key:

bash
cp ansible/ssh/id_ed25519.pub \
ansible/ssh/authorized_keys


Set permissions:

bash
chmod 600 ansible/ssh/id_ed25519

chmod 644 ansible/ssh/id_ed25519.pub

chmod 644 ansible/ssh/authorized_keys


Security: The private key must never be committed to GitHub.

9. Target Node Docker Image

Create a Dockerfile for the target nodes.

The image should:

Use AlmaLinux 9.
Install OpenSSH Server.
Install Python.
Create an ansible user.
Configure the public SSH key.
Disable password authentication.
Generate SSH host keys.
Start SSH automatically.

Both managed nodes use the same image.

Important: The target containers must run sshd through a correctly configured startup command.

Do not override the SSH startup command with:

yaml
command: sleep infinity


Otherwise, the SSH service will not start.

10. Ansible Controller Docker Image

Create the Ansible Controller Dockerfile.

Required packages:

Ansible Core
OpenSSH client
OpenSSH server (needed later for Jenkins connectivity)
Python 3
sudo

The controller contains:

text
Ansible Controller
       |
       +--- Ansible Core
       |
       +--- SSH Client
       |
       +--- SSH Server
       |
       +--- Python
       |
       +--- Inventory
       |
       +--- Playbooks


Build and start the images:

bash
docker compose config

docker compose up -d --build ansible target1 target2


Check the containers:

bash
docker compose ps

11. Configure SSH Host Keys

Register the target nodes' SSH host keys inside the Ansible Controller.

bash
docker exec ansible-controller bash -lc '
mkdir -p /root/.ssh
touch /root/.ssh/known_hosts
chmod 700 /root/.ssh
chmod 600 /root/.ssh/known_hosts

ssh-keyscan -H target-node1 target-node2 \
>> /root/.ssh/known_hosts
'


For a trusted setup, verify the fingerprints against the actual host keys before accepting them.

Check:

bash
docker exec ansible-controller \
cat /root/.ssh/known_hosts


Test SSH connectivity:

bash
docker exec -it ansible-controller bash


Inside the controller:

bash
ssh -i /ansible/ssh/id_ed25519 \
ansible@target-node1


Repeat for target-node2.

12. Configure Ansible Inventory

Create:

text
ansible/inventory.ini


Example:

ini
[webservers]
target-node1 ansible_host=target-node1 ansible_user=ansible
target-node2 ansible_host=target-node2 ansible_user=ansible

[webservers:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_private_key_file=/ansible/ssh/id_ed25519


Test connectivity from inside the controller:

bash
ansible all \
-i /ansible/inventory.ini \
-m ping


Expected result:

text
target-node1 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}

target-node2 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}


This confirms that the Ansible Controller can communicate with both managed nodes.

PHASE 3: NGINX Deployment Using Ansible
13. Create Ansible Playbook

Create:

text
ansible/deploy.yml


The playbook performs the following operations:

Task	Description
Install Nginx	Installs Nginx on both nodes
Deploy application	Copies HTML application
Start Nginx	Starts the web server
Verify website	Checks HTTP response
Display result	Confirms deployment
Example Playbook
yaml
---
- name: Deploy Nginx Application
  hosts: webservers
  become: true

  tasks:

    - name: Install Nginx
      ansible.builtin.dnf:
        name: nginx
        state: present

    - name: Deploy application
      ansible.builtin.copy:
        src: /tmp/devops-lab-index.html
        dest: /usr/share/nginx/html/index.html
        owner: root
        group: root
        mode: '0644'

    - name: Check if Nginx is running
      ansible.builtin.command: pgrep -x nginx
      register: nginx_process
      changed_when: false
      failed_when: false

    - name: Remove stale Nginx PID file
      ansible.builtin.file:
        path: /run/nginx.pid
        state: absent
      when: nginx_process.rc != 0

    - name: Start Nginx
      ansible.builtin.command: nginx
      when: nginx_process.rc != 0

    - name: Verify website
      ansible.builtin.uri:
        url: http://127.0.0.1/
        status_code: 200


Note: These containers do not use systemd. Therefore, Nginx is started directly using the nginx command.

The PID check prevents unnecessary restarts and removes stale PID files when Nginx is not running.

Execute Playbook

Enter the controller:

bash
docker exec -it ansible-controller bash


Inside the controller:

bash
ansible-playbook \
-i /ansible/inventory.ini \
/ansible/deploy.yml

Verify Nginx
bash
ansible webservers \
-i /ansible/inventory.ini \
-m command \
-a "nginx -v"

Verify Hostnames
bash
ansible webservers \
-i /ansible/inventory.ini \
-m command \
-a "hostname"

Test Application from AlmaLinux VM
bash
curl http://localhost:8081

curl http://localhost:8082


Both should return the deployed HTML page.

Access from the Windows browser:

text
http://localhost:8081
http://localhost:8082


The Vagrantfile must forward ports 8081 and 8082 to the corresponding VM ports.

PHASE 4: GitHub and Jenkins Integration
14. Create GitHub Repository

Create a GitHub repository:

text
devops-lab-app/
│
├── app/
│   └── index.html
│
├── Jenkinsfile
│
└── README.md

Application Code

Create:

text
app/index.html


Example:

HTML
<!DOCTYPE html>
<html>
<head>
    <title>DevOps CI/CD Project</title>
</head>
<body>
    <h1>Welcome to DevOps CI/CD Pipeline!</h1>
    <p>Deployed automatically using Jenkins and Ansible.</p>
</body>
</html>


Push the project to GitHub.

15. Jenkins Plugin Installation

Open:

text
http://localhost:8080


Navigate to:

text
Manage Jenkins → Plugins


Install and verify the following plugins:

Plugin	Purpose
Git	GitHub repository checkout
Pipeline	Jenkins pipeline execution
Credentials	Secure credential storage
SSH Agent	SSH authentication during pipeline
16. Create Jenkins Pipeline Job

Navigate:

text
Jenkins Dashboard
      |
      +--- New Item
              |
              +--- devops-lab-pipeline
              |
              +--- Pipeline


Configure the Pipeline section:

Setting	Value
Definition	Pipeline script from SCM
SCM	Git
Repository URL	GitHub HTTPS repository URL
Branch Specifier	*/main
Script Path	Jenkinsfile

Save the configuration.

Jenkins will retrieve the Jenkinsfile directly from GitHub.

PHASE 5: Jenkins to Ansible SSH Integration
17. Understand SSH Communication

There are two separate SSH connections in our architecture.

Connection	Authentication
Jenkins → Ansible Controller	Jenkins SSH key
Ansible Controller → Target Nodes	Ansible SSH key

We use separate SSH keys for better security and easier troubleshooting.

18. Generate Jenkins to Ansible SSH Key

On the AlmaLinux VM:

bash
cd /opt/devops-lab

mkdir -p jenkins/ssh

ssh-keygen -t ed25519 \
-f jenkins/ssh/jenkins_to_ansible \
-N "" \
-C "jenkins-to-ansible"


Set permissions:

bash
chmod 600 jenkins/ssh/jenkins_to_ansible

chmod 644 jenkins/ssh/jenkins_to_ansible.pub


Copy the public key:

bash
cp jenkins/ssh/jenkins_to_ansible.pub \
ansible/ssh/jenkins_to_ansible.pub


The private key stays with Jenkins. The public key is installed on the Ansible Controller.

19. Configure Deploy User on Ansible Controller

The Ansible Controller requires a dedicated user for Jenkins SSH access.

Create a deploy user.

The controller Dockerfile should:

Install Ansible Core.
Install OpenSSH server and client.
Create the deploy user.
Install Jenkins public key in authorized_keys.
Configure SSH permissions.
Generate SSH host keys.
Configure restricted passwordless sudo for Ansible playbook execution.
Example Dockerfile Configuration
dockerfile
FROM almalinux:9

RUN dnf install -y epel-release \
    && dnf install -y \
       ansible-core \
       openssh-clients \
       openssh-server \
       sudo \
       python3 \
    && dnf clean all

RUN useradd -m -s /bin/bash deploy \
    && mkdir -p /home/deploy/.ssh \
    && echo "deploy ALL=(root) NOPASSWD: /usr/bin/ansible-playbook" \
       > /etc/sudoers.d/deploy \
    && chmod 440 /etc/sudoers.d/deploy

COPY ssh/jenkins_to_ansible.pub /tmp/jenkins.pub

RUN install -o deploy -g deploy -m 600 \
    /tmp/jenkins.pub \
    /home/deploy/.ssh/authorized_keys \
    && chown deploy:deploy /home/deploy/.ssh \
    && chmod 700 /home/deploy/.ssh \
    && ssh-keygen -A \
    && mkdir -p /run/sshd

WORKDIR /ansible

EXPOSE 22

CMD ["/usr/sbin/sshd", "-D", "-e"]


The controller should permit SSH access for the deploy user.

Important SSH Configuration

Check:

bash
docker exec ansible-controller \
sshd -T | grep allowusers


Expected:

text
allowusers deploy


If an SSH configuration file contains:

text
AllowUsers ansible


Update the actual configuration file to permit deploy.

For example:

bash
sed -i 's/^AllowUsers ansible/AllowUsers deploy/' \
/etc/ssh/sshd_config.d/00-lab.conf


Make this change permanent in the Docker build configuration.

20. Rebuild Ansible Controller
bash
cd /opt/devops-lab

docker compose up -d --build ansible


Verify:

bash
docker compose ps


Check SSH:

bash
docker exec ansible-controller ss -tlnp


Check deploy user:

bash
docker exec ansible-controller id deploy


Check Ansible playbook:

bash
docker exec ansible-controller \
sh -c 'command -v ansible-playbook'


Expected:

text
/usr/bin/ansible-playbook

21. Configure Jenkins Credentials

Open:

text
http://localhost:8080


Navigate:

text
Manage Jenkins
      |
      +--- Credentials
              |
              +--- System
                      |
                      +--- Global credentials


Click Add Credentials.

Configure:

Field	Value
Kind	SSH Username with private key
Scope	Global
ID	jenkins-to-ansible
Username	deploy
Private Key	Enter directly
Description	Jenkins to Ansible SSH

Retrieve the private key on AlmaLinux:

bash
cat /opt/devops-lab/jenkins/ssh/jenkins_to_ansible


Paste the complete private key into the Jenkins credentials field.

Security: Never upload this private key to GitHub or share it publicly.

22. Configure Jenkins SSH Host Verification

Jenkins must trust the Ansible Controller's SSH host key.

Create the SSH directory:

bash
docker exec jenkins bash -c \
'mkdir -p /var/jenkins_home/.ssh && chmod 700 /var/jenkins_home/.ssh'


Collect the controller host key:

bash
docker exec ansible-controller \
ssh-keyscan -t ed25519 ansible-controller \
> /tmp/ansible-hostkey


Verify its fingerprint through a trusted channel before installing it.

Copy to Jenkins:

bash
docker cp /tmp/ansible-hostkey \
jenkins:/var/jenkins_home/.ssh/known_hosts


Set ownership and permissions:

bash
docker exec -u 0 jenkins bash -c \
'chown jenkins:jenkins /var/jenkins_home/.ssh/known_hosts && chmod 600 /var/jenkins_home/.ssh/known_hosts'


Check the Jenkins SSH client:

bash
docker exec jenkins ssh -V

PHASE 6: Jenkins CI/CD Pipeline
23. Update Ansible Playbook

Previously, our Ansible playbook created HTML content directly.

In a real CI/CD pipeline, the application should come from GitHub.

Therefore, Jenkins checks out the application and transfers the HTML file to the Ansible Controller.

Update the website deployment task in ansible/deploy.yml:

yaml
- name: Deploy application from Jenkins
  ansible.builtin.copy:
    src: /tmp/devops-lab-index.html
    dest: /usr/share/nginx/html/index.html
    owner: root
    group: root
    mode: '0644'


The application deployment source is now the GitHub repository.

24. Create Jenkinsfile

Create or update the Jenkinsfile in the GitHub repository.

groovy
pipeline {

    agent any

    triggers {
        pollSCM('H/2 * * * *')
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
                echo 'GitHub checkout successful'
            }
        }

        stage('Build') {
            steps {
                sh '''
                    test -f app/index.html
                    echo "Application build successful"
                '''
            }
        }

        stage('Test') {
            steps {
                sh '''
                    grep -q "Welcome" app/index.html
                    echo "Application test passed"
                '''
            }
        }

        stage('Deploy to Ansible') {
            steps {

                sshagent(credentials: ['jenkins-to-ansible']) {

                    sh '''
                        scp -o BatchMode=yes \
                            app/index.html \
                            deploy@ansible-controller:/tmp/devops-lab-index.html

                        ssh -o BatchMode=yes \
                            deploy@ansible-controller \
                            "sudo /usr/bin/ansible-playbook \
                            -i /ansible/inventory.ini \
                            /ansible/deploy.yml"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'Application deployed successfully!'
        }

        failure {
            echo 'CI/CD Pipeline failed!'
        }
    }
}

Jenkinsfile Explanation
Stage	Description
Checkout	Retrieves latest GitHub code
Build	Checks whether index.html exists
Test	Validates application content
Deploy to Ansible	Transfers application and executes playbook
Post	Displays pipeline success or failure
Important Commands

SCP

Transfers the application from Jenkins to the Ansible Controller.

bash
scp app/index.html \
deploy@ansible-controller:/tmp/devops-lab-index.html


SSH

Executes the remote deployment command.

bash
ssh deploy@ansible-controller


Ansible Playbook

Deploys the application on both managed nodes.

bash
sudo /usr/bin/ansible-playbook \
-i /ansible/inventory.ini \
/ansible/deploy.yml

PHASE 7: Troubleshooting and Issues Resolved

During implementation, we encountered several issues. Below are the problems, root causes, and solutions.

Issue 1: Ansible Controller Could Not Connect to Target Nodes

Problem:

SSH connection to the target nodes failed.

Investigation:

Checked SSH server status:

bash
docker logs target-node1

docker exec target-node1 ss -tlnp


Root Cause:

The target containers were not running the SSH server.

Solution:

Rebuilt the target images:

bash
docker compose build --no-cache target1 target2


Recreated containers:

bash
docker compose up -d --force-recreate target1 target2


Verified SSH:

bash
docker exec target-node1 ss -tlnp

Issue 2: Docker Compose Overrode SSH Startup Command

Problem:

SSH connection returned:

text
Connection refused


Root Cause:

Docker Compose contained:

yaml
command: sleep infinity


This overrode the Dockerfile's SSH startup command.

Therefore, sshd was not running.

Solution:

Removed:

yaml
command: sleep infinity


Recreated target containers:

bash
docker compose up -d --force-recreate target1 target2


Verified:

bash
docker logs target-node1


Lesson: Always verify the container's actual startup command and ensure required services are running.

Issue 3: Same Host Port Assigned to Both Target Containers

Problem:

Both target containers were configured with the same host port.

This caused port conflicts.

Solution:

Configured separate host ports:

text
Target Node 1 → 8081
Target Node 2 → 8082


Also verified the corresponding Vagrant port forwarding configuration.

Issue 4: Ansible Volume Was Not Mounted Correctly

Problem:

Ansible could not find the inventory or playbook files.

Root Cause:

The Docker Compose volume mapping was incorrect.

Solution:

Corrected the volume mapping:

yaml
volumes:
  - ./ansible:/ansible


Verified:

bash
docker exec ansible-controller \
ls -la /ansible


Now inventory and playbook files were accessible inside the controller.

Issue 5: Nginx Was Not Running

Problem:

The Nginx application was not accessible.

Root Cause:

Nginx was not running inside the target containers. Stale PID files could also prevent startup.

Solution:

Checked the actual process:

bash
pgrep -x nginx


Removed stale PID files when Nginx was not running:

bash
rm -f /run/nginx.pid


Started Nginx:

bash
nginx


The Ansible playbook was also updated to check the running process before starting Nginx.

Lesson: Docker containers do not automatically provide systemd service management.

Issue 6: Website Was Not Accessible from Windows Browser

Problem:

The website was not accessible through:

text
http://localhost:8081
http://localhost:8082


Investigation:

First tested from inside the AlmaLinux VM:

bash
curl http://localhost:8081

curl http://localhost:8082


Root Cause:

Vagrant port forwarding was not configured correctly.

Solution:

Added port forwarding for:

Host port 8081 to VM port 8081.
Host port 8082 to VM port 8082.

After confirming the VM-side tests, accessed the websites from Windows.

Lesson: First verify application access from inside the VM, then troubleshoot host-to-VM networking.

Issue 7: Jenkins to Ansible SSH Authentication Failed

Problem:

Jenkins reported:

text
Permission denied (publickey,gssapi-keyex,gssapi-with-mic).


Investigation:

Verified:

Public and private key fingerprints.
authorized_keys file.
SSH directory permissions.
SSH server status.
SSH port 22.
SSH username restrictions.

Commands:

bash
ssh-keygen -lf jenkins/ssh/jenkins_to_ansible.pub

docker exec ansible-controller \
cat /home/deploy/.ssh/authorized_keys

docker exec ansible-controller \
sshd -T | grep allowusers


Root Cause:

The SSH configuration contained:

text
AllowUsers ansible


However, Jenkins was connecting using:

text
deploy@ansible-controller


The SSH server was rejecting the deploy user.

Solution:

Updated the actual configuration file:

text
/etc/ssh/sshd_config.d/00-lab.conf


Changed:

text
AllowUsers ansible


To:

text
AllowUsers deploy


Verified:

bash
docker exec ansible-controller \
sshd -T | grep allowusers


Expected:

text
allowusers deploy


Made the fix permanent in the Dockerfile.

Lesson: Always check the effective SSH configuration using sshd -T. Restrictions can exist in additional SSH configuration files.

Issue 8: Jenkins SSH Host Key Verification

Problem:

Jenkins could not verify the Ansible Controller's SSH identity.

Root Cause:

The Ansible Controller's host key was missing from Jenkins' known_hosts.

Solution:

Collected the host key:

bash
docker exec ansible-controller \
ssh-keyscan -t ed25519 ansible-controller \
> /tmp/ansible-hostkey


Verified the fingerprint and copied it into Jenkins:

bash
docker cp /tmp/ansible-hostkey \
jenkins:/var/jenkins_home/.ssh/known_hosts


Fixed ownership:

bash
docker exec -u 0 jenkins bash -c \
'chown jenkins:jenkins /var/jenkins_home/.ssh/known_hosts && chmod 600 /var/jenkins_home/.ssh/known_hosts'


Lesson: SSH authentication and SSH host verification are two different things. Both must work.

Issue 9: Ansible Controller Could Not Connect to Target Nodes Due to Host Key Verification Failed

Problem:

Jenkins successfully connected to the Ansible Controller, but Ansible could not connect to the managed nodes.

Error:

text
Host key verification failed.


Root Cause:

The target nodes' SSH host keys were missing from the Ansible Controller's known_hosts.

Our Jenkins deployment command uses sudo, so Ansible runs under root and uses root's SSH configuration.

Solution:

First, verify the target host-key fingerprints:

bash
docker exec target-node1 \
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub

docker exec target-node2 \
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub


Collect target host keys:

bash
docker exec ansible-controller \
ssh-keyscan -t ed25519 target-node1 target-node2


Compare fingerprints before trusting the scanned keys.

Add the verified keys to root's known_hosts:

bash
docker exec -u root ansible-controller bash -c '
mkdir -p /root/.ssh
chmod 700 /root/.ssh

ssh-keyscan -t ed25519 target-node1 target-node2 \
>> /root/.ssh/known_hosts

chmod 600 /root/.ssh/known_hosts
'


Verify:

bash
docker exec -u root ansible-controller \
cat /root/.ssh/known_hosts


Test connectivity:

bash
docker exec ansible-controller sudo ansible all \
-i /ansible/inventory.ini \
-m ping


Expected:

text
target-node1 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}

target-node2 | SUCCESS => {
    "changed": false,
    "ping": "pong"
}


Lesson: Every SSH connection requires both successful authentication and trusted host-key verification.

PHASE 8: Final Verification
25. Verify All Containers

On AlmaLinux:

bash
docker compose ps


All four containers should be running.

26. Verify Ansible Connectivity
bash
docker exec ansible-controller sudo ansible all \
-i /ansible/inventory.ini \
-m ping


Both target nodes should return:

text
"ping": "pong"

27. Verify Nginx
bash
docker exec ansible-controller sudo ansible webservers \
-i /ansible/inventory.ini \
-m command \
-a "nginx -v"


Both servers should return their Nginx version.

28. Verify Application

From the AlmaLinux VM:

bash
curl http://localhost:8081

curl http://localhost:8082


From the Windows browser:

text
http://localhost:8081
http://localhost:8082


Both websites should display:

text
Welcome to DevOps CI/CD Pipeline!

29. Verify Jenkins Pipeline

Open:

text
http://localhost:8080


Navigate to:

text
devops-lab-pipeline


Check the Console Output.

Expected stages:

text
Started by an SCM change

[Pipeline] Checkout
GitHub checkout successful

[Pipeline] Build
Application build successful

[Pipeline] Test
Application test passed

[Pipeline] Deploy to Ansible

SSH connection successful

Ansible playbook execution successful

Application deployed successfully!

Finished: SUCCESS

30. Complete CI/CD Workflow

The final workflow is:

text
1. Developer updates application code
                  |
                  v
2. Developer pushes code to GitHub
                  |
                  v
3. Jenkins Poll SCM checks repository
                  |
                  v
4. Jenkins detects new commit
                  |
                  v
5. Jenkins checks out latest code
                  |
                  v
6. Build stage executes
                  |
                  v
7. Test stage executes
                  |
                  v
8. Jenkins connects to Ansible
                  |
                  v
9. SCP transfers index.html
                  |
                  v
10. SSH triggers Ansible playbook
                  |
                  v
11. Ansible connects to Target 1 and 2
                  |
                  v
12. Nginx application is deployed
                  |
                  v
13. Both websites become accessible
                  |
                  v
14. Jenkins reports SUCCESS

31. Security Considerations

Security is an important part of this architecture.

Use SSH key-based authentication instead of passwords.
Keep private SSH keys out of GitHub.
Store Jenkins credentials in Jenkins Credentials Store.
Use separate SSH keys for Jenkins-to-Ansible and Ansible-to-target communication.
Verify SSH host fingerprints before adding keys to known_hosts.
Use a dedicated deploy user instead of root SSH access.
Restrict sudo permissions to the required Ansible deployment command.
Avoid publicly exposing Jenkins.
Keep Docker containers on a dedicated network.
Use persistent Docker volumes for Jenkins data.
Review container privileges and resource limits before production deployment.

Note: This is a learning/lab environment. Production environments should also use managed secrets, stronger SSH key lifecycle management, least-privilege permissions, and controlled network access.

32. Important Commands Cheat Sheet
Task	Command
Start containers	docker compose up -d
Rebuild containers	docker compose up -d --build
Stop containers	docker compose down
Check containers	docker compose ps
View logs	docker compose logs
Jenkins password	docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
Enter Ansible	docker exec -it ansible-controller bash
Test Ansible	ansible all -i /ansible/inventory.ini -m ping
Execute playbook	ansible-playbook -i /ansible/inventory.ini /ansible/deploy.yml
Check Nginx	ansible webservers -i /ansible/inventory.ini -m command -a "nginx -v"
Check SSH server	docker exec ansible-controller ss -tlnp
Check SSH restrictions	docker exec ansible-controller sshd -T
Test website 1	curl http://localhost:8081
Test website 2	curl http://localhost:8082
Check Jenkins logs	docker logs jenkins
Check Ansible logs	docker logs ansible-controller
33. Project Outcome

Successfully designed and implemented an end-to-end CI/CD architecture using Jenkins, GitHub, Ansible, Docker, and AlmaLinux 9.

The implementation demonstrates:

Multi-container infrastructure using Docker Compose.
GitHub source code integration.
Automated code checkout using Jenkins.
Periodic repository monitoring using Poll SCM.
Application validation through Jenkins stages.
Secure Jenkins-to-Ansible SSH integration.
Ansible configuration management.
Automated deployment to multiple managed nodes.
Nginx web server configuration.
Troubleshooting of Docker networking, SSH authentication, host-key verification, and application accessibility.
Final Result

When a developer pushes a new application version to GitHub, Jenkins detects the change and automatically deploys the updated application to both Nginx-managed nodes through Ansible.

Author's Note

This project was implemented step by step on an AlmaLinux 9 virtual machine using Oracle VirtualBox and Vagrant.

The troubleshooting section documents real implementation challenges and their solutions, making this repository useful as both a hands-on DevOps project and a practical learning reference.
