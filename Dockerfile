# Dockerfile para RHEL (Red Hat Enterprise Linux) com Kubernetes
# Usando UBI (Universal Base Image) que é baseado no RHEL e é gratuito
FROM registry.access.redhat.com/ubi8/ubi:latest

# Metadados do container
LABEL maintainer="seu-email@exemplo.com"
LABEL description="Container RHEL para desenvolvimento e Kubernetes"

# Atualizar o sistema completamente antes de instalar pacotes
RUN dnf -y upgrade && \
    dnf update -y && \
    dnf install -y \
    bash \
    vim \
    curl \
    wget \
    git \
    which \
    procps-ng \
    net-tools \
    sudo \
    systemd \
    iproute \
    iptables \
    yum-utils \
    tar \
    firewalld \
    && dnf clean all

# Desabilitar swap (necessário para Kubernetes)
RUN echo "vm.swappiness=0" >> /etc/sysctl.conf

# Desabilitar swap permanentemente no fstab
RUN sed -i '/ swap / s/^/#/' /etc/fstab 2>/dev/null || true

# Configurar SELinux para modo permissivo
RUN mkdir -p /etc/selinux && \
    echo "SELINUX=permissive" > /etc/selinux/config && \
    echo "SELINUXTYPE=targeted" >> /etc/selinux/config

# Configurar módulos do kernel necessários
RUN modprobe overlay && \
    modprobe br_netfilter || true

# Configurar parâmetros do sistema para Kubernetes
RUN cat <<EOF > /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-ip6tables = 1
net.bridge.bridge-nf-call-iptables = 1
net.ipv4.ip_forward = 1
EOF

# Criar um usuário não-root (opcional, mas recomendado)
RUN useradd -m -s /bin/bash developer

# Adicionar o usuário developer ao grupo sudo
RUN echo "developer ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Definir diretório de trabalho
WORKDIR /home/developer

# Expor uma porta (opcional, ajuste conforme necessário)
EXPOSE 8080

# Comando padrão - manter o container rodando
CMD ["tail", "-f", "/dev/null"]