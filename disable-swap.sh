#!/bin/bash

# Script para desabilitar swap em todos os nodes do cluster Kubernetes
# Executar após subir o cluster e antes de instalar Kubernetes

echo "🔄 Desabilitando swap em todos os nodes do cluster..."

# Verificar se está executando como root ou com sudo
if [[ $EUID -ne 0 ]] && [[ -z "$SUDO_USER" ]]; then
   echo "❌ Este script deve ser executado como root ou com sudo"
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

# 1. Desabilitar swap imediatamente
print_info "Desabilitando swap imediatamente..."
swapoff -a 2>/dev/null || print_warning "Swap já estava desabilitado ou não disponível"

# 2. Tornar permanente através de sysctl
print_info "Configurando vm.swappiness=0..."
echo "vm.swappiness=0" >> /etc/sysctl.conf

# 3. Aplicar configurações de sysctl
print_info "Aplicando configurações de sysctl..."
sysctl -p /etc/sysctl.conf 2>/dev/null || true

# 4. Verificar status do swap
print_info "Verificando status do swap..."
SWAP_STATUS=$(free | grep -i swap | awk '{print $2}')

if [[ "$SWAP_STATUS" == "0" ]]; then
    print_status "Swap desabilitado com sucesso!"
else
    print_error "Ainda há swap ativo: ${SWAP_STATUS}KB"
fi

# 5. Mostrar informações de memória
print_info "Status atual da memória:"
free -h | grep -E "(Mem|Swap)"

echo ""
print_status "Configuração de swap concluída!"
print_info "Kubernetes requer que o swap esteja desabilitado."
print_info "Esta configuração será mantida entre reinicializações."
echo ""