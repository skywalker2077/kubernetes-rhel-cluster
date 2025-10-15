#!/bin/bash

# Script para gerenciar o cluster Kubernetes no Docker

case "$1" in
    "build")
        echo "🔨 Construindo as imagens Docker..."
        docker-compose build
        ;;
    "up")
        echo "🚀 Subindo o cluster Kubernetes..."
        docker-compose up -d
        ;;
    "down")
        echo "🛑 Parando o cluster..."
        docker-compose down
        ;;
    "master")
        echo "🎯 Entrando no Master Node..."
        docker-compose exec rhel-master bash
        ;;
    "worker1")
        echo "� Entrando no Worker Node 1..."
        docker-compose exec rhel-worker1 bash
        ;;
    "worker2")
        echo "👷 Entrando no Worker Node 2..."
        docker-compose exec rhel-worker2 bash
        ;;
    "install-k8s")
        echo "☸️ Instalando Kubernetes no Master Node..."
        docker-compose exec rhel-master bash -c "chmod +x /home/developer/install-kubernetes.sh && /home/developer/install-kubernetes.sh"
        ;;
    "upgrade-all")
        echo "🔄 Atualizando todos os servidores..."
        echo "Atualizando Master Node..."
        docker-compose exec rhel-master bash -c "dnf -y upgrade"
        echo "Atualizando Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "dnf -y upgrade"
        echo "Atualizando Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "dnf -y upgrade"
        echo "✅ Todos os servidores atualizados!"
        ;;
    "disable-swap")
        echo "🔄 Desabilitando swap em todos os servidores..."
        echo "Desabilitando swap no Master Node..."
        docker-compose exec rhel-master bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        echo "Desabilitando swap no Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        echo "Desabilitando swap no Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        echo "✅ Swap desabilitado em todos os servidores!"
        ;;
    "configure-selinux")
        echo "🔄 Configurando SELinux em todos os servidores..."
        echo "Configurando SELinux no Master Node..."
        docker-compose exec rhel-master bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        echo "Configurando SELinux no Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        echo "Configurando SELinux no Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        echo "✅ SELinux configurado para modo permissivo em todos os servidores!"
        ;;
    "configure-firewall")
        echo "🔥 Configurando firewall em todos os servidores..."
        echo "Documentando regras do Control Plane no Master Node..."
        docker-compose exec rhel-master bash -c "echo '# Kubernetes Control Plane Ports' > /etc/kubernetes-firewall-rules.txt; echo '6443/tcp - Kubernetes API Server' >> /etc/kubernetes-firewall-rules.txt; echo '2379-2380/tcp - etcd' >> /etc/kubernetes-firewall-rules.txt; echo '10250-10252/tcp - kubelet, scheduler, controller-manager' >> /etc/kubernetes-firewall-rules.txt"
        echo "Documentando regras dos Worker Nodes..."
        docker-compose exec rhel-worker1 bash -c "echo '# Kubernetes Worker Node Ports' > /etc/kubernetes-firewall-rules.txt; echo '10250/tcp - kubelet' >> /etc/kubernetes-firewall-rules.txt; echo '30000-32767/tcp - NodePort Services' >> /etc/kubernetes-firewall-rules.txt"
        docker-compose exec rhel-worker2 bash -c "echo '# Kubernetes Worker Node Ports' > /etc/kubernetes-firewall-rules.txt; echo '10250/tcp - kubelet' >> /etc/kubernetes-firewall-rules.txt; echo '30000-32767/tcp - NodePort Services' >> /etc/kubernetes-firewall-rules.txt"
        echo "✅ Regras de firewall documentadas (firewalld não disponível em containers)!"
        echo "Para produção, execute: firewall-cmd --permanent --add-port=<porta>/tcp"
        ;;
    "configure-worker-firewall")
        echo "🔥 Configurando firewall específico dos Worker Nodes..."
        echo "Worker Node 1 - Configurando portas kubelet e NodePort..."
        docker-compose exec rhel-worker1 bash -c "echo 'sudo firewall-cmd --permanent --add-port=10250/tcp' > /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --permanent --add-port=30000-32767/tcp' >> /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --reload' >> /etc/worker-firewall-commands.txt"
        echo "Worker Node 2 - Configurando portas kubelet e NodePort..."
        docker-compose exec rhel-worker2 bash -c "echo 'sudo firewall-cmd --permanent --add-port=10250/tcp' > /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --permanent --add-port=30000-32767/tcp' >> /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --reload' >> /etc/worker-firewall-commands.txt"
        echo "✅ Comandos de firewall para Worker Nodes documentados!"
        echo "Comandos salvos em /etc/worker-firewall-commands.txt em cada worker"
        ;;
    "setup-master")
        echo "🎯 Configurando Master Node..."
        docker-compose exec --user developer rhel-master bash -c "chmod +x /home/developer/setup-master.sh && /home/developer/setup-master.sh"
        ;;
    "setup-worker1")
        if [ -z "$2" ]; then
            echo "❌ Comando join necessário!"
            echo "Uso: $0 setup-worker1 'kubeadm join ...'"
            exit 1
        fi
        echo "👷 Configurando Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "chmod +x /home/developer/setup-worker.sh && /home/developer/setup-worker.sh $2"
        ;;
    "setup-worker2")
        if [ -z "$2" ]; then
            echo "❌ Comando join necessário!"
            echo "Uso: $0 setup-worker2 'kubeadm join ...'"
            exit 1
        fi
        echo "👷 Configurando Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "chmod +x /home/developer/setup-worker.sh && /home/developer/setup-worker.sh $2"
        ;;
    "kubectl")
        echo "☸️ Executando kubectl no Master Node..."
        shift
        docker-compose exec --user developer rhel-master kubectl "$@"
        ;;
    "logs")
        if [ -z "$2" ]; then
            echo "📋 Visualizando logs do Master Node..."
            docker-compose logs -f rhel-master
        else
            echo "📋 Visualizando logs do $2..."
            docker-compose logs -f "$2"
        fi
        ;;
    "status")
        echo "📊 Status do cluster..."
        docker-compose ps
        echo ""
        echo "☸️ Status dos nodes Kubernetes..."
        docker-compose exec --user developer rhel-master kubectl get nodes 2>/dev/null || echo "Kubernetes não configurado ainda"
        ;;
    "restart")
        echo "🔄 Reiniciando o cluster..."
        docker-compose restart
        ;;
    "clean")
        echo "🧹 Limpando o ambiente..."
        docker-compose down -v
        docker system prune -f
        ;;
    *)
        echo "Uso: $0 {build|up|down|master|worker1|worker2|install-k8s|setup-master|setup-worker1|setup-worker2|kubectl|logs|status|restart|clean}"
        echo ""
        echo "Comandos disponíveis:"
        echo "  build        - Constrói as imagens Docker"
        echo "  up           - Sobe o cluster em background"
        echo "  down         - Para e remove o cluster"
        echo "  master       - Entra no Master Node com bash"
        echo "  worker1      - Entra no Worker Node 1 com bash"
        echo "  worker2      - Entra no Worker Node 2 com bash"
        echo "  upgrade-all  - Atualiza todos os servidores (dnf upgrade)"
        echo "  disable-swap - Desabilita swap em todos os servidores"
        echo "  configure-selinux - Configura SELinux para modo permissivo"
        echo "  configure-firewall - Documenta regras de firewall necessárias"
        echo "  configure-worker-firewall - Configura firewall específico dos Workers"
        echo "  install-k8s  - Instala Kubernetes no Master Node"
        echo "  setup-master - Configura o Master Node"
        echo "  setup-worker1 'join-cmd' - Configura Worker Node 1"
        echo "  setup-worker2 'join-cmd' - Configura Worker Node 2"
        echo "  kubectl <args> - Executa kubectl no Master Node"
        echo "  logs [node]  - Mostra os logs do cluster ou node específico"
        echo "  status       - Mostra o status do cluster e nodes K8s"
        echo "  restart      - Reinicia o cluster"
        echo "  clean        - Remove tudo e limpa o ambiente"
        echo ""
        echo "Exemplo de uso:"
        echo "  $0 build"
        echo "  $0 up"
        echo "  $0 install-k8s"
        echo "  $0 setup-master"
        echo "  $0 kubectl get nodes"
        exit 1
        ;;
esac