// =============================================================================
// vmss-spot.bicep
// VMSS configuré en mode Spot avec mix : baseline On-Demand + scale Spot
//
// Quick Win #3 — Spot VMs
//
// Pattern : 2 instances On-Demand garanties + scale Spot jusqu'à maxSpotInstances.
//
// Scope : Resource Group
// Deploy:
//   az deployment group create -g rg-batch --template-file vmss-spot.bicep \
//     --parameters vmssName=vmss-batch-spot maxSpotInstances=10
// =============================================================================

@description('VMSS name')
param vmssName string

@description('VM size for the Spot instances')
param vmSize string = 'Standard_D4s_v5'

@description('Baseline (On-Demand) instance count, always provisioned for resilience')
param baselineOnDemandCount int = 2

@description('Max total instances (baseline + spot scale)')
param maxSpotInstances int = 10

@description('Admin user for the VMs')
param adminUsername string = 'azureuser'

@description('SSH public key for admin login')
@secure()
param adminPublicKey string

@description('Spot max price (-1 = pay-as-you-go cap)')
param spotMaxPrice int = -1

@description('Image to use (Ubuntu 22.04 LTS by default)')
param imageReference object = {
  publisher: 'Canonical'
  offer: '0001-com-ubuntu-server-jammy'
  sku: '22_04-lts-gen2'
  version: 'latest'
}

@description('VNet/subnet to attach NICs to')
param subnetId string

resource vmss 'Microsoft.Compute/virtualMachineScaleSets@2024-07-01' = {
  name: vmssName
  location: resourceGroup().location
  sku: {
    name: vmSize
    tier: 'Standard'
    capacity: maxSpotInstances
  }
  properties: {
    orchestrationMode: 'Flexible'
    platformFaultDomainCount: 1
    singlePlacementGroup: false
    priorityMixPolicy: {
      baseRegularPriorityCount: baselineOnDemandCount
      regularPriorityPercentageAboveBase: 0    // 100% spot above baseline
    }
    spotRestorePolicy: {
      enabled: true
      restoreTimeout: 'PT1H'
    }
    virtualMachineProfile: {
      priority: 'Spot'
      evictionPolicy: 'Deallocate'
      billingProfile: {
        maxPrice: spotMaxPrice
      }
      osProfile: {
        computerNamePrefix: take(vmssName, 9)
        adminUsername: adminUsername
        linuxConfiguration: {
          disablePasswordAuthentication: true
          ssh: {
            publicKeys: [
              {
                path: '/home/${adminUsername}/.ssh/authorized_keys'
                keyData: adminPublicKey
              }
            ]
          }
        }
      }
      storageProfile: {
        imageReference: imageReference
        osDisk: {
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: 'StandardSSD_LRS'
          }
          deleteOption: 'Delete'
        }
      }
      networkProfile: {
        networkApiVersion: '2022-11-01'
        networkInterfaceConfigurations: [
          {
            name: '${vmssName}-nic'
            properties: {
              primary: true
              deleteOption: 'Delete'
              ipConfigurations: [
                {
                  name: 'ipconfig1'
                  properties: {
                    subnet: { id: subnetId }
                    primary: true
                  }
                }
              ]
            }
          }
        ]
      }
    }
  }
  tags: {
    Priority: 'Spot'
    CostOptimization: 'true'
  }
}

output vmssId string = vmss.id
output vmssName string = vmss.name
