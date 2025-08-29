# Azure AKS Deployment Script
# This script deploys the infrastructure and application to Azure

param(
    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId,
    
    [Parameter(Mandatory=$false)]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [string]$Location = "East US",
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipInfrastructure,
    
    [Parameter(Mandatory=$false)]
    [switch]$SkipApplication
)

# Set error action preference
$ErrorActionPreference = "Stop"

Write-Host "🚀 Starting Azure AKS deployment..." -ForegroundColor Green

# Login to Azure (if not already logged in)
try {
    $context = Get-AzContext
    if (-not $context -or $context.Subscription.Id -ne $SubscriptionId) {
        Write-Host "Logging in to Azure..." -ForegroundColor Yellow
        Connect-AzAccount -SubscriptionId $SubscriptionId
    }
} catch {
    Write-Host "Logging in to Azure..." -ForegroundColor Yellow
    Connect-AzAccount -SubscriptionId $SubscriptionId
}

# Set subscription context
Set-AzContext -SubscriptionId $SubscriptionId

# Get current directory
$rootPath = Split-Path -Parent $PSScriptRoot
$terraformPath = Join-Path $rootPath "infrastructure\terraform"
$k8sPath = Join-Path $rootPath "k8s"
$srcPath = Join-Path $rootPath "src\WebApi"

if (-not $SkipInfrastructure) {
    Write-Host "📦 Deploying infrastructure with Terraform..." -ForegroundColor Blue
    
    # Change to Terraform directory
    Set-Location $terraformPath
    
    # Initialize Terraform
    Write-Host "Initializing Terraform..." -ForegroundColor Yellow
    terraform init
    
    # Plan Terraform deployment
    Write-Host "Planning Terraform deployment..." -ForegroundColor Yellow
    terraform plan -var="environment=$Environment" -var="location=$Location" -out=tfplan
    
    # Apply Terraform deployment
    Write-Host "Applying Terraform deployment..." -ForegroundColor Yellow
    terraform apply -auto-approve tfplan
    
    # Get outputs
    $acrName = terraform output -raw acr_name
    $acrLoginServer = terraform output -raw acr_login_server
    $aksClusterName = terraform output -raw aks_cluster_name
    $resourceGroupName = terraform output -raw resource_group_name
    
    Write-Host "Infrastructure deployed successfully!" -ForegroundColor Green
    Write-Host "ACR Name: $acrName" -ForegroundColor Cyan
    Write-Host "AKS Cluster: $aksClusterName" -ForegroundColor Cyan
    Write-Host "Resource Group: $resourceGroupName" -ForegroundColor Cyan
} else {
    # Get existing infrastructure details
    Set-Location $terraformPath
    $acrName = terraform output -raw acr_name
    $acrLoginServer = terraform output -raw acr_login_server
    $aksClusterName = terraform output -raw aks_cluster_name
    $resourceGroupName = terraform output -raw resource_group_name
}

if (-not $SkipApplication) {
    Write-Host "🐳 Building and pushing Docker image..." -ForegroundColor Blue
    
    # Login to ACR
    Write-Host "Logging in to Azure Container Registry..." -ForegroundColor Yellow
    az acr login --name $acrName
    
    # Build and push Docker image
    Set-Location $srcPath
    $imageTag = "latest"
    $fullImageName = "$acrLoginServer/webapi:$imageTag"
    
    Write-Host "Building Docker image: $fullImageName" -ForegroundColor Yellow
    docker build -t $fullImageName .
    
    Write-Host "Pushing Docker image to ACR..." -ForegroundColor Yellow
    docker push $fullImageName
    
    # Get AKS credentials
    Write-Host "Getting AKS credentials..." -ForegroundColor Yellow
    az aks get-credentials --resource-group $resourceGroupName --name $aksClusterName --overwrite-existing
    
    # Update Kubernetes manifests with correct image name
    Write-Host "Updating Kubernetes manifests..." -ForegroundColor Yellow
    $deploymentPath = Join-Path $k8sPath "webapi-deployment.yaml"
    $deploymentContent = Get-Content $deploymentPath -Raw
    $deploymentContent = $deploymentContent -replace "acrjohnsaksdev\.azurecr\.io/webapi:latest", $fullImageName
    Set-Content $deploymentPath $deploymentContent
    
    # Deploy to Kubernetes
    Write-Host "Deploying to Kubernetes..." -ForegroundColor Blue
    Set-Location $k8sPath
    
    # Apply namespace and RBAC
    kubectl apply -f namespace-rbac.yaml
    
    # Apply application deployment
    kubectl apply -f webapi-deployment.yaml
    
    # Apply ingress
    kubectl apply -f webapi-ingress.yaml
    
    # Wait for deployment to be ready
    Write-Host "Waiting for deployment to be ready..." -ForegroundColor Yellow
    kubectl wait --for=condition=available --timeout=300s deployment/webapi-deployment
    
    # Get service information
    Write-Host "Getting service information..." -ForegroundColor Yellow
    kubectl get services
    kubectl get ingress
    
    Write-Host "Application deployed successfully!" -ForegroundColor Green
}

Write-Host "🎉 Deployment completed successfully!" -ForegroundColor Green

# Return to original directory
Set-Location $rootPath
