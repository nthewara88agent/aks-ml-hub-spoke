param location string
param tags object = {}
param subnetId string

param mlWorkspaceId string
param acrId string
param storageAccountId string
param keyVaultId string

resource mlPe 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: 'pe-mlworkspace'
  location: location
  tags: tags
  properties: {
    subnet: { id: subnetId }
    privateLinkServiceConnections: [
      {
        name: 'mlworkspace'
        properties: {
          privateLinkServiceId: mlWorkspaceId
          groupIds: ['amlworkspace']
        }
      }
    ]
  }
}

resource acrPe 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: 'pe-acr'
  location: location
  tags: tags
  properties: {
    subnet: { id: subnetId }
    privateLinkServiceConnections: [
      {
        name: 'acr'
        properties: {
          privateLinkServiceId: acrId
          groupIds: ['registry']
        }
      }
    ]
  }
}

resource storageBlobPe 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: 'pe-storage-blob'
  location: location
  tags: tags
  properties: {
    subnet: { id: subnetId }
    privateLinkServiceConnections: [
      {
        name: 'storage-blob'
        properties: {
          privateLinkServiceId: storageAccountId
          groupIds: ['blob']
        }
      }
    ]
  }
}

resource kvPe 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: 'pe-keyvault'
  location: location
  tags: tags
  properties: {
    subnet: { id: subnetId }
    privateLinkServiceConnections: [
      {
        name: 'keyvault'
        properties: {
          privateLinkServiceId: keyVaultId
          groupIds: ['vault']
        }
      }
    ]
  }
}

// DNS zone group registrations
resource mlDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: mlPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'azureml-api'
        properties: { privateDnsZoneId: dnsZoneAzuremlApi.id }
      }
      {
        name: 'azureml-notebooks'
        properties: { privateDnsZoneId: dnsZoneNotebooks.id }
      }
    ]
  }
}

resource acrDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: acrPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'acr'
        properties: { privateDnsZoneId: dnsZoneAcr.id }
      }
    ]
  }
}

resource storageDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: storageBlobPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'blob'
        properties: { privateDnsZoneId: dnsZoneBlob.id }
      }
    ]
  }
}

resource kvDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: kvPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'vault'
        properties: { privateDnsZoneId: dnsZoneVault.id }
      }
    ]
  }
}

// Reference existing DNS zones
param dnsZoneAzuremlApiId string
param dnsZoneNotebooksId string
param dnsZoneAcrId string
param dnsZoneBlobId string
param dnsZoneVaultId string

resource dnsZoneAzuremlApi 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: last(split(dnsZoneAzuremlApiId, '/'))
}
resource dnsZoneNotebooks 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: last(split(dnsZoneNotebooksId, '/'))
}
resource dnsZoneAcr 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: last(split(dnsZoneAcrId, '/'))
}
resource dnsZoneBlob 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: last(split(dnsZoneBlobId, '/'))
}
resource dnsZoneVault 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: last(split(dnsZoneVaultId, '/'))
}
