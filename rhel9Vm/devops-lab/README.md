OS - Almalinux9
Tools-
oracle virtual box
vagrant

Step1: Login in vm (alma linux)
excute the provide script
first change the file permission make it excutable
chmod 755 filename.sh

===================
Detailed architecture dia

is architecture ko hum major 4 layer mai divide karenge
1. Developer and source code layer
Role: 
Github - Source code management
Here we will save our application code, jenkins and ansible files

2.CI/CD automation layer
Role:
Jenkins automation engine
jenkins docker container ky andar run karega
hum jenkins ko github repo se connect karenge
POLL SCM KAISE KAAM KAREGA
jenkins periodically github ko check karega
means jenkins har 2 min mai check karega github repo par koi new commit toh nhi aya
agr new commit mila:
jenkins latest code pull karega
jenkinsfile execute hogi
application build hogi
tests execute honge
ansible deployment trigger hogi

note: 
webhook: Github jenkins ko notify karta hai
Poll SCM: jenkins khud github repo ko check karta hai

3.Ansible controller
Ansible configuration management
Ansible controller jenkins se deployemnt instruction lega or target nodes par configure karega
Ansible controller bhi docker container hoga
isemai install karenge:
ansible core
openssh client
pyhton 
git(if needed)
ansible ka kaam:
Remote servers se ssh connection bnana
package install karna
service configure karna
application deployment karna 
configure automate karna
ansible all -i inventory.ini -m ping
agar dono server reachable hai, to successfull response milega

4.Managed nodes
Target1:/ Target2:
ssh enabled
python
application deployment
ye hamare managed servers honge
Ansible controller in dono servers par ssh ke through connect karega

phase1:
Infrastructure setup:
step1: docker network
docker network create devops-net
Ex -
jenkins
ansible-controller
target-node1
target-node2
Ansible controller target-node1 aur target-node2 ko DNS names se access kar payega.
step2: project directory
sudo mkdir -p /opt/devops-lab
sudo chown -R $USER:$USER /opt/devops-lab
cd /opt/devops-lab
mkdir -p jenkins ansible
step3: Docker compose
is file se hum ek sath charo container launch karenge
docker-compose.yml
        |
        ├── Jenkins
        |
        ├── Ansible Controller
        |
        ├── Target Node 1
        |
        └── Target Node 2
step4: 
Jenkins Poll SCM configuration
Jab hum Jenkins pipeline create karenge, Jenkinsfile mein ye configuration add karenge:
Ismein pollSCM Git repository ko approximately har 2 minutes mein check karega.

Note: Jenkins job ko Pipeline from SCM se configure karenge, taaki Jenkinsfile GitHub repository se load ho.

step5:
Security aur networking kaise manage hogi?
Ye important DevOps concept hai.
Communication	Protocol	Purpose
Jenkins → GitHub	HTTPS (443)	Git polling and checkout
Jenkins → Ansible	SSH (22)	Trigger playbook
Ansible → Target 1	SSH (22)	Remote configuration
Ansible → Target 2	SSH (22)	Remote configuration
Windows → Jenkins	HTTP (8080)	Jenkins dashboard

Hum Jenkins dashboard ko Windows browser mein access karenge:
http://localhost:8080


GitHub ko port 8080 access karne ki zaroorat nahi hogi.

Security considerations:
- SSH keys use karenge, passwords nahi.
- Jenkins credentials store mein private keys rakhenge.
- Jenkins ko publicly expose nahi karenge.
- Jenkins root privileges ko initial learning ke baad remove karne ka plan rakhenge.

phase2:
first step build docker compose file 
inlcuding containers
jenkins
ansible controller 
target1
target2

After building docker compose file-
run :
docker compose up -d
docker compose ps
now we to extract jenkins passwd
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword

step 2:
ssh configuration (Ansible controller + Target nodes)
SH ka concept samjho
Hum SSH key-based authentication use karenge.

Ismein do keys hoti hain:
- Private key: Ansible controller ke paas rahegi.
- Public key: Dono target servers par install hogi.
cd /opt/devops-lab

mkdir -p ansible/ssh

ssh-keygen -t ed25519 \
-f ansible/ssh/id_ed25519 \
-N "" \
-C "ansible-lab"

Security: Private key sirf controller mein rahegi. Public key dono target nodes mein share hogi.
cp ansible/ssh/id_ed25519.pub ansible/ssh/authorized_keys

