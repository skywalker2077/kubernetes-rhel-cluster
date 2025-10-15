# Guia de Instalação do Kubernetes no RHEL

Este guia fornece instruções passo a passo para instalar e configurar um cluster Kubernetes no Red Hat Enterprise Linux (RHEL).

## 📋 Pré-requisitos

### Requisitos de Hardware
- **Master Node**: Mínimo 2 CPUs, 2GB RAM, 20GB de espaço em disco
- **Worker Nodes**: Mínimo 1 CPU, 1GB RAM, 10GB de espaço em disco
- **Recomendado**: 2+ CPUs, 4GB+ RAM por node

### Requisitos de Sistema
- RHEL 8 ou superior
- Acesso root ou sudo
- Conectividade de rede entre todos os nodes
- Portas abertas (ver seção de rede)

### Topologia Sugerida
```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Master Node   │    │  Worker Node 1  │    │  Worker Node 2  │
│   k8s-master    │    │   k8s-worker1   │    │   k8s-worker2   │
│  172.25.0.10    │    │  172.25.0.11    │    │  172.25.0.12    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

**IPs Atuais do Ambiente Container:**
- **Master Node**: `172.25.0.10` (k8s-master)
- **Worker Node 1**: `172.25.0.11` (k8s-worker1)  
- **Worker Node 2**: `172.25.0.12` (k8s-worker2)
- **Rede**: `172.25.0.0/16` (kubernets_default)

## 🔧 Preparação do Sistema (Todos os Nodes)

### 1. Atualizar Completamente o Sistema
```bash
# CRÍTICO: Sempre atualizar o sistema antes de instalar Kubernetes
sudo dnf -y upgrade
sudo dnf update -y
```

### 2. Configurar Hostnames
```bash
# No Master Node
sudo hostnamectl set-hostname k8s-master

# No Worker Node 1
sudo hostnamectl set-hostname k8s-worker1

# No Worker Node 2
sudo hostnamectl set-hostname k8s-worker2
```

### 3. Configurar /etc/hosts
Adicione em todos os nodes:
```bash
sudo cat >> /etc/hosts << EOF
172.25.0.10 k8s-master
172.25.0.11 k8s-worker1
172.25.0.12 k8s-worker2
EOF
```

**Nota**: No ambiente container, estes IPs são atribuídos automaticamente pelo Docker Compose.

### 4. Desabilitar SELinux
```bash
# Desabilitar SELinux imediatamente
sudo setenforce 0

# Tornar a configuração permanente
sudo sed -i 's/^SELINUX=enforcing$/SELINUX=permissive/' /etc/selinux/config

# Verificar status do SELinux
getenforce
```

### 5. Desabilitar Swap
```bash
# Desabilitar swap imediatamente
sudo swapoff -a

# Tornar a desabilitação permanente
sudo sed -i '/ swap / s/^/#/' /etc/fstab

# Verificar se swap foi desabilitado
free -h
```

### 6. Configurar Firewall
```bash
# Opção 1: Desabilitar firewall (para ambiente de teste)
sudo systemctl stop firewalld
sudo systemctl disable firewalld

# Opção 2: Configurar portas específicas (para produção)

# Control Plane Node (Master)
sudo firewall-cmd --permanent --add-port=6443/tcp
sudo firewall-cmd --permanent --add-port=2379-2380/tcp
sudo firewall-cmd --permanent --add-port=10250-10252/tcp
sudo firewall-cmd --reload

# Worker Nodes
sudo firewall-cmd --permanent --add-port=10250/tcp
sudo firewall-cmd --permanent --add-port=30000-32767/tcp
sudo firewall-cmd --reload

# Verificar portas abertas
sudo firewall-cmd --list-ports

# Verificar status do firewalld
sudo systemctl status firewalld
```

**Importante**: As portas dos Worker Nodes são:
- **10250/tcp**: kubelet API (obrigatória)
- **30000-32767/tcp**: Range de NodePort Services (para acesso externo)

## 🐳 Instalar Container Runtime (CRI-O)

### 1. Configurar Variáveis de Versão
```bash
# Definir variáveis para o sistema operacional e versão do CRI-O
export OS=CentOS_8
export VERSION=1.28

echo "OS: $OS"
echo "CRI-O Version: $VERSION"
```

### 2. Configurar Módulos do Kernel
```bash
sudo modprobe overlay
sudo modprobe br_netfilter

cat <<EOF | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
```

### 3. Configurar Parâmetros do Sistema
```bash
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sudo sysctl --system
```

### 4. Instalar CRI-O

#### Step 1: Set version variables
```bash
export OS=CentOS_8
export VERSION=1.28

echo "OS: $OS"
echo "CRI-O Version: $VERSION"
```

#### Step 2: Add CRI-O repositories
```bash
sudo curl -L -o /etc/yum.repos.d/devel:kubic:libcontainers:stable.repo \
    https://download.opensuse.org/repositories/devel:/kubic:/libcontainers:/stable/$OS/devel:kubic:libcontainers:stable.repo

