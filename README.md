# Azure AKS with ASP.NET Core Web API

This project demonstrates deploying a simple ASP.NET Core Web API to Azure Kubernetes Service (AKS) using Terraform for infrastructure as code.

## Architecture Overview

The solution includes:

- **Azure Kubernetes Service (AKS)** - Managed Kubernetes cluster
- **Azure Container Registry (ACR)** - Private Docker registry
- **Application Gateway** - Ingress controller and load balancer
- **Virtual Network** - Network isolation with dedicated subnets
- **Log Analytics Workspace** - Monitoring and logging
- **ASP.NET Core Web API** - Simple REST API with health checks

## Prerequisites

Before deploying this solution, ensure you have:

1. **Azure CLI** installed and configured
2. **Terraform** (>= 1.0) installed
3. **kubectl** installed
4. **Docker** installed
5. **PowerShell** (for deployment scripts)
6. **Azure subscription** with appropriate permissions

### Azure Permissions Required

Your Azure account needs the following roles:
- Contributor on the subscription or resource group
- User Access Administrator (for role assignments)

## Project Structure

```
johns-aks/
├── infrastructure/
│   └── terraform/
│       ├── main.tf              # Main Terraform configuration
│       ├── variables.tf         # Variable definitions
│       ├── outputs.tf           # Output definitions
│       └── terraform.tfvars.example  # Example variables file
├── k8s/
│   ├── namespace-rbac.yaml      # Kubernetes namespace and RBAC
│   ├── webapi-deployment.yaml   # Application deployment and service
│   └── webapi-ingress.yaml      # Ingress configuration
├── scripts/
│   ├── deploy.ps1              # Deployment automation script
│   └── cleanup.ps1             # Resource cleanup script
├── src/
│   └── WebApi/                 # ASP.NET Core Web API source code
└── README.md
```

## Quick Start

### 1. Clone and Setup

```bash
git clone <repository-url>
cd johns-aks
```

### 2. Configure Terraform Variables

Copy the example variables file and customize it:

```bash
cd infrastructure/terraform
copy terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your desired configuration:

```hcl
project_name = "johns-aks"
environment  = "dev"
location     = "East US"

aks_node_count     = 2
aks_node_vm_size   = "Standard_B2s"
aks_min_node_count = 1
aks_max_node_count = 3

acr_sku = "Basic"
```

### 3. Deploy Infrastructure and Application

Use the PowerShell deployment script:

```powershell
# Deploy everything
.\scripts\deploy.ps1 -SubscriptionId "your-subscription-id"

# Deploy only infrastructure
.\scripts\deploy.ps1 -SubscriptionId "your-subscription-id" -SkipApplication

# Deploy only application (infrastructure must exist)
.\scripts\deploy.ps1 -SubscriptionId "your-subscription-id" -SkipInfrastructure
```

### 4. Access Your Application

After deployment, get the public IP:

```bash
kubectl get ingress webapi-ingress
```

Access your API:
- Health check: `http://<public-ip>/health`
- Swagger UI: `http://<public-ip>/swagger` (in development)
- Weather API: `http://<public-ip>/WeatherForecast`

## Manual Deployment Steps

If you prefer manual deployment:

### 1. Deploy Infrastructure

```bash
cd infrastructure/terraform

# Initialize Terraform
terraform init

# Plan deployment
terraform plan -out=tfplan

# Apply deployment
terraform apply tfplan
```

### 2. Build and Push Docker Image

```bash
# Get ACR details
ACR_NAME=$(terraform output -raw acr_name)
ACR_LOGIN_SERVER=$(terraform output -raw acr_login_server)

# Login to ACR
az acr login --name $ACR_NAME

# Build and push image
cd ../../src/WebApi
docker build -t $ACR_LOGIN_SERVER/webapi:latest .
docker push $ACR_LOGIN_SERVER/webapi:latest
```

### 3. Deploy to Kubernetes

```bash
# Get AKS credentials
CLUSTER_NAME=$(terraform output -raw aks_cluster_name)
RESOURCE_GROUP=$(terraform output -raw resource_group_name)
az aks get-credentials --resource-group $RESOURCE_GROUP --name $CLUSTER_NAME

# Deploy Kubernetes resources
cd ../../k8s
kubectl apply -f namespace-rbac.yaml
kubectl apply -f webapi-deployment.yaml
kubectl apply -f webapi-ingress.yaml
```

