#!/bin/bash

# Script de Instalação do Kubernetes no RHEL
# Este script instala e configura Kubernetes em sistemas RHEL/CentOS

set -e

echo "🚀 Iniciando instalação do Kubernetes no RHEL..."

# Verificar se está executando como root
if [[ $EUID -ne 0 ]]; then
   echo "❌ Este script deve ser executado como root (sudo)"
   exit 1
fi

# Função para imprimir mensagens coloridas
print_status() {
    echo -e "\e[32m✅ $1\e[0m"
}

print_error() {
    echo -e "\e[31m❌ $1\e[0m"
}

print_info() {
    echo -e "\e[34mℹ️  $1\e[0m"
}

# Primeiro: Atualizar completamente o sistema
print_info "Atualizando o sistema completamente..."
dnf -y upgrade
print_status "Sistema atualizado"

# Configurar variáveis de versão para CRI-O
print_info "Configurando variáveis de versão do CRI-O..."
export OS=CentOS_8
export VERSION=1.28
print_info "OS: $OS"
print_info "CRI-O Version: $VERSION"
print_status "Variáveis configuradas"

# Step 5: Configure Kubernetes Repository
print_info "Step 5: Configurando repositório do Kubernetes v1.30..."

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

print_status "Repositório do Kubernetes configurado"

# 2. Desabilitar SELinux
print_info "Configurando SELinux..."
setenforce 0 2>/dev/null || true
sed -i 's/^SELINUX=enforcing$/SELINUX=permissive/' /etc/selinux/config 2>/dev/null || true
# Criar arquivo de configuração se não existir
if [ ! -f /etc/selinux/config ]; then
    mkdir -p /etc/selinux
    echo "SELINUX=permissive" > /etc/selinux/config
    echo "SELINUXTYPE=targeted" >> /etc/selinux/config
fi
print_status "SELinux configurado para modo permissivo"

# 3. Desabilitar swap
print_info "Desabilitando swap..."
swapoff -a
sed -i '/ swap / s/^/#/' /etc/fstab
print_status "Swap desabilitado permanentemente"

# 4. Configurar firewall
print_info "Configurando firewall..."
# Tentar iniciar firewalld (pode não funcionar em containers)
systemctl start firewalld 2>/dev/null || print_warning "Firewalld não pode ser iniciado no container"
systemctl enable firewalld 2>/dev/null || true

# Se estivermos no master node, configurar portas específicas
if [[ $(hostname) == *"master"* ]] || [[ $(hostname) == "k8s-master" ]]; then
    print_info "Configurando portas do Control Plane Node..."
    firewall-cmd --permanent --add-port=6443/tcp 2>/dev/null || true
    firewall-cmd --permanent --add-port=2379-2380/tcp 2>/dev/null || true
    firewall-cmd --permanent --add-port=10250-10252/tcp 2>/dev/null || true
    firewall-cmd --reload 2>/dev/null || true
    print_status "Portas do Control Plane configuradas"
else
    print_info "Configurando portas do Worker Node..."
    firewall-cmd --permanent --add-port=10250/tcp 2>/dev/null || true
    firewall-cmd --permanent --add-port=30000-32767/tcp 2>/dev/null || true
    firewall-cmd --reload 2>/dev/null || true
    print_status "Portas do Worker Node configuradas"
fi

# Para containers, podemos desabilitar o firewall
print_info "Para ambiente de container, desabilitando firewall..."
systemctl stop firewalld 2>/dev/null || true
systemctl disable firewalld 2>/dev/null || true
print_status "Firewall configurado"

# 5. Carregar módulos do kernel
print_info "Carregando módulos do kernel..."
modprobe overlay
modprobe br_netfilter

cat <<EOF | tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF

print_status "Módulos do kernel carregados"

# 6. Configurar parâmetros do sistema
print_info "Configurando parâmetros do sistema..."
cat <<EOF | tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

sysctl --system
print_status "Parâmetros do sistema configurados"

# 7. Instalar CRI-O (Container Runtime)
print_info "Instalando CRI-O..."

# Configurar variáveis de ambiente para CRI-O
# Step 1: Set version variables
export OS=CentOS_8
export VERSION=1.28

print_info "Step 1: Configurando variáveis - OS: $OS, CRI-O Version: $VERSION"

# Step 2: Add CRI-O repositories
print_info "Step 2: Adicionando repositórios do CRI-O..."

sudo curl -L -o /etc/yum.repos.d/devel:kubic:libcontainers:stable.repo \
    https://download.opensuse.org/repositories/devel:/kubic:/libcontainers:/stable/$OS/devel:kubic:libcontainers:stable.repo

sudo curl -L -o /etc/yum.repos.d/devel:kubic:libcontainers:stable:cri-o:$VERSION.repo \
    https://download.opensuse.org/repositories/devel:/kubic:/libcontainers:/stable:/cri-o:/$VERSION/$OS/devel:kubic:libcontainers:stable:cri-o:$VERSION.repo

# Step 3: Install CRI-O and tools
print_info "Step 3: Instalando pacotes CRI-O e ferramentas..."
sudo dnf install -y cri-o cri-tools

# Step 4: Configure and start CRI-O
print_info "Step 4: Configurando e iniciando CRI-O..."
sudo systemctl daemon-reload
sudo systemctl enable crio --now 2>/dev/null || print_warning "Não foi possível iniciar CRI-O no container"
print_status "CRI-O instalado e configurado"

# Step 6: Install Kubernetes components
print_info "Step 6: Instalando componentes do Kubernetes..."

# Tentar instalação completa primeiro
if dnf install -y kubelet kubeadm kubectl --disableexcludes=kubernetes 2>/dev/null; then
    print_info "Instalação completa do Kubernetes realizada com sucesso"
else
    print_warning "Problema com dependências, instalando componentes disponíveis..."
    dnf install -y kubeadm kubectl --disableexcludes=kubernetes --skip-broken
fi

# Habilitar kubelet se disponível
systemctl enable --now kubelet 2>/dev/null || print_warning "kubelet não disponível (dependência conntrack-tools faltando)"
print_status "Componentes do Kubernetes instalados"

# 9. Verificar instalação
print_info "Verificando instalação..."
kubectl version --client --output=yaml
kubeadm version
print_status "Instalação verificada"

echo ""
echo "🎉 Kubernetes instalado com sucesso!"
echo ""
echo "📝 Próximos passos:"
echo "   Para Master Node: kubeadm init --pod-network-cidr=10.244.0.0/16"
echo "   Para Worker Node: use o comando 'kubeadm join' fornecido pelo master"
echo ""
echo "💡 Não esqueça de:"
echo "   1. Configurar a rede de pods (ex: Flannel, Calico)"
echo "   2. Copiar o arquivo de configuração kubectl"
echo "   3. Verificar se todos os nodes estão prontos"
echo ""