chmod 600 ansible/ssh/id_ed25519
chmod 644 ansible/ssh/id_ed25519.pub
chmod 644 ansible/ssh/authorized_keys

Target docker file: New image creation
Is Dockerfile mein:
- OpenSSH server install hoga.
- Python install hoga.
- ansible naam ka user create hoga.
- Public key authorized_keys mein install hogi.
- SSH password authentication disable hogi.
- SSH server automatically start hoga.
Hum isi image ko Target Node 1 aur Target Node 2 dono ke liye use karenge.

Ansible contraoller image createion:
is image mein:
- Ansible Core install hoga.
- SSH client install hoga.
- Python install hoga.
- Controller continuously running rahega.

Ansible inventory configure:
inventory main dono managed servers ki details hongi

now rebuild the image
docker compose config
docker compose up -d --build ansible target1 target2

SSH connectivity test karo
Ab controller container mein SSH host keys register karo:
docker exec ansible-controller bash -lc \
'mkdir -p /root/.ssh && ssh-keyscan -H target-node1 target-node2 >> /root/.ssh/known_hosts'
docker exec -it ansible-controller bash

from inside the ansible controller:
ssh test:
ssh -i ssh/id_ed25519 ansible@target-node1

issue: controller was not reachable to target

fix of issue:
first rebuild the image:
docker compose build --no-cache target1 target2
Recreate containers:
docker compose up -d --force-recreate target1 target2
docker exec target-node1 ss -tlnp

docker logs target-node1

2nd issue:
1. Docker Compose had `command: sleep infinity`, overriding the Dockerfile's SSH startup command.
2. Consequently, SSH (`sshd`) was not running on `target-node1` and `target-node2`, causing Connection refused.
3. Fix: Remove `command: sleep infinity` from both target services and recreate them using `docker compose up -d --force-recreate target1 target2`.

ansible -i /ansible/inventory.ini webservers -m ping

Step3: Ansible Playbook se Nginx deployment
Our goal: Ek hi Ansible command execute karke dono target nodes par Nginx install karna aur ek sample website deploy karna.

issue3:
by mistake port for both the target container were same

=======================================================================
automate this tomorrow in target docker file and ansible controller

docker exec ansible-controller bash -lc '
mkdir -p /root/.ssh
touch /root/.ssh/known_hosts
chmod 700 /root/.ssh
chmod 600 /root/.ssh/known_hosts

ssh-keyscan -H target-node1 target-node2 >> /root/.ssh/known_hosts
'
docker exec ansible-controller cat /root/.ssh/known_hosts
=======================================================================
ansible playbook create:
Is Playbook mein kya ho raha hai?
Task	Explanation
Install Nginx	Dono nodes par Nginx install
Create website	HTML file create
Start Nginx	Web server start
Verify website	HTTP 200 response check
Display result	Deployment confirmation

Important: Hum Docker containers mein systemd use nahi kar rahe. Isliye Nginx ko directly nginx command se start karenge. creates condition ki wajah se playbook repeat karne par already-running Nginx dobara start nahi hoga.

playbook execute karo 
docker exec -it ansible-controller bash
ansible-playbook \
-i /ansible/inventory.ini \
/ansible/deploy.yml

issue4: in docker-compose file ansible volume was not mounted correctly 

issue5: Nginx was not running in the Docker target containers, and stale PID files could prevent it from starting.
Fix: Used `pgrep -x nginx` to check the actual process, removed stale `/run/nginx.pid` files, and started Nginx only when it was not running.

issue6: we are not able to do localhost:8081
we are not to access website , we opened the port on vagrant file 8081 and 8082

Agar browser se website open nahi hoti, pehle VM ke andar ye test karo:
curl http://localhost:8081
curl http://localhost:8082

VM ke andar dono successful hone par application deployment sahi hai.
7. Verify deployment using Ansible
Controller ke andar ye command execute karo:
ansible webservers -i /ansible/inventory.ini \
-m command -a "nginx -v"


Nginx version dono servers se return honi chahiye.

Ek aur useful command:
ansible webservers -i /ansible/inventory.ini \
-m command -a "hostname"


Isse dono managed nodes identify ho jayenge.

Next phase3: Jenkins + GitHub integration.
GitHub Integration with Jenkins (Without ngrok)
Hamari requirement:
Jab bhi developer GitHub par code push kare, Jenkins automatically detect kare aur pipeline execute kare.
Hum Poll SCM use karenge, webhook nahi.