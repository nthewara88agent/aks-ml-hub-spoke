# AKS + Azure ML Extension — Hub-Spoke Topology

Private AKS cluster with Azure ML extension deployed in a hub-spoke network topology using Azure Bicep.

## Architecture

```
                    ┌─────────────────────────────────────┐
                    │        Hub VNet (10.0.0.0/16)       │
                    │                                     │
                    │  ┌─────────────┐  ┌──────────────┐  │
                    │  │ Azure       │  │ Azure        │  │
                    │  │ Firewall    │  │ Bastion      │  │
                    │  │ (Standard)  │  │ (Developer)  │  │
                    │  └──────┬──────┘  └──────────────┘  │
                    │         │                            │
                    │  ┌──────┴──────┐                     │
                    │  │ Log         │                     │
                    │  │ Analytics   │                     │
                    │  └─────────────┘                     │
                    └────────┬───────────────┬─────────────┘
                             │  VNet Peering │
              ┌──────────────┘               └──────────────┐
              │                                              │
┌─────────────┴──────────────────┐    ┌─────────────────────┴────────┐
│   Spoke1 VNet (10.1.0.0/16)   │    │  Spoke2 VNet (10.2.0.0/16)  │
│                                │    │                              │
│  ┌──────────────────────────┐  │    │  ┌────────────────────────┐  │
│  │ aks-subnet (10.1.0.0/22) │  │    │  │ default (10.2.0.0/24)  │  │
│  │ Private AKS Cluster      │  │    │  │ Jumpbox VM (Ubuntu)    │  │
│  │ - System pool (1-3)      │  │    │  └────────────────────────┘  │
│  │ - ML pool (0-5)          │  │    │                              │
│  └──────────────────────────┘  │    └──────────────────────────────┘
│  ┌──────────────────────────┐  │
│  │ pe-subnet (10.1.4.0/24)  │  │
│  │ Private Endpoints:       │  │
│  │ - ML Workspace           │  │
│  │ - ACR                    │  │
│  │ - Storage                │  │
│  │ - Key Vault              │  │
│  └──────────────────────────┘  │
│  ┌──────────────────────────┐  │
│  │ api-server (10.1.5.0/28) │  │
│  │ AKS API VNet Integration │  │
│  └──────────────────────────┘  │
└────────────────────────────────┘
```

## Prerequisites

- Azure CLI 2.60+
- Bicep CLI (bundled with Azure CLI)
- An Azure subscription with sufficient quota
- SSH key pair (`ssh-keygen -t rsa -b 4096`)

## Deploy

```bash
# Login
az login

# Create resource group
az group create -n rg-aks-ml-hub-spoke -l australiaeast

# Deploy (provide your SSH public key)
az deployment group create \
  -g rg-aks-ml-hub-spoke \
  -f main.bicep \
  -p prefix=aksml \
     sshPublicKey="$(cat ~/.ssh/id_rsa.pub)"
```

Or using the parameter file:

```bash
az deployment group create \
  -g rg-aks-ml-hub-spoke \
  -f main.bicep \
  -p main.bicepparam \
  -p sshPublicKey="$(cat ~/.ssh/id_rsa.pub)"
```

## Post-Deployment

### 1. Install Azure ML Extension on AKS

```bash
chmod +x scripts/install-ml-extension.sh
./scripts/install-ml-extension.sh aksml-aks rg-aks-ml-hub-spoke
```

### 2. Attach AKS as ML Compute

```bash
AKS_ID=$(az aks show -n aksml-aks -g rg-aks-ml-hub-spoke --query id -o tsv)

az ml compute attach \
  --name aks-compute \
  --resource-group rg-aks-ml-hub-spoke \
  --workspace-name aksml-mlw \
  --type Kubernetes \
  --resource-id "$AKS_ID"
```

### 3. Access Jumpbox via Bastion

```bash
az network bastion ssh \
  -n aksml-bastion \
  -g rg-aks-ml-hub-spoke \
  --target-resource-id $(az vm show -n aksml-jumpbox -g rg-aks-ml-hub-spoke --query id -o tsv) \
  --auth-type ssh-key \
  --username azureuser \
  --ssh-key ~/.ssh/id_rsa
```

## Resources Deployed

| Resource | Details |
|---|---|
| Hub VNet | 10.0.0.0/16 — Firewall, Bastion |
| Spoke1 VNet | 10.1.0.0/16 — AKS, Private Endpoints |
| Spoke2 VNet | 10.2.0.0/16 — Jumpbox VM |
| Azure Firewall | Standard SKU, full logging |
| AKS Cluster | Private, CNI Overlay, API VNet integration |
| Azure ML Workspace | Private endpoint, associated services |
| ACR | Premium, private endpoint |
| Storage Account | Private endpoint |
| Key Vault | Private endpoint |
| Bastion | Developer SKU |
| Jumpbox VM | Ubuntu 24.04, Standard_B2s |
| 6 Private DNS Zones | Linked to all VNets |
| VNet Flow Logs | Traffic analytics enabled |

## Cleanup

```bash
az group delete -n rg-aks-ml-hub-spoke --yes --no-wait
```
