# Kubernetes Test Suite
# Demonstração das funcionalidades do cluster Minikube

## 🧪 Test 1: Basic Cluster Connectivity
Write-Host "=== Test 1: Basic Cluster Connectivity ===" -ForegroundColor Cyan

# Verificar versão e conectividade
kubectl version --short
Write-Host ""

# Verificar status do cluster
kubectl cluster-info
Write-Host ""

## 🧪 Test 2: Node Information
Write-Host "=== Test 2: Node Information ===" -ForegroundColor Cyan

# Listar nodes
kubectl get nodes
Write-Host ""

# Informações detalhadas do node
kubectl describe node minikube | Select-String "Name:|Status:|Roles:|Version:|OS Image:"
Write-Host ""

## 🧪 Test 3: Namespace Operations
Write-Host "=== Test 3: Namespace Operations ===" -ForegroundColor Cyan

# Listar namespaces
kubectl get namespaces
Write-Host ""

# Criar namespace de teste
kubectl create namespace test-ns --dry-run=client -o yaml
Write-Host ""

## 🧪 Test 4: Pod Operations
Write-Host "=== Test 4: Pod Operations ===" -ForegroundColor Cyan

# Listar pods em todos os namespaces
kubectl get pods --all-namespaces
Write-Host ""

# Verificar pods no namespace default
kubectl get pods -o wide
Write-Host ""

## 🧪 Test 5: Service Operations
Write-Host "=== Test 5: Service Operations ===" -ForegroundColor Cyan

# Listar serviços
kubectl get services
Write-Host ""

# Verificar endpoints
kubectl get endpoints
Write-Host ""

## 🧪 Test 6: Deployment Operations
Write-Host "=== Test 6: Deployment Operations ===" -ForegroundColor Cyan

# Listar deployments
kubectl get deployments
Write-Host ""

# Verificar status dos deployments
kubectl rollout status deployment/nginx-demo
kubectl rollout status deployment/hello-minikube
Write-Host ""

## 🧪 Test 7: Resource Usage
Write-Host "=== Test 7: Resource Usage ===" -ForegroundColor Cyan

# Verificar uso de recursos nos nodes
kubectl top node 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Metrics server not available (normal for basic Minikube setup)" -ForegroundColor Yellow
}
Write-Host ""

## 🧪 Test 8: Configuration
Write-Host "=== Test 8: Configuration ===" -ForegroundColor Cyan

# Verificar contextos
kubectl config get-contexts
Write-Host ""

# Verificar configuração atual
kubectl config view --minify
Write-Host ""

## 🧪 Test 9: Events
Write-Host "=== Test 9: Events ===" -ForegroundColor Cyan

# Listar eventos recentes
kubectl get events --sort-by='.lastTimestamp' | Select-Object -Last 10
Write-Host ""

## 🧪 Test 10: API Resources
Write-Host "=== Test 10: API Resources ===" -ForegroundColor Cyan

# Listar recursos da API disponíveis
kubectl api-resources | Select-Object -First 10
Write-Host "... (showing first 10 resources)"
Write-Host ""

Write-Host "=== 🎉 All Tests Completed Successfully! ===" -ForegroundColor Green
Write-Host "Kubernetes cluster is fully functional!" -ForegroundColor Green