#!/bin/bash

# Script para configurar firewall para Kubernetes
# Este script configura as portas necessárias para um cluster Kubernetes

echo "🔥 Configurando firewall para Kubernetes..."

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

print_warning() {
    echo -e "\e[33m⚠️  $1\e[0m"
}

# Detectar tipo de node baseado no hostname
NODE_TYPE="worker"
if [[ $(hostname) == *"master"* ]] || [[ $(hostname) == "k8s-master" ]]; then
    NODE_TYPE="master"
fi

print_info "Detectado como: $NODE_TYPE node"

# Verificar se firewalld está disponível
if command -v firewall-cmd &> /dev/null; then
    print_info "firewalld detectado, configurando regras..."
    
    # Iniciar firewalld se não estiver rodando
    systemctl start firewalld 2>/dev/null || print_warning "Não foi possível iniciar firewalld"
    systemctl enable firewalld 2>/dev/null || true
    
    if [[ "$NODE_TYPE" == "master" ]]; then
        print_info "Configurando portas do Control Plane Node..."
        
        # Portas do Control Plane
        firewall-cmd --permanent --add-port=6443/tcp || print_error "Falha ao configurar porta 6443"
        firewall-cmd --permanent --add-port=2379-2380/tcp || print_error "Falha ao configurar portas etcd"
        firewall-cmd --permanent --add-port=10250-10252/tcp || print_error "Falha ao configurar portas kubelet/scheduler/controller"
        
        print_info "Portas configuradas:"
        print_info "  - 6443/tcp: Kubernetes API Server"
        print_info "  - 2379-2380/tcp: etcd client/peer"
        print_info "  - 10250/tcp: kubelet API"
        print_info "  - 10251/tcp: kube-scheduler"
        print_info "  - 10252/tcp: kube-controller-manager"
        
    else
        print_info "Configurando portas do Worker Node..."
        
        # Portas específicas do Worker Node
        firewall-cmd --permanent --add-port=10250/tcp || print_error "Falha ao configurar porta 10250"
        firewall-cmd --permanent --add-port=30000-32767/tcp || print_error "Falha ao configurar range NodePort"
        
        print_info "Portas configuradas:"
        print_info "  - 10250/tcp: kubelet API"
        print_info "  - 30000-32767/tcp: NodePort Services range"
        
        # Verificar se as regras foram aplicadas
        print_info "Verificando regras aplicadas..."
        firewall-cmd --list-ports | grep -E "(10250|30000)" || print_warning "Algumas regras podem não ter sido aplicadas"
    fi
    
    # Recarregar configurações
    print_info "Recarregando configurações do firewall..."
    firewall-cmd --reload || print_error "Falha ao recarregar firewall"
    
    # Listar portas abertas
    print_info "Portas abertas no firewall:"
    firewall-cmd --list-ports
    
    print_status "Firewall configurado com sucesso!"
    
else
    print_warning "firewalld não está disponível (normal em containers)"
    print_info "Documentando regras necessárias..."
    
    # Criar arquivo de documentação
    if [[ "$NODE_TYPE" == "master" ]]; then
        cat > /etc/kubernetes-firewall-rules.txt << EOF
# Kubernetes Control Plane Firewall Rules
# Execute estes comandos em um ambiente com firewalld:

sudo firewall-cmd --permanent --add-port=6443/tcp      # Kubernetes API Server
sudo firewall-cmd --permanent --add-port=2379-2380/tcp # etcd client/peer
sudo firewall-cmd --permanent --add-port=10250-10252/tcp # kubelet, scheduler, controller-manager
sudo firewall-cmd --reload

# Portas detalhadas:
# 6443/tcp    - Kubernetes API Server
# 2379/tcp    - etcd client requests
# 2380/tcp    - etcd peer communication
# 10250/tcp   - kubelet API
# 10251/tcp   - kube-scheduler
# 10252/tcp   - kube-controller-manager
EOF
    else
        cat > /etc/kubernetes-firewall-rules.txt << EOF
# Kubernetes Worker Node Firewall Rules
# Execute estes comandos em um ambiente com firewalld:

sudo firewall-cmd --permanent --add-port=10250/tcp        # kubelet API
sudo firewall-cmd --permanent --add-port=30000-32767/tcp  # NodePort Services
sudo firewall-cmd --reload

# Portas detalhadas:
# 10250/tcp       - kubelet API
# 30000-32767/tcp - NodePort Services range
EOF
    fi
    
    print_status "Regras documentadas em /etc/kubernetes-firewall-rules.txt"
fi

# Verificar se o Docker está configurado para aceitar tráfego
print_info "Verificando configuração do Docker para iptables..."
if command -v docker &> /dev/null; then
    docker info | grep -i iptables || print_warning "Docker pode precisar de configuração de iptables"
fi

echo ""
print_status "Configuração de firewall para Kubernetes concluída!"
print_info "Em produção, certifique-se de que apenas as portas necessárias estão abertas."
print_info "Considere usar network policies do Kubernetes para segurança adicional."
echo ""