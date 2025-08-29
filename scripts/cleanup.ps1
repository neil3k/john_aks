# Cleanup Script for Azure AKS Resources
# This script removes all resources created by the deployment

param(
    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId,
    
    [Parameter(Mandatory=$false)]
    [string]$Environment = "dev",
    
    [Parameter(Mandatory=$false)]
    [switch]$Force
)

$ErrorActionPreference = "Stop"

Write-Host "🧹 Starting cleanup of Azure AKS resources..." -ForegroundColor Yellow

# Confirm deletion
if (-not $Force) {
    $confirmation = Read-Host "This will delete ALL resources for environment '$Environment'. Are you sure? (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Host "Cleanup cancelled." -ForegroundColor Red
        exit 1
    }
}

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

# Get paths
$rootPath = Split-Path -Parent $PSScriptRoot
$terraformPath = Join-Path $rootPath "infrastructure\terraform"

# Change to Terraform directory
Set-Location $terraformPath

Write-Host "Destroying infrastructure with Terraform..." -ForegroundColor Red
try {
    terraform destroy -var="environment=$Environment" -auto-approve
    Write-Host "Infrastructure destroyed successfully!" -ForegroundColor Green
} catch {
    Write-Host "Error destroying infrastructure: $_" -ForegroundColor Red
    Write-Host "You may need to manually delete some resources in the Azure portal." -ForegroundColor Yellow
}

# Clean up local Terraform state
Write-Host "Cleaning up local Terraform files..." -ForegroundColor Yellow
Remove-Item -Path "terraform.tfstate*" -Force -ErrorAction SilentlyContinue
Remove-Item -Path "tfplan" -Force -ErrorAction SilentlyContinue
Remove-Item -Path ".terraform.lock.hcl" -Force -ErrorAction SilentlyContinue

Write-Host "🎉 Cleanup completed!" -ForegroundColor Green

# Return to original directory
Set-Location $rootPath
