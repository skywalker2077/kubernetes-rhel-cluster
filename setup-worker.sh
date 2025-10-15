#!/bin/bash

# Script para configurar Worker Node do Kubernetes
# Execute este script nos nodes que serão workers

set -e

echo "👷 Configurando Worker Node do Kubernetes..."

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

# Verificar se o comando join foi fornecido
if [ $# -eq 0 ]; then
    print_error "Comando join não fornecido!"
    echo ""
    echo "Uso: $0 'kubeadm join <master-ip>:6443 --token <token> --discovery-token-ca-cert-hash <hash>'"
    echo ""
    echo "💡 Obtenha o comando join executando no master node:"
    echo "   kubeadm token create --print-join-command"
    exit 1
fi

JOIN_COMMAND="$*"

print_info "Comando join recebido: $JOIN_COMMAND"

# Verificar se kubelet está rodando
print_info "Verificando status do kubelet..."
systemctl is-active kubelet || {
    print_error "kubelet não está rodando. Execute primeiro o script install-kubernetes.sh"
    exit 1
}

print_status "kubelet está rodando"

# Executar join no cluster
print_info "Juntando ao cluster Kubernetes..."
eval "$JOIN_COMMAND"

print_status "Worker node adicionado ao cluster com sucesso!"

# Verificar status do node
print_info "Verificando status do node..."
systemctl status kubelet --no-pager -l

echo ""
print_status "Worker Node configurado com sucesso! 🎉"
echo ""
print_info "Para verificar se o node foi adicionado, execute no master:"
echo "   kubectl get nodes"
echo ""
print_info "Para verificar logs do kubelet:"
echo "   journalctl -xeu kubelet"
echo ""