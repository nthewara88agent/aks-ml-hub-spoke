param name string
param location string
param tags object = {}
param addressPrefix string = '10.2.0.0/16'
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
        name: 'default'
        properties: {
          addressPrefix: '10.2.0.0/24'
          routeTable: {
            id: routeTableId
          }
        }
      }
    ]
  }
}

output id string = vnet.id
output name string = vnet.name
output defaultSubnetId string = vnet.properties.subnets[0].id
