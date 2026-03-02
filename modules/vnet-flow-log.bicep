param location string
param tags object = {}
param vnetId string
param vnetName string
param logAnalyticsWorkspaceId string
param storageAccountId string

// Network Watcher must exist - using implicit one
resource nsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: '${vnetName}-flowlog-nsg'
  location: location
  tags: tags
}

resource networkWatcher 'Microsoft.Network/networkWatchers@2024-01-01' existing = {
  name: 'NetworkWatcher_${location}'
}

resource flowLog 'Microsoft.Network/networkWatchers/flowLogs@2024-01-01' = {
  parent: networkWatcher
  name: '${vnetName}-flowlog'
  location: location
  tags: tags
  properties: {
    targetResourceId: nsg.id
    storageId: storageAccountId
    enabled: true
    format: {
      type: 'JSON'
      version: 2
    }
    retentionPolicy: {
      days: 30
      enabled: true
    }
    flowAnalyticsConfiguration: {
      networkWatcherFlowAnalyticsConfiguration: {
        enabled: true
        workspaceResourceId: logAnalyticsWorkspaceId
        trafficAnalyticsInterval: 10
      }
    }
  }
}
