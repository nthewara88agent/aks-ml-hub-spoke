param vnetIds array

var zones = [
  'privatelink.api.azureml.ms'
  'privatelink.notebooks.azure.net'
  'privatelink.azurecr.io'
  'privatelink.blob.core.windows.net'
  'privatelink.vaultcore.azure.net'
  'privatelink.azmk8s.io'
]

resource dnsZones 'Microsoft.Network/privateDnsZones@2024-06-01' = [for zone in zones: {
  name: zone
  location: 'global'
}]

resource vnetLinks 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = [for combo in flatten([for (zone, zi) in zones: [for (vnetId, vi) in vnetIds: { zi: zi, vi: vi, zone: zone, vnetId: vnetId }]]): {
  parent: dnsZones[combo.zi]
  name: '${replace(combo.zone, '.', '-')}-link-${combo.vi}'
  location: 'global'
  properties: {
    virtualNetwork: { id: combo.vnetId }
    registrationEnabled: false
  }
}]

output zoneIds object = {
  azuremlApi: dnsZones[0].id
  notebooks: dnsZones[1].id
  acr: dnsZones[2].id
  blob: dnsZones[3].id
  vault: dnsZones[4].id
  azmk8s: dnsZones[5].id
}
