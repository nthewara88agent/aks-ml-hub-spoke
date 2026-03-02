targetScope = 'resourceGroup'

@description('Location for all resources')
param location string = 'australiaeast'

@description('Prefix for resource names')
param prefix string = 'aksml'

@secure()
@description('SSH public key for jumpbox VM')
param sshPublicKey string

param tags object = {
  environment: 'dev'
  project: 'aks-ml-hub-spoke'
}

// ── Log Analytics ──
module logAnalytics 'modules/log-analytics.bicep' = {
  name: 'logAnalytics'
  params: {
    name: '${prefix}-law'
    location: location
    tags: tags
  }
}

// ── Firewall Policy ──
module firewallPolicy 'modules/firewall-policy.bicep' = {
  name: 'firewallPolicy'
  params: {
    name: '${prefix}-fwpolicy'
    location: location
    tags: tags
  }
}

// ── Route Tables (need firewall IP, so firewall deploys first) ──
module routeTableSpoke1 'modules/route-table.bicep' = {
  name: 'routeTableSpoke1'
  params: {
    name: '${prefix}-rt-spoke1'
    location: location
    tags: tags
    firewallPrivateIp: firewall.outputs.privateIp
  }
}

module routeTableSpoke2 'modules/route-table.bicep' = {
  name: 'routeTableSpoke2'
  params: {
    name: '${prefix}-rt-spoke2'
    location: location
    tags: tags
    firewallPrivateIp: firewall.outputs.privateIp
  }
}

// ── Hub VNet ──
module hubVnet 'modules/hub-vnet.bicep' = {
  name: 'hubVnet'
  params: {
    name: '${prefix}-hub-vnet'
    location: location
    tags: tags
  }
}

// ── Firewall ──
module firewall 'modules/firewall.bicep' = {
  name: 'firewall'
  params: {
    name: '${prefix}-fw'
    location: location
    tags: tags
    firewallSubnetId: hubVnet.outputs.firewallSubnetId
    firewallMgmtSubnetId: hubVnet.outputs.firewallMgmtSubnetId
    firewallPolicyId: firewallPolicy.outputs.id
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
  }
}

// ── Spoke VNets ──
module spokeAksVnet 'modules/spoke-aks-vnet.bicep' = {
  name: 'spokeAksVnet'
  params: {
    name: '${prefix}-spoke1-vnet'
    location: location
    tags: tags
    routeTableId: routeTableSpoke1.outputs.id
  }
}

module spokeMgmtVnet 'modules/spoke-mgmt-vnet.bicep' = {
  name: 'spokeMgmtVnet'
  params: {
    name: '${prefix}-spoke2-vnet'
    location: location
    tags: tags
    routeTableId: routeTableSpoke2.outputs.id
  }
}

// ── VNet Peering ──
module peerHubToSpoke1 'modules/vnet-peering.bicep' = {
  name: 'peerHubToSpoke1'
  params: {
    localVnetName: '${prefix}-hub-vnet'
    remoteVnetId: spokeAksVnet.outputs.id
    peeringName: 'hub-to-spoke1'
  }
  dependsOn: [hubVnet]
}

module peerSpoke1ToHub 'modules/vnet-peering.bicep' = {
  name: 'peerSpoke1ToHub'
  params: {
    localVnetName: '${prefix}-spoke1-vnet'
    remoteVnetId: hubVnet.outputs.id
    peeringName: 'spoke1-to-hub'
  }
  dependsOn: [spokeAksVnet]
}

module peerHubToSpoke2 'modules/vnet-peering.bicep' = {
  name: 'peerHubToSpoke2'
  params: {
    localVnetName: '${prefix}-hub-vnet'
    remoteVnetId: spokeMgmtVnet.outputs.id
    peeringName: 'hub-to-spoke2'
  }
  dependsOn: [hubVnet]
}

module peerSpoke2ToHub 'modules/vnet-peering.bicep' = {
  name: 'peerSpoke2ToHub'
  params: {
    localVnetName: '${prefix}-spoke2-vnet'
    remoteVnetId: hubVnet.outputs.id
    peeringName: 'spoke2-to-hub'
  }
  dependsOn: [spokeMgmtVnet]
}

// ── Private DNS Zones ──
module privateDnsZones 'modules/private-dns-zones.bicep' = {
  name: 'privateDnsZones'
  params: {
    vnetIds: [
      hubVnet.outputs.id
      spokeAksVnet.outputs.id
      spokeMgmtVnet.outputs.id
    ]
  }
}

// ── ACR, Storage, Key Vault ──
module acr 'modules/acr.bicep' = {
  name: 'acr'
  params: {
    name: replace('${prefix}acr${uniqueString(resourceGroup().id)}', '-', '')
    location: location
    tags: tags
  }
}