## Configuration Options

### Terraform Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `project_name` | Name of the project | `johns-aks` |
| `environment` | Environment (dev/staging/prod) | `dev` |
| `location` | Azure region | `East US` |
| `aks_node_count` | Initial number of AKS nodes | `2` |
| `aks_node_vm_size` | VM size for AKS nodes | `Standard_B2s` |
| `aks_min_node_count` | Min nodes for autoscaling | `1` |
| `aks_max_node_count` | Max nodes for autoscaling | `3` |
| `acr_sku` | ACR SKU (Basic/Standard/Premium) | `Basic` |

### Environment Customization

For different environments, create separate `.tfvars` files:

```bash
# Production
terraform apply -var-file="terraform.tfvars.prod"

# Staging
terraform apply -var-file="terraform.tfvars.staging"
```

## Monitoring and Logging

The solution includes:

- **Azure Monitor** integration with AKS
- **Container Insights** for pod and node monitoring
- **Application health checks** at `/health`
- **Kubernetes resource monitoring**

Access monitoring:
1. Azure Portal → Your AKS cluster → Monitoring → Insights
2. View logs: `kubectl logs -f deployment/webapi-deployment`

## Troubleshooting

### Common Issues

1. **ACR Authentication Errors**
   ```bash
   az acr login --name <acr-name>
   ```

2. **Kubectl Context Issues**
   ```bash
   az aks get-credentials --resource-group <rg> --name <aks> --overwrite-existing
   ```

3. **Pod Not Starting**
   ```bash
   kubectl describe pod <pod-name>
   kubectl logs <pod-name>
   ```

4. **Ingress Not Working**
   ```bash
   kubectl get ingress
   kubectl describe ingress webapi-ingress
   ```

### Useful Commands

```bash
# Check pod status
kubectl get pods

# Check service endpoints
kubectl get endpoints

# Check ingress status
kubectl get ingress

# View pod logs
kubectl logs -f deployment/webapi-deployment

# Access pod shell
kubectl exec -it <pod-name> -- /bin/bash

# Port forward for local testing
kubectl port-forward service/webapi-service 8080:80
```

## Security Considerations

- **Network isolation** with dedicated subnets
- **RBAC** enabled on AKS cluster
- **Azure Policy** integration
- **Private container registry** (ACR)
- **Managed identity** for AKS
- **Non-root container** execution

## Cost Optimization

- Uses **B-series VMs** for cost efficiency
- **Autoscaling** enabled (1-3 nodes)
- **Basic ACR tier** for development
- **Log Analytics** with 30-day retention

## Cleanup

To remove all resources:

```powershell
.\scripts\cleanup.ps1 -SubscriptionId "your-subscription-id" -Force
```

Or manually:

```bash
cd infrastructure/terraform
terraform destroy -auto-approve
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review Azure AKS documentation
3. Create an issue in this repository
├── infrastructure/
│   ├── bicep/              # Azure Bicep templates
│   └── kubernetes/         # Kubernetes manifests
├── .github/
│   └── workflows/          # GitHub Actions CI/CD
└── scripts/                # Deployment scripts
```

## Components

- **ASP.NET Core Web API**: Simple web service with health checks
- **Azure Container Registry (ACR)**: Container image registry
- **Azure Kubernetes Service (AKS)**: Managed Kubernetes cluster
- **Azure Application Gateway**: Load balancer and ingress controller
- **GitHub Actions**: CI/CD pipeline

## Quick Start

1. **Prerequisites**:
   - Azure CLI
   - Docker
   - kubectl
   - .NET 8 SDK

2. **Deploy Infrastructure**:
   ```bash
   cd infrastructure/bicep
   az deployment group create --resource-group <rg-name> --template-file main.bicep
   ```

3. **Build and Deploy Application**:
   ```bash
   # Build and push container
   docker build -t <acr-name>.azurecr.io/webapi:latest src/WebApi/
   docker push <acr-name>.azurecr.io/webapi:latest
   
   # Deploy to AKS
   kubectl apply -f infrastructure/kubernetes/
   ```

## Endpoints

- Health Check: `GET /health`
- Weather Forecast: `GET /weatherforecast`
