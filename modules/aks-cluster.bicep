param name string
param location string
param tags object = {}
param aksSubnetId string
param aksApiServerSubnetId string
param logAnalyticsWorkspaceId string

resource aks 'Microsoft.ContainerService/managedClusters@2024-06-02-preview' = {
  name: name
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    dnsPrefix: name
    kubernetesVersion: '1.30'
    enableRBAC: true
    networkProfile: {
      networkPlugin: 'azure'
      networkPluginMode: 'overlay'
      podCidr: '192.168.0.0/16'
      serviceCidr: '172.16.0.0/16'
      dnsServiceIP: '172.16.0.10'
      outboundType: 'userDefinedRouting'
    }
    apiServerAccessProfile: {
      enablePrivateCluster: true
      enableVnetIntegration: true
      subnetId: aksApiServerSubnetId
      privateDNSZone: 'system'
    }
    agentPoolProfiles: [
      {
        name: 'system'
        mode: 'System'
        vmSize: 'Standard_D4s_v5'
        count: 1
        minCount: 1
        maxCount: 3
        enableAutoScaling: true
        vnetSubnetID: aksSubnetId
        osType: 'Linux'
        osSKU: 'AzureLinux'
      }
      {
        name: 'mlpool'
        mode: 'User'
        vmSize: 'Standard_D4s_v5'
        count: 0
        minCount: 0
        maxCount: 5
        enableAutoScaling: true
        vnetSubnetID: aksSubnetId
        osType: 'Linux'
        osSKU: 'AzureLinux'
        nodeLabels: {
          workload: 'azureml'
        }
        nodeTaints: [
          'workload=azureml:NoSchedule'
        ]
      }
    ]
    addonProfiles: {
      azurepolicy: {
        enabled: true
      }
    }
    securityProfile: {
      defender: {
        securityMonitoring: {
          enabled: true
        }
        logAnalyticsWorkspaceResourceId: logAnalyticsWorkspaceId
      }
    }
  }
}

resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${name}-diag'
  scope: aks
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      { category: 'kube-apiserver', enabled: true }
      { category: 'kube-audit', enabled: true }
      { category: 'kube-audit-admin', enabled: true }
      { category: 'kube-controller-manager', enabled: true }
      { category: 'kube-scheduler', enabled: true }
      { category: 'cluster-autoscaler', enabled: true }
      { category: 'guard', enabled: true }
    ]
    metrics: [
      { category: 'AllMetrics', enabled: true }
    ]
  }
}

output id string = aks.id
output name string = aks.name
output kubeletIdentityObjectId string = aks.properties.identityProfile.kubeletidentity.objectId
output principalId string = aks.identity.principalId
