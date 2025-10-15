# 🚀 Quick Start - Kubernetes no RHEL

## Instalação Rápida

### 1. Construir e Subir o Cluster
```powershell
# No Windows PowerShell
.\manage-cluster.ps1 build
.\manage-cluster.ps1 up

# Ou no Git Bash (se disponível)
./manage-container.sh build
./manage-container.sh up
```

### 2. Atualizar Todos os Servidores (IMPORTANTE!)
```powershell
# Atualizar todos os nodes do cluster
docker-compose exec rhel-master bash -c "dnf -y upgrade"
docker-compose exec rhel-worker1 bash -c "dnf -y upgrade"
docker-compose exec rhel-worker2 bash -c "dnf -y upgrade"
```

### 3. Desabilitar Swap (OBRIGATÓRIO para Kubernetes!)
```powershell
# Desabilitar swap em todos os nodes
docker-compose exec rhel-master bash -c "swapoff -a; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
docker-compose exec rhel-worker1 bash -c "swapoff -a; echo 'vm.swappiness=0' >> /etc/sysctl.conf"
docker-compose exec rhel-worker2 bash -c "swapoff -a; echo 'vm.swappiness=0' >> /etc/sysctl.conf"

# Verificar se swap foi desabilitado
docker-compose exec rhel-master bash -c "free -h | grep -i swap"
```

### 4. Configurar SELinux (OBRIGATÓRIO para Kubernetes!)
```powershell
# Configurar SELinux para modo permissivo em todos os nodes
docker-compose exec rhel-master bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config"
docker-compose exec rhel-worker1 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config"
docker-compose exec rhel-worker2 bash -c "setenforce 0 2>/dev/null || true; mkdir -p /etc/selinux; echo 'SELINUX=permissive' > /etc/selinux/config"

# Verificar configuração
docker-compose exec rhel-master bash -c "cat /etc/selinux/config"
```

### 5. Configurar Firewall (Documentar regras necessárias)
```powershell
# Em ambiente de containers, apenas documentamos as regras necessárias

# Control Plane Node (Master) - Comandos para produção:
# sudo firewall-cmd --permanent --add-port=6443/tcp
# sudo firewall-cmd --permanent --add-port=2379-2380/tcp  
# sudo firewall-cmd --permanent --add-port=10250-10252/tcp
# sudo firewall-cmd --reload

# Worker Nodes - Comandos para produção:
# sudo firewall-cmd --permanent --add-port=10250/tcp
# sudo firewall-cmd --permanent --add-port=30000-32767/tcp
# sudo firewall-cmd --reload

# Portas explicadas:
# Master: 6443 (API), 2379-2380 (etcd), 10250-10252 (kubelet/scheduler/controller)
# Workers: 10250 (kubelet), 30000-32767 (NodePort Services)

# Comando para documentar automaticamente:
.\manage-cluster.ps1 configure-worker-firewall
```

### 6. Instalar Kubernetes no Master
```powershell
.\manage-cluster.ps1 install-k8s
```

### 7. Configurar Master Node
```powershell
.\manage-cluster.ps1 setup-master
```
⚠️ **IMPORTANTE**: Copie o comando `kubeadm join` que aparecerá no final!

### 8. Configurar Worker Nodes
```powershell
# Substitua <TOKEN> e <HASH> pelos valores reais
.\manage-cluster.ps1 setup-worker1 -JoinCommand "kubeadm join 172.25.0.10:6443 --token <TOKEN> --discovery-token-ca-cert-hash sha256:<HASH>"

.\manage-cluster.ps1 setup-worker2 -JoinCommand "kubeadm join 172.25.0.10:6443 --token <TOKEN> --discovery-token-ca-cert-hash sha256:<HASH>"
```

### 9. Verificar o Cluster
```powershell
.\manage-cluster.ps1 status
.\manage-cluster.ps1 kubectl get nodes
.\manage-cluster.ps1 kubectl get pods --all-namespaces
```

## 🎯 Teste Rápido

### Acessar Master Node
```powershell
.\manage-cluster.ps1 master
```

### Dentro do Master, testar o cluster:
```bash
kubectl get nodes
kubectl get pods --all-namespaces

# Testar deployment (já criado automaticamente)
kubectl get services
curl http://localhost:30080  # Nginx test
```

## 📱 Aplicação de Teste

Um deployment Nginx é criado automaticamente e pode ser acessado em:
- **URL**: http://localhost:30080
- **Service**: nginx-test-service
- **Replicas**: 2

## 🔧 Comandos Úteis

```powershell
# Ver logs
.\manage-cluster.ps1 logs
.\manage-cluster.ps1 logs worker1

# Executar kubectl
.\manage-cluster.ps1 kubectl get pods
.\manage-cluster.ps1 kubectl describe nodes

# Entrar nos nodes
.\manage-cluster.ps1 master
.\manage-cluster.ps1 worker1
.\manage-cluster.ps1 worker2

# Limpar tudo
.\manage-cluster.ps1 clean
```

## 🆘 Problemas Comuns

### "kubeadm: command not found"
```bash
# Dentro do container, instalar Kubernetes primeiro:
chmod +x /home/developer/install-kubernetes.sh
./install-kubernetes.sh
```

### Nodes "NotReady"
```bash
# Verificar logs
systemctl status kubelet
journalctl -xeu kubelet
```

### Reset do Cluster
```powershell
.\manage-cluster.ps1 down
.\manage-cluster.ps1 clean
.\manage-cluster.ps1 build
.\manage-cluster.ps1 up
```

---

**🎉 Pronto! Seu cluster Kubernetes com RHEL está funcionando!**

Para mais detalhes, consulte:
- `README.md` - Documentação completa
- `KUBERNETES-INSTALL-GUIDE.md` - Guia detalhado de instalação