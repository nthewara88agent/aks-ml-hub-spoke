#!/bin/bash
# Install Azure ML extension on AKS
CLUSTER_NAME="$1"
RESOURCE_GROUP="$2"

if [ -z "$CLUSTER_NAME" ] || [ -z "$RESOURCE_GROUP" ]; then
  echo "Usage: ./install-ml-extension.sh <cluster-name> <resource-group>"
  exit 1
fi

az k8s-extension create \
  --name azureml \
  --extension-type Microsoft.AzureML.Kubernetes \
  --config enableTraining=True \
         enableInference=True \
         inferenceRouterServiceType=clusterIP \
         internalLoadBalancerProvider=azure \
         inferenceRouterHA=False \
  --cluster-type managedClusters \
  --cluster-name "$CLUSTER_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --scope cluster

# Attach AKS to ML workspace
echo "After extension is installed, attach compute:"
echo "az ml compute attach --name aks-compute --resource-group $RESOURCE_GROUP --workspace-name <workspace> --type Kubernetes --resource-id <aks-resource-id>"
