#!/bin/bash

# Script para configurar Master Node do Kubernetes
# Execute este script no node que será o master

set -e

echo "🎯 Configurando Master Node do Kubernetes..."

# Verificar se está executando como root
if [[ $EUID -eq 0 ]]; then
   echo "❌ Este script NÃO deve ser executado como root"
   echo "💡 Execute como usuário regular com sudo"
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

# Obter IP do servidor
SERVER_IP=$(hostname -I | awk '{print $1}')
if [ -z "$SERVER_IP" ] || [ "$SERVER_IP" = "127.0.0.1" ]; then
    SERVER_IP="172.25.0.10"  # IP padrão do master no docker-compose
fi
print_info "IP do servidor detectado: $SERVER_IP"

# 1. Inicializar cluster Kubernetes
print_info "Inicializando cluster Kubernetes..."
sudo kubeadm init \
    --pod-network-cidr=10.244.0.0/16 \
    --apiserver-advertise-address=$SERVER_IP \
    --control-plane-endpoint=$SERVER_IP

print_status "Cluster inicializado"

# 2. Configurar kubectl para usuário regular
print_info "Configurando kubectl..."
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

print_status "kubectl configurado"

# 3. Instalar CNI Plugin (Flannel)
print_info "Instalando plugin de rede Flannel..."
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

print_status "Flannel instalado"

# 4. Aguardar nodes ficarem prontos
print_info "Aguardando nodes ficarem prontos..."
sleep 30

# 5. Verificar status do cluster
print_info "Verificando status do cluster..."
kubectl get nodes
kubectl get pods --all-namespaces

# 6. Gerar comando para worker nodes
print_info "Gerando comando para worker nodes..."
JOIN_COMMAND=$(sudo kubeadm token create --print-join-command)

echo ""
echo "🎉 Master Node configurado com sucesso!"
echo ""
print_warning "IMPORTANTE: Salve o comando abaixo para usar nos worker nodes:"
echo ""
echo "================================================"
echo "$JOIN_COMMAND"
echo "================================================"
echo ""

# Salvar comando em arquivo
echo "$JOIN_COMMAND" > ~/k8s-join-command.txt
print_info "Comando salvo em: ~/k8s-join-command.txt"

echo ""
print_info "Próximos passos:"
echo "1. Execute o comando acima nos worker nodes"
echo "2. Instale o dashboard: kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/v2.7.0/aio/deploy/recommended.yaml"
echo "3. Verifique os nodes: kubectl get nodes"
echo ""

# Criar deployment de teste
print_info "Criando deployment de teste..."
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-test
spec:
  replicas: 2
  selector:
    matchLabels:
      app: nginx-test
  template:
    metadata:
      labels:
        app: nginx-test
    spec:
      containers:
      - name: nginx
        image: nginx:latest
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: nginx-test-service
spec:
  selector:
    app: nginx-test
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
      nodePort: 30080
  type: NodePort
EOF

print_status "Deployment de teste criado"
print_info "Acesse o nginx em: http://$SERVER_IP:30080"

echo ""
print_status "Setup do Master Node concluído! 🚀"