sudo curl -L -o /etc/yum.repos.d/devel:kubic:libcontainers:stable:cri-o:$VERSION.repo \
    https://download.opensuse.org/repositories/devel:/kubic:/libcontainers:/stable:/cri-o:/$VERSION/$OS/devel:kubic:libcontainers:stable:cri-o:$VERSION.repo
```

#### Step 3: Install CRI-O and tools
```bash
sudo dnf install -y cri-o cri-tools
```

#### Step 4: Configure and start CRI-O
```bash
sudo systemctl daemon-reload
sudo systemctl enable crio --now

# Verificar status
sudo systemctl status crio
```

#### Step 5: Configure Kubernetes Repository
```bash
# RHEL doesn't include Kubernetes packages by default, so let's add Google's official repo
# This overwrites any existing configuration in /etc/yum.repos.d/kubernetes.repo

cat <<EOF | sudo tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/repodata/repomd.xml.key
exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni
EOF
```
```

## ☸️ Instalar Kubernetes

### 1. Configurar Repositório
```bash
cat <<EOF | sudo tee /etc/yum.repos.d/kubernetes.repo
[kubernetes]
name=Kubernetes
baseurl=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/
enabled=1
gpgcheck=1
gpgkey=https://pkgs.k8s.io/core:/stable:/v1.30/rpm/repodata/repomd.xml.key
exclude=kubelet kubeadm kubectl cri-tools kubernetes-cni
EOF
```

### 2. Instalar Componentes
```bash
# Step 6: Install Kubernetes components
sudo dnf install -y kubelet kubeadm kubectl --disableexcludes=kubernetes

# Se houver problema com dependências (conntrack-tools), use:
sudo dnf install -y kubeadm kubectl --disableexcludes=kubernetes --skip-broken

# Habilitar kubelet (quando disponível)
sudo systemctl enable --now kubelet
```

**Nota**: O kubelet pode requerer `conntrack-tools` que não está disponível no UBI. Em ambientes de produção, use RHEL completo ou CentOS.

## 🎯 Configurar Master Node

### Step 7: Inicializar Cluster Kubernetes
```bash
# Primeiro, verificar se o CRI-O está rodando
sudo systemctl start crio
sudo systemctl status crio

# Baixar imagens necessárias (opcional, mas recomendado)
sudo kubeadm config images pull --cri-socket=unix:///var/run/crio/crio.sock

# Inicializar cluster com CRI-O
sudo kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --apiserver-advertise-address=172.25.0.10 \
  --cri-socket=unix:///var/run/crio/crio.sock

# Aguardar a inicialização (pode levar alguns minutos)
```

**Configuração de Rede**: 
- Pod CIDR: `10.244.0.0/16` (compatível com Flannel)
- API Server: `172.25.0.10` (IP do container master)
- CRI Socket: `unix:///var/run/crio/crio.sock` (CRI-O runtime)

### Step 8: Configurar kubectl para usuário regular
```bash
# Opção 1: Configurar para usuário root (mais simples)
mkdir -p /root/.kube
sudo cp -i /etc/kubernetes/admin.conf /root/.kube/config
sudo chown root:root /root/.kube/config

# Opção 2: Configurar para usuário regular (produção)
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# Adicionar ao bashrc para persistir
echo "export KUBECONFIG=$HOME/.kube/config" >> ~/.bashrc
source ~/.bashrc

# Verificar configuração
kubectl config view
kubectl config current-context
kubectl version --client
```

### Step 8.1: Configurar Acesso Externo (Opcional)
```bash
# Copiar configuração para acesso externo
docker cp k8s-master:/etc/kubernetes/admin.conf ./kubeconfig-admin.conf

# No Windows PowerShell:
# $env:KUBECONFIG = "C:\caminho\para\kubeconfig-admin.conf"
# kubectl version --client

# No Linux/Mac:
# export KUBECONFIG=/caminho/para/kubeconfig-admin.conf
# kubectl version --client
```

