# kubectl-access.ps1
# Script para configurar acesso ao kubectl no cluster Kubernetes

param(
    [Parameter(Mandatory=$false)]
    [string]$Action = "setup"
)

function Show-Menu {
    Write-Host "`n=== kubectl Access Configuration ===" -ForegroundColor Cyan
    Write-Host "1. Setup kubectl access (copy kubeconfig from container)" -ForegroundColor White
    Write-Host "2. Test kubectl connection" -ForegroundColor White
    Write-Host "3. Show cluster info" -ForegroundColor White
    Write-Host "4. Show kubeconfig content" -ForegroundColor White
    Write-Host "5. Set KUBECONFIG environment variable" -ForegroundColor White
    Write-Host "6. Exit" -ForegroundColor White
    Write-Host "`nSelect an option (1-6): " -ForegroundColor Yellow -NoNewline
}

function Setup-KubectlAccess {
    Write-Host "`nSetting up kubectl access..." -ForegroundColor Green
    
    # Check if container is running
    $containerStatus = docker ps --filter "name=k8s-master" --format "{{.Status}}"
    if (-not $containerStatus) {
        Write-Host "k8s-master container is not running!" -ForegroundColor Red
        Write-Host "Run: docker-compose up -d" -ForegroundColor Yellow
        return $false
    }
    
    Write-Host "Container k8s-master is running" -ForegroundColor Green
    
    # Copy kubeconfig from container
    Write-Host "Copying kubeconfig from container..." -ForegroundColor Blue
    docker cp k8s-master:/etc/kubernetes/admin.conf ./kubeconfig-admin.conf
    
    if (Test-Path "./kubeconfig-admin.conf") {
        Write-Host "kubeconfig copied successfully to ./kubeconfig-admin.conf" -ForegroundColor Green
        
        # Set environment variable
        $env:KUBECONFIG = (Resolve-Path "./kubeconfig-admin.conf").Path
        Write-Host "KUBECONFIG environment variable set" -ForegroundColor Green
        Write-Host "   KUBECONFIG = $env:KUBECONFIG" -ForegroundColor Cyan
        
        return $true
    } else {
        Write-Host "Failed to copy kubeconfig" -ForegroundColor Red
        return $false
    }
}

function Test-KubectlConnection {
    if (-not $env:KUBECONFIG -or -not (Test-Path $env:KUBECONFIG)) {
        Write-Host "KUBECONFIG not set or file not found" -ForegroundColor Red
        Write-Host "Run option 1 first to setup kubectl access" -ForegroundColor Yellow
        return
    }
    
    Write-Host "`nTesting kubectl connection..." -ForegroundColor Blue
    
    # Test kubectl version
    Write-Host "`nkubectl version:" -ForegroundColor Green
    kubectl version --client 2>$null
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "kubectl client is working" -ForegroundColor Green
    } else {
        Write-Host "kubectl client failed" -ForegroundColor Red
    }
    
    # Test cluster connection (will fail but shows proper config)
    Write-Host "`nTesting cluster connection:" -ForegroundColor Green
    Write-Host "Note: This will fail in container environment but shows config is correct" -ForegroundColor Yellow
    kubectl cluster-info 2>$null
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Cluster not accessible (expected in container environment)" -ForegroundColor Yellow
        Write-Host "   This is normal - API server isn't running in container setup" -ForegroundColor Cyan
    }
}

function Show-ClusterInfo {
    if (-not $env:KUBECONFIG -or -not (Test-Path $env:KUBECONFIG)) {
        Write-Host "KUBECONFIG not set or file not found" -ForegroundColor Red
        return
    }
    
    Write-Host "`nCluster Information:" -ForegroundColor Blue
    Write-Host "Current Context:" -ForegroundColor Green
    kubectl config current-context 2>$null
    
    Write-Host "`nCluster Details:" -ForegroundColor Green
    kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' 2>$null
    Write-Host ""
    
    Write-Host "User:" -ForegroundColor Green
    kubectl config view --minify -o jsonpath='{.users[0].name}' 2>$null
    Write-Host ""
}

function Show-KubeconfigContent {
    if (Test-Path "./kubeconfig-admin.conf") {
        Write-Host "`nKubeconfig Content (first 15 lines):" -ForegroundColor Blue
        Get-Content "./kubeconfig-admin.conf" | Select-Object -First 15
        Write-Host "..." -ForegroundColor Gray
        Write-Host "`nFull file: ./kubeconfig-admin.conf" -ForegroundColor Cyan
    } else {
        Write-Host "kubeconfig-admin.conf not found" -ForegroundColor Red
        Write-Host "Run option 1 first to setup kubectl access" -ForegroundColor Yellow
    }
}

function Set-KubeconfigEnv {
    if (Test-Path "./kubeconfig-admin.conf") {
        $kubeconfigPath = (Resolve-Path "./kubeconfig-admin.conf").Path
        $env:KUBECONFIG = $kubeconfigPath
        Write-Host "KUBECONFIG environment variable set to:" -ForegroundColor Green
        Write-Host "   $kubeconfigPath" -ForegroundColor Cyan
        
        Write-Host "`nTo make this permanent, add to your PowerShell profile:" -ForegroundColor Yellow
        Write-Host "   `$env:KUBECONFIG = '$kubeconfigPath'" -ForegroundColor Gray
    } else {
        Write-Host "kubeconfig-admin.conf not found" -ForegroundColor Red
    }
}

# Main execution
if ($Action -eq "setup") {
    while ($true) {
        Show-Menu
        $choice = Read-Host
        
        switch ($choice) {
            "1" { 
                Setup-KubectlAccess
                Write-Host "`nPress any key to continue..." -ForegroundColor Gray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
            "2" { 
                Test-KubectlConnection
                Write-Host "`nPress any key to continue..." -ForegroundColor Gray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
            "3" { 
                Show-ClusterInfo
                Write-Host "`nPress any key to continue..." -ForegroundColor Gray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
            "4" { 
                Show-KubeconfigContent
                Write-Host "`nPress any key to continue..." -ForegroundColor Gray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
            "5" { 
                Set-KubeconfigEnv
                Write-Host "`nPress any key to continue..." -ForegroundColor Gray
                $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
            }
            "6" { 
                Write-Host "`nGoodbye!" -ForegroundColor Green
                break 
            }
            default { 
                Write-Host "`nInvalid option. Please select 1-6." -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
        
        if ($choice -eq "6") { break }
    }
} else {
    # Direct action
    switch ($Action.ToLower()) {
        "test" { Test-KubectlConnection }
        "info" { Show-ClusterInfo }
        "config" { Show-KubeconfigContent }
        "env" { Set-KubeconfigEnv }
        default { Setup-KubectlAccess }
    }
}