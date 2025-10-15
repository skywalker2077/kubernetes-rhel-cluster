# 🚀 Kubernetes RHEL Cluster

Complete Kubernetes cluster setup using RHEL containers with enterprise-grade configuration and automation.

![Kubernetes](https://img.shields.io/badge/kubernetes-v1.30-blue.svg)
![RHEL](https://img.shields.io/badge/RHEL-8-red.svg)
![CRI-O](https://img.shields.io/badge/CRI--O-v1.28-orange.svg)
![Docker](https://img.shields.io/badge/docker-compose-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)

## ✨ Features

- 🐳 **Docker Compose**: 3-node cluster (1 master + 2 workers)
- 🔴 **RHEL 8 UBI**: Enterprise Linux containers with official Universal Base Image
- 🏗️ **CRI-O v1.28**: Modern, lightweight container runtime
- ⚙️ **Kubernetes v1.30**: Latest stable version with full feature support
- 🔒 **Enterprise Security**: Firewall configs, SELinux, RBAC, and Pod Security Standards
- 📚 **Complete Documentation**: Step-by-step installation guides and troubleshooting
- 🛠️ **Automation Scripts**: PowerShell and Bash utilities for cluster management
- 🌐 **Multi-Environment**: Support for container, Minikube, and production deployments

## 🏗️ Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Master Node   │    │  Worker Node 1  │    │  Worker Node 2  │
│   k8s-master    │    │   k8s-worker1   │    │   k8s-worker2   │
│  172.25.0.10    │    │  172.25.0.11    │    │  172.25.0.12    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

**Network Configuration:**
- Pod CIDR: `10.244.0.0/16` (Flannel CNI)
- Service CIDR: `10.96.0.0/12`
- Container Network: `172.25.0.0/16`

## 📋 Pré-requisitos

- Docker Desktop instalado e em execução
- Docker Compose (incluído no Docker Desktop)
- Sistema operacional Windows, macOS ou Linux
- Mínimo 8GB RAM e 4 CPUs para o cluster completo
- Internet connectivity para baixar imagens e pacotes

## 🏗️ Estrutura do Projeto

```
kubernets/
├── Dockerfile                    # Definição da imagem Docker baseada em RHEL
├── docker-compose.yml           # Configuração do cluster Kubernetes
├── manage-container.sh          # Script para gerenciar o cluster
├── install-kubernetes.sh        # Script de instalação do Kubernetes
├── setup-master.sh              # Script para configurar Master Node
├── setup-worker.sh              # Script para configurar Worker Nodes
├── KUBERNETES-INSTALL-GUIDE.md  # Guia detalhado de instalação
├── .dockerignore               # Arquivos ignorados durante o build
├── README.md                   # Este arquivo
├── data/                       # Volume para dados persistentes
├── projects/                   # Volume para projetos de desenvolvimento
└── K8s/                        # Configurações Kubernetes adicionais
```

## 🐳 Sobre o Cluster

O cluster Kubernetes é composto por:
- **1 Master Node** (k8s-master) - IP: 172.20.0.10
- **2 Worker Nodes** (k8s-worker1, k8s-worker2) - IPs: 172.20.0.11, 172.20.0.12

### Componentes Instalados

- **Container Runtime**: CRI-O 1.28
- **Kubernetes**: v1.28 (kubelet, kubeadm, kubectl)
- **CNI Plugin**: Flannel
- **Pacotes do Sistema**: systemd, iptables, iproute, etc.

### Pacotes Base Instalados

- `bash` - Shell Bash
- `vim` - Editor de texto
- `curl` - Cliente HTTP
- `wget` - Downloader de arquivos
- `git` - Sistema de controle de versão
- `sudo` - Execução com privilégios
- `systemd` - Sistema de inicialização
- `iptables` - Firewall
- `containerd` - Container runtime adicional

## 🚀 Quick Start - Cluster Kubernetes

### 1. Construir e Subir o Cluster

```bash
# Construir as imagens
./manage-container.sh build

# Subir o cluster (Master + 2 Workers)
./manage-container.sh up
```

### 2. Instalar Kubernetes

```bash
# Instalar Kubernetes no Master Node
./manage-container.sh install-k8s
```

### 3. Configurar Master Node

```bash
# Configurar o Master Node
./manage-container.sh setup-master
```

### 4. Configurar Worker Nodes

```bash
# O comando join será exibido após configurar o master
# Use-o para configurar os workers:
./manage-container.sh setup-worker1 'kubeadm join 172.20.0.10:6443 --token <token> --discovery-token-ca-cert-hash <hash>'
./manage-container.sh setup-worker2 'kubeadm join 172.20.0.10:6443 --token <token> --discovery-token-ca-cert-hash <hash>'
```

### 5. Verificar o Cluster

```bash
# Verificar status dos nodes
./manage-container.sh kubectl get nodes

# Verificar pods do sistema
./manage-container.sh kubectl get pods --all-namespaces
```

## 🛠️ Comandos do Script de Gerenciamento

### Gerenciamento Básico
```bash
./manage-container.sh build        # Construir imagens
./manage-container.sh up           # Subir cluster
./manage-container.sh down         # Parar cluster
./manage-container.sh status       # Ver status
./manage-container.sh restart      # Reiniciar cluster
./manage-container.sh clean        # Limpar tudo
```

### Acesso aos Nodes
```bash
./manage-container.sh master       # Entrar no Master Node
./manage-container.sh worker1      # Entrar no Worker Node 1
./manage-container.sh worker2      # Entrar no Worker Node 2
```

### Kubernetes
```bash
./manage-container.sh install-k8s              # Instalar K8s no master
./manage-container.sh setup-master             # Configurar master
./manage-container.sh setup-worker1 'join-cmd' # Configurar worker 1
./manage-container.sh setup-worker2 'join-cmd' # Configurar worker 2
./manage-container.sh kubectl get nodes        # Executar kubectl
```

### Logs
```bash
./manage-container.sh logs          # Logs do master
./manage-container.sh logs worker1   # Logs do worker 1
./manage-container.sh logs worker2   # Logs do worker 2
```

## 📂 Volumes e Rede

### Volumes Configurados
- `./data` → `/home/developer/data` - Para dados persistentes
- `./projects` → `/home/developer/projects` - Para projetos de desenvolvimento
- Scripts de instalação montados como read-only

### Configuração de Rede
- **Rede do Cluster**: 172.20.0.0/16
- **Master Node**: 172.20.0.10
- **Worker Node 1**: 172.20.0.11  
- **Worker Node 2**: 172.20.0.12

### Portas Expostas

#### Master Node
- `6443` - Kubernetes API Server
- `2379-2380` - etcd
- `10250-10252` - kubelet, scheduler, controller-manager
- `30080` - NodePort para teste (nginx)

#### Worker Nodes
- `10250` - kubelet
- `30000-30200` - NodePort services range

## ☸️ Testando o Cluster

### Deployment de Teste (Nginx)
```bash
# Após configurar o cluster, um nginx de teste é automaticamente criado
# Acesse via: http://localhost:30080
./manage-container.sh kubectl get services
```

### Criando uma Aplicação Custom
```bash
# Entrar no master node
./manage-container.sh master

# Criar deployment
kubectl create deployment hello-world --image=nginx:latest
kubectl expose deployment hello-world --port=80 --type=NodePort

# Ver serviços
kubectl get services
```

## 👤 Usuário

O container inclui um usuário não-root:
- **Nome**: `developer`
- **Diretório home**: `/home/developer`
- **Shell**: `/bin/bash`

## 🔧 Configurações Avançadas

### Variáveis de Ambiente

- `LANG=pt_BR.UTF-8` - Idioma português brasileiro
- `TZ=America/Sao_Paulo` - Fuso horário de São Paulo

### Configurações do Container

- `restart: unless-stopped` - Reinicia automaticamente
- `stdin_open: true` - Mantém STDIN aberto
- `tty: true` - Aloca um TTY

## 📝 Comandos Úteis do Kubernetes

### Gerenciamento de Pods
```bash
./manage-container.sh kubectl get pods --all-namespaces
./manage-container.sh kubectl describe pod <pod-name>
./manage-container.sh kubectl logs <pod-name>
./manage-container.sh kubectl delete pod <pod-name>
```

### Gerenciamento de Deployments
```bash
./manage-container.sh kubectl get deployments
./manage-container.sh kubectl scale deployment <name> --replicas=3
./manage-container.sh kubectl rollout status deployment <name>
```

### Gerenciamento de Services
```bash
./manage-container.sh kubectl get services
./manage-container.sh kubectl expose deployment <name> --port=80 --type=NodePort
```

### Debug e Troubleshooting
```bash
# Entrar em um pod
./manage-container.sh kubectl exec -it <pod-name> -- bash

# Ver eventos do cluster
./manage-container.sh kubectl get events

# Informações do cluster
./manage-container.sh kubectl cluster-info
```

## 🔍 Solução de Problemas

### Cluster não inicializa
```bash
# Verificar status dos containers
./manage-container.sh status

# Ver logs específicos
./manage-container.sh logs master
./manage-container.sh logs worker1
```

### Problemas de Rede
```bash
# Verificar conectividade entre nodes
./manage-container.sh master
ping 172.20.0.11  # worker1
ping 172.20.0.12  # worker2
```

### Kubernetes não responde
```bash
# Verificar status do kubelet
./manage-container.sh master
systemctl status kubelet

# Reiniciar kubelet
systemctl restart kubelet
```

### Pods em estado "Pending"
```bash
# Verificar recursos e eventos
./manage-container.sh kubectl describe nodes
./manage-container.sh kubectl get events
```

### Reset do Cluster
```bash
# Parar tudo e recomeçar
./manage-container.sh down
./manage-container.sh clean
./manage-container.sh build
./manage-container.sh up
```

## 📚 Recursos Adicionais

- [Guia Detalhado de Instalação](./KUBERNETES-INSTALL-GUIDE.md) - Instruções completas
- [Documentação oficial do Kubernetes](https://kubernetes.io/docs/)
- [Documentação oficial do UBI](https://developers.redhat.com/products/rhel/ubi)
- [Docker Compose Reference](https://docs.docker.com/compose/)
- [Red Hat Container Catalog](https://catalog.redhat.com/)
- [CRI-O Documentation](https://cri-o.io/)

## 🎯 Próximos Passos

1. **Dashboard do Kubernetes**:
   ```bash
   ./manage-container.sh kubectl apply -f https://raw.githubusercontent.com/kubernetes/dashboard/v2.7.0/aio/deploy/recommended.yaml
   ```

2. **Monitoring com Prometheus**:
   ```bash
   # Instalar Helm primeiro, depois:
   helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
   helm install prometheus prometheus-community/kube-prometheus-stack
   ```

3. **Ingress Controller (NGINX)**:
   ```bash
   ./manage-container.sh kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml
   ```

4. **Explorar aplicações**:
   - Deploy de aplicações multi-tier
   - Configurar persistent volumes
   - Implementar autoscaling
   - Configurar network policies

---

**Desenvolvido com ❤️ para facilitar o aprendizado de Kubernetes com RHEL**