**Configurações do kubectl**:
- **Current Context**: `kubernetes-admin@kubernetes`
- **Cluster**: `kubernetes` (https://172.25.0.10:6443)
- **User**: `kubernetes-admin` (certificado client)
- **Namespace padrão**: `default`

### Step 9: Instalar CNI Plugin (Flannel)
```bash
# Aplicar configuração do Flannel para comunicação entre pods
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

# Verificar se o pod do Flannel está rodando
kubectl get pods --all-namespaces
```

### Step 10: Verificar Status do Cluster
```bash
# Verificar nodes (deve mostrar master como Ready após CNI instalado)
kubectl get nodes

# Verificar pods do sistema
kubectl get pods --all-namespaces

# Verificar informações do cluster
kubectl cluster-info
```

## 💡 **Status da Implementação**

### ✅ **Componentes Configurados com Sucesso**
1. **Certificados PKI**: Gerados em `/etc/kubernetes/pki/`
2. **Configurações kubeconfig**: Criadas em `/etc/kubernetes/`
3. **Manifestos Static Pods**: Gerados em `/etc/kubernetes/manifests/`
4. **Configuração kubelet**: Criada em `/var/lib/kubelet/`

### ⚠️ **Limitações do Ambiente Container**
- **CRI-O**: Instalado mas não pode rodar com systemd
- **kubelet**: Não disponível (dependência conntrack-tools)
- **API Server**: Não inicia sem runtime de container ativo

### 🏗️ **Para Ambiente de Produção (RHEL/CentOS)**
```bash
# 1. Instalar dependências completas
sudo dnf install -y conntrack-tools

# 2. Iniciar serviços
sudo systemctl enable --now crio
sudo systemctl enable --now kubelet

# 3. Inicializar cluster (funcionará completamente)
sudo kubeadm init --pod-network-cidr=10.244.0.0/16
```

## 👷 Configurar Worker Nodes

### 1. Obter Token de Join
No Master Node:
```bash
kubeadm token create --print-join-command
```

### 2. Juntar ao Cluster
Nos Worker Nodes, execute o comando retornado:
```bash
sudo kubeadm join 172.25.0.10:6443 --token <token> \
    --discovery-token-ca-cert-hash sha256:<hash>
```

**Nota**: O IP `172.25.0.10` é o endereço do Master Node no ambiente container atual.

### 3. Verificar Nodes (no Master)
```bash
kubectl get nodes
```

## 🧪 Testar o Cluster

### 1. Deploy de Teste
```bash
kubectl create deployment nginx --image=nginx
kubectl expose deployment nginx --port=80 --type=NodePort
```

### 2. Verificar Deployment
```bash
kubectl get deployments
kubectl get pods
kubectl get services
```

### 3. Acessar Aplicação
```bash
kubectl get service nginx
# Acesse via http://<node-ip>:<node-port>

# Para ambiente Minikube (funcional):
minikube service nginx --url
# Exemplo: http://127.0.0.1:58737

# Para ambiente container (quando API server estiver ativo):
# http://172.25.0.10:<node-port>
```

## 📊 Comandos Úteis

### Verificar Status do Cluster
```bash
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods --all-namespaces
```

### Logs e Troubleshooting
```bash
# Logs do kubelet
sudo journalctl -xeu kubelet

# Logs de um pod
kubectl logs <pod-name>

# Descrever recursos
kubectl describe node <node-name>
kubectl describe pod <pod-name>
```

### Gerenciamento de Nodes
```bash
# Drenar um node
kubectl drain <node-name> --ignore-daemonsets

# Cordon/Uncordon um node
kubectl cordon <node-name>
kubectl uncordon <node-name>

# Remover um node
kubectl delete node <node-name>
```

## 🔧 Troubleshooting

### Problemas Comuns

#### Node "NotReady"
```bash
# Verificar status do kubelet
sudo systemctl status kubelet

# Verificar logs
sudo journalctl -xeu kubelet

# Reiniciar kubelet
sudo systemctl restart kubelet
```

#### Pods em "Pending"
```bash
# Verificar recursos
kubectl describe pod <pod-name>

# Verificar nodes
kubectl get nodes
kubectl describe nodes
```

#### Problemas de Rede
```bash
# Verificar CNI
kubectl get pods -n kube-system

# Verificar conectividade
ping <other-node-ip>
```

## 📚 Próximos Passos

1. **Instalar Dashboard**: `kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/v2.7.0/aio/deploy/recommended.yaml`
2. **Configurar Ingress Controller**: NGINX, Traefik, etc.
3. **Implementar Storage Classes**: NFS, Ceph, etc.
4. **Configurar Monitoring**: Prometheus, Grafana
5. **Implementar CI/CD**: ArgoCD, Tekton, etc.

## 🔐 Segurança

- Configure RBAC adequadamente
- Use Network Policies
- Implemente Pod Security Standards
- Configure certificados adequados
- Monitore logs de auditoria

## 🌐 **Ambientes de Cluster Disponíveis**

Este projeto oferece múltiplas opções para execução do Kubernetes:

### **1. Ambiente Container (RHEL-based)**
- **Master**: `172.25.0.10` (k8s-master)
- **Worker 1**: `172.25.0.11` (k8s-worker1)
- **Worker 2**: `172.25.0.12` (k8s-worker2)
- **Uso**: Desenvolvimento, aprendizado, testes de configuração
- **Status**: Configurado com certificados e manifests

### **2. Minikube (Local)**
- **Master**: `192.168.49.2` (minikube)
- **Acesso**: `kubectl` (contexto: minikube)
- **Uso**: Testes práticos, desenvolvimento de aplicações
- **Status**: Cluster totalmente funcional

### **3. Produção (Exemplo)**
- **Master**: `192.168.1.10` (exemplo para VMs físicas)
- **Worker 1**: `192.168.1.11`
- **Worker 2**: `192.168.1.12`
- **Uso**: Ambiente de produção real
- **Status**: Template/referência

### **Comandos para Alternar Contextos**
```bash
# Usar cluster customizado (quando funcional)
kubectl config use-context kubernetes-admin@kubernetes

# Usar Minikube
kubectl config use-context minikube

# Ver contextos disponíveis
kubectl config get-contexts
```

---

**📝 Nota**: Este guia é para ambiente de desenvolvimento/teste. Para produção, considere usar soluções gerenciadas como OpenShift ou implementar alta disponibilidade.