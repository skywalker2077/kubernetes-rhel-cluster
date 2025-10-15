# Script PowerShell para gerenciar o cluster Kubernetes no Windows
# Uso: .\manage-cluster.ps1 <comando>

param(
    [Parameter(Mandatory=$true)]
    [string]$Command,
    [string]$JoinCommand = ""
)

function Write-Status {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ️  $Message" -ForegroundColor Blue
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

switch ($Command.ToLower()) {
    "build" {
        Write-Info "🔨 Construindo as imagens Docker..."
        docker-compose build
    }
    "up" {
        Write-Info "🚀 Subindo o cluster Kubernetes..."
        docker-compose up -d
    }
    "down" {
        Write-Info "🛑 Parando o cluster..."
        docker-compose down
    }
    "master" {
        Write-Info "🎯 Entrando no Master Node..."
        docker-compose exec rhel-master bash
    }
    "worker1" {
        Write-Info "👷 Entrando no Worker Node 1..."
        docker-compose exec rhel-worker1 bash
    }
    "worker2" {
        Write-Info "👷 Entrando no Worker Node 2..."
        docker-compose exec rhel-worker2 bash
    }
    "install-k8s" {
        Write-Info "☸️ Instalando Kubernetes no Master Node..."
        docker-compose exec rhel-master bash -c "chmod +x /home/developer/install-kubernetes.sh && /home/developer/install-kubernetes.sh"
    }
    "upgrade-all" {
        Write-Info "🔄 Atualizando todos os servidores..."
        Write-Info "Atualizando Master Node..."
        docker-compose exec rhel-master bash -c "dnf -y upgrade"
        Write-Info "Atualizando Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "dnf -y upgrade"
        Write-Info "Atualizando Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "dnf -y upgrade"
        Write-Status "✅ Todos os servidores atualizados!"
    }
    "disable-swap" {
        Write-Info "🔄 Desabilitando swap em todos os servidores..."
        Write-Info "Desabilitando swap no Master Node..."
        docker-compose exec rhel-master bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        Write-Info "Desabilitando swap no Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        Write-Info "Desabilitando swap no Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "swapoff -a 2>/dev/null || true; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
        Write-Status "✅ Swap desabilitado em todos os servidores!"
    }
    "configure-selinux" {
        Write-Info "🔄 Configurando SELinux em todos os servidores..."
        Write-Info "Configurando SELinux no Master Node..."
        docker-compose exec rhel-master bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        Write-Info "Configurando SELinux no Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        Write-Info "Configurando SELinux no Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config; echo 'SELINUXTYPE=targeted' >> /etc/selinux/config"
        Write-Status "✅ SELinux configurado para modo permissivo em todos os servidores!"
    }
    "configure-firewall" {
        Write-Info "🔥 Configurando firewall em todos os servidores..."
        Write-Info "Documentando regras do Control Plane no Master Node..."
        docker-compose exec rhel-master bash -c "echo '# Kubernetes Control Plane Ports' > /etc/kubernetes-firewall-rules.txt; echo '6443/tcp - Kubernetes API Server' >> /etc/kubernetes-firewall-rules.txt; echo '2379-2380/tcp - etcd' >> /etc/kubernetes-firewall-rules.txt; echo '10250-10252/tcp - kubelet, scheduler, controller-manager' >> /etc/kubernetes-firewall-rules.txt"
        Write-Info "Documentando regras dos Worker Nodes..."
        docker-compose exec rhel-worker1 bash -c "echo '# Kubernetes Worker Node Ports' > /etc/kubernetes-firewall-rules.txt; echo '10250/tcp - kubelet' >> /etc/kubernetes-firewall-rules.txt; echo '30000-32767/tcp - NodePort Services' >> /etc/kubernetes-firewall-rules.txt"
        docker-compose exec rhel-worker2 bash -c "echo '# Kubernetes Worker Node Ports' > /etc/kubernetes-firewall-rules.txt; echo '10250/tcp - kubelet' >> /etc/kubernetes-firewall-rules.txt; echo '30000-32767/tcp - NodePort Services' >> /etc/kubernetes-firewall-rules.txt"
        Write-Status "✅ Regras de firewall documentadas (firewalld não disponível em containers)!"
        Write-Info "Para produção, execute: firewall-cmd --permanent --add-port=<porta>/tcp"
    }
    "configure-worker-firewall" {
        Write-Info "🔥 Configurando firewall específico dos Worker Nodes..."
        Write-Info "Worker Node 1 - Configurando portas kubelet e NodePort..."
        docker-compose exec rhel-worker1 bash -c "echo 'sudo firewall-cmd --permanent --add-port=10250/tcp' > /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --permanent --add-port=30000-32767/tcp' >> /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --reload' >> /etc/worker-firewall-commands.txt"
        Write-Info "Worker Node 2 - Configurando portas kubelet e NodePort..."
        docker-compose exec rhel-worker2 bash -c "echo 'sudo firewall-cmd --permanent --add-port=10250/tcp' > /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --permanent --add-port=30000-32767/tcp' >> /etc/worker-firewall-commands.txt; echo 'sudo firewall-cmd --reload' >> /etc/worker-firewall-commands.txt"
        Write-Status "✅ Comandos de firewall para Worker Nodes documentados!"
        Write-Info "Comandos salvos em /etc/worker-firewall-commands.txt em cada worker"
    }
    "setup-master" {
        Write-Info "🎯 Configurando Master Node..."
        docker-compose exec --user developer rhel-master bash -c "chmod +x /home/developer/setup-master.sh && /home/developer/setup-master.sh"
    }
    "setup-worker1" {
        if ([string]::IsNullOrEmpty($JoinCommand)) {
            Write-Error "❌ Comando join necessário!"
            Write-Host "Uso: .\manage-cluster.ps1 setup-worker1 -JoinCommand 'kubeadm join ...'"
            exit 1
        }
        Write-Info "👷 Configurando Worker Node 1..."
        docker-compose exec rhel-worker1 bash -c "chmod +x /home/developer/setup-worker.sh && /home/developer/setup-worker.sh $JoinCommand"
    }
    "setup-worker2" {
        if ([string]::IsNullOrEmpty($JoinCommand)) {
            Write-Error "❌ Comando join necessário!"
            Write-Host "Uso: .\manage-cluster.ps1 setup-worker2 -JoinCommand 'kubeadm join ...'"
            exit 1
        }
        Write-Info "👷 Configurando Worker Node 2..."
        docker-compose exec rhel-worker2 bash -c "chmod +x /home/developer/setup-worker.sh && /home/developer/setup-worker.sh $JoinCommand"
    }
    "kubectl" {
        Write-Info "☸️ Executando kubectl no Master Node..."
        $kubectlArgs = $args[1..($args.Length-1)] -join " "
        docker-compose exec --user developer rhel-master kubectl $kubectlArgs
    }
    "logs" {
        if ([string]::IsNullOrEmpty($JoinCommand)) {
            Write-Info "📋 Visualizando logs do Master Node..."
            docker-compose logs -f rhel-master
        } else {
            Write-Info "📋 Visualizando logs do $JoinCommand..."
            docker-compose logs -f $JoinCommand
        }
    }
    "status" {
        Write-Info "📊 Status do cluster..."
        docker-compose ps
        Write-Host ""
        Write-Info "☸️ Status dos nodes Kubernetes..."
        try {
            docker-compose exec --user developer rhel-master kubectl get nodes 2>$null
        } catch {
            Write-Host "Kubernetes não configurado ainda"
        }
    }
    "restart" {
        Write-Info "🔄 Reiniciando o cluster..."
        docker-compose restart
    }
    "clean" {
        Write-Info "🧹 Limpando o ambiente..."
        docker-compose down -v
        docker system prune -f
    }
    default {
        Write-Host "Uso: .\manage-cluster.ps1 <comando> [opções]"
        Write-Host ""
        Write-Host "Comandos disponíveis:"
        Write-Host "  build        - Constrói as imagens Docker"
        Write-Host "  up           - Sobe o cluster em background"
        Write-Host "  down         - Para e remove o cluster"
        Write-Host "  master       - Entra no Master Node com bash"
        Write-Host "  worker1      - Entra no Worker Node 1 com bash"
        Write-Host "  worker2      - Entra no Worker Node 2 com bash"
        Write-Host "  upgrade-all  - Atualiza todos os servidores (dnf upgrade)"
        Write-Host "  disable-swap - Desabilita swap em todos os servidores"
        Write-Host "  configure-selinux - Configura SELinux para modo permissivo"
        Write-Host "  configure-firewall - Documenta regras de firewall necessárias"
        Write-Host "  configure-worker-firewall - Configura firewall específico dos Workers"
        Write-Host "  install-k8s  - Instala Kubernetes no Master Node"
        Write-Host "  setup-master - Configura o Master Node"
        Write-Host "  setup-worker1 -JoinCommand 'join-cmd' - Configura Worker Node 1"
        Write-Host "  setup-worker2 -JoinCommand 'join-cmd' - Configura Worker Node 2"
        Write-Host "  kubectl <args> - Executa kubectl no Master Node"
        Write-Host "  logs [node]  - Mostra os logs do cluster ou node específico"
        Write-Host "  status       - Mostra o status do cluster e nodes K8s"
        Write-Host "  restart      - Reinicia o cluster"
        Write-Host "  clean        - Remove tudo e limpa o ambiente"
        Write-Host ""
        Write-Host "Exemplos de uso:"
        Write-Host "  .\manage-cluster.ps1 build"
        Write-Host "  .\manage-cluster.ps1 up"
        Write-Host "  .\manage-cluster.ps1 install-k8s"
        Write-Host "  .\manage-cluster.ps1 setup-master"
        Write-Host "  .\manage-cluster.ps1 kubectl get nodes"
        Write-Host "  .\manage-cluster.ps1 setup-worker1 -JoinCommand 'kubeadm join ...'"
    }
}