module storage 'modules/storage.bicep' = {
  name: 'storage'
  params: {
    name: replace('${prefix}st${uniqueString(resourceGroup().id)}', '-', '')
    location: location
    tags: tags
  }
}

module keyVault 'modules/keyvault.bicep' = {
  name: 'keyVault'
  params: {
    name: '${prefix}-kv-${uniqueString(resourceGroup().id)}'
    location: location
    tags: tags
  }
}

// ── Application Insights ──
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: '${prefix}-appinsights'
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.outputs.id
  }
}

// ── ML Workspace ──
module mlWorkspace 'modules/ml-workspace.bicep' = {
  name: 'mlWorkspace'
  params: {
    name: '${prefix}-mlw'
    location: location
    tags: tags
    storageAccountId: storage.outputs.id
    keyVaultId: keyVault.outputs.id
    acrId: acr.outputs.id
    appInsightsId: appInsights.id
  }
}

// ── Private Endpoints ──
module privateEndpoints 'modules/private-endpoints.bicep' = {
  name: 'privateEndpoints'
  params: {
    location: location
    tags: tags
    subnetId: spokeAksVnet.outputs.peSubnetId
    mlWorkspaceId: mlWorkspace.outputs.id
    acrId: acr.outputs.id
    storageAccountId: storage.outputs.id
    keyVaultId: keyVault.outputs.id
    dnsZoneAzuremlApiId: privateDnsZones.outputs.zoneIds.azuremlApi
    dnsZoneNotebooksId: privateDnsZones.outputs.zoneIds.notebooks
    dnsZoneAcrId: privateDnsZones.outputs.zoneIds.acr
    dnsZoneBlobId: privateDnsZones.outputs.zoneIds.blob
    dnsZoneVaultId: privateDnsZones.outputs.zoneIds.vault
  }
}

// ── AKS Cluster ──
module aksCluster 'modules/aks-cluster.bicep' = {
  name: 'aksCluster'
  params: {
    name: '${prefix}-aks'
    location: location
    tags: tags
    aksSubnetId: spokeAksVnet.outputs.aksSubnetId
    aksApiServerSubnetId: spokeAksVnet.outputs.aksApiServerSubnetId
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
  }
  dependsOn: [
    peerHubToSpoke1
    peerSpoke1ToHub
    firewall
  ]
}

// ── Bastion ──
module bastion 'modules/bastion.bicep' = {
  name: 'bastion'
  params: {
    name: '${prefix}-bastion'
    location: location
    tags: tags
    bastionSubnetId: hubVnet.outputs.bastionSubnetId
  }
}

// ── Jumpbox VM ──
module jumpbox 'modules/jumpbox-vm.bicep' = {
  name: 'jumpbox'
  params: {
    name: '${prefix}-jumpbox'
    location: location
    tags: tags
    subnetId: spokeMgmtVnet.outputs.defaultSubnetId
    sshPublicKey: sshPublicKey
  }
}

// ── Flow Log Storage ──
module flowLogStorage 'modules/storage.bicep' = {
  name: 'flowLogStorage'
  params: {
    name: replace('${prefix}flow${uniqueString(resourceGroup().id)}', '-', '')
    location: location
    tags: tags
  }
}

// ── VNet Flow Logs ──
module flowLogHub 'modules/vnet-flow-log.bicep' = {
  name: 'flowLogHub'
  params: {
    location: location
    tags: tags
    vnetId: hubVnet.outputs.id
    vnetName: '${prefix}-hub-vnet'
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
    storageAccountId: flowLogStorage.outputs.id
  }
}

module flowLogSpoke1 'modules/vnet-flow-log.bicep' = {
  name: 'flowLogSpoke1'
  params: {
    location: location
    tags: tags
    vnetId: spokeAksVnet.outputs.id
    vnetName: '${prefix}-spoke1-vnet'
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
    storageAccountId: flowLogStorage.outputs.id
  }
}

module flowLogSpoke2 'modules/vnet-flow-log.bicep' = {
  name: 'flowLogSpoke2'
  params: {
    location: location
    tags: tags
    vnetId: spokeMgmtVnet.outputs.id
    vnetName: '${prefix}-spoke2-vnet'
    logAnalyticsWorkspaceId: logAnalytics.outputs.id
    storageAccountId: flowLogStorage.outputs.id
  }
}

// ── Outputs ──
output aksClusterName string = aksCluster.outputs.name
output mlWorkspaceName string = mlWorkspace.outputs.name
output logAnalyticsName string = logAnalytics.outputs.name
