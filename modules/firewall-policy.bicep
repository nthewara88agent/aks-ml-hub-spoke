param name string
param location string
param tags object = {}

resource policy 'Microsoft.Network/firewallPolicies@2024-01-01' = {
  name: name
  location: location
  tags: tags
  properties: {
    sku: {
      tier: 'Standard'
    }
    threatIntelMode: 'Alert'
  }
}

resource ruleCollectionGroup 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-01-01' = {
  parent: policy
  name: 'DefaultRuleCollectionGroup'
  properties: {
    priority: 200
    ruleCollections: [
      {
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        name: 'AKS-Network-Rules'
        priority: 100
        action: {
          type: 'Allow'
        }
        rules: [
          {
            ruleType: 'NetworkRule'
            name: 'AllowAKSTunnel-UDP'
            sourceAddresses: ['10.1.0.0/16']
            destinationAddresses: ['AzureCloud']
            destinationPorts: ['1194']
            ipProtocols: ['UDP']
          }
          {
            ruleType: 'NetworkRule'
            name: 'AllowAKSTunnel-TCP'
            sourceAddresses: ['10.1.0.0/16']
            destinationAddresses: ['AzureCloud']
            destinationPorts: ['9000']
            ipProtocols: ['TCP']
          }
          {
            ruleType: 'NetworkRule'
            name: 'AllowHTTPS'
            sourceAddresses: ['10.0.0.0/8']
            destinationAddresses: ['*']
            destinationPorts: ['443']
            ipProtocols: ['TCP']
          }
          {
            ruleType: 'NetworkRule'
            name: 'AllowNTP'
            sourceAddresses: ['10.0.0.0/8']
            destinationFqdns: ['ntp.ubuntu.com']
            destinationPorts: ['123']
            ipProtocols: ['UDP']
          }
          {
            ruleType: 'NetworkRule'
            name: 'AllowRFC1918'
            sourceAddresses: ['10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16']
            destinationAddresses: ['10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16']
            destinationPorts: ['*']
            ipProtocols: ['Any']
          }
        ]
      }
      {
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        name: 'AKS-FQDN-Rules'
        priority: 200
        action: {
          type: 'Allow'
        }
        rules: [
          {
            ruleType: 'ApplicationRule'
            name: 'AllowAKSFQDNs'
            sourceAddresses: ['10.1.0.0/16']
            protocols: [
              {
                protocolType: 'Https'
                port: 443
              }
            ]
            targetFqdns: [
              'mcr.microsoft.com'
              '*.data.mcr.microsoft.com'
              'management.azure.com'
              'login.microsoftonline.com'
              'packages.microsoft.com'
              'acs-mirror.azurefd.net'
            ]
          }
          {
            ruleType: 'ApplicationRule'
            name: 'AllowAzureMLFQDNs'
            sourceAddresses: ['10.1.0.0/16']
            protocols: [
              {
                protocolType: 'Https'
                port: 443
              }
            ]
            targetFqdns: [
              'ml.azure.com'
              '*.ml.azure.com'
              '*.azureml.ms'
              '*.notebooks.azure.net'
              '*.experiments.azureml.net'
              '*.azmk8s.io'
              '*.hcp.australiaeast.azmk8s.io'
              '*.tun.australiaeast.azmk8s.io'
            ]
          }
        ]
      }
    ]
  }
}

output id string = policy.id
