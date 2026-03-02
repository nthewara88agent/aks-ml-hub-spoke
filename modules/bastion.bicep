param name string
param location string
param tags object = {}
param bastionSubnetId string

resource bastion 'Microsoft.Network/bastionHosts@2024-01-01' = {
  name: name
  location: location
  tags: tags
  sku: {
    name: 'Developer'
  }
  properties: {
    virtualNetwork: {
      id: split(bastionSubnetId, '/subnets/')[0]
    }
  }
}

output id string = bastion.id
