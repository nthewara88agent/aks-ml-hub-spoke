param name string
param location string
param tags object = {}
param addressPrefix string = '10.1.0.0/16'
param routeTableId string

resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: 'aks-subnet'
        properties: {
          addressPrefix: '10.1.0.0/22'
          routeTable: {
            id: routeTableId
          }
        }
      }
      {
        name: 'pe-subnet'
        properties: {
          addressPrefix: '10.1.4.0/24'
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
      {
        name: 'aks-apiserver-subnet'
        properties: {
          addressPrefix: '10.1.5.0/28'
          delegations: [
            {
              name: 'aks-delegation'
              properties: {
                serviceName: 'Microsoft.ContainerService/managedClusters'
              }
            }
          ]
        }
      }
    ]
  }
}

output id string = vnet.id
output name string = vnet.name
output aksSubnetId string = vnet.properties.subnets[0].id
output peSubnetId string = vnet.properties.subnets[1].id
output aksApiServerSubnetId string = vnet.properties.subnets[2].id
