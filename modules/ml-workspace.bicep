param name string
param location string
param tags object = {}
param storageAccountId string
param keyVaultId string
param acrId string
param appInsightsId string

resource mlWorkspace 'Microsoft.MachineLearningServices/workspaces@2024-04-01' = {
  name: name
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    friendlyName: name
    storageAccount: storageAccountId
    keyVault: keyVaultId
    containerRegistry: acrId
    applicationInsights: appInsightsId
    publicNetworkAccess: 'Disabled'
  }
}

output id string = mlWorkspace.id
output name string = mlWorkspace.name
