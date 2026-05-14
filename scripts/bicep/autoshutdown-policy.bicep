// =============================================================================
// autoshutdown-policy.bicep
// Azure Policy "DeployIfNotExists" qui déploie un schedule d'auto-shutdown
// sur toutes les VMs taguées Environment=dev/test.
//
// Quick Win #2 — Auto-shutdown DEV/TEST
//
// Scope : Subscription
// Deploy:
//   az deployment sub create --location francecentral \
//     --template-file autoshutdown-policy.bicep
// =============================================================================

targetScope = 'subscription'

@description('Time of day to shut down (HHmm in 24h, UTC)')
param shutdownTime string = '1900'

@description('TimeZone for the shutdown schedule')
param timeZoneId string = 'Romance Standard Time'

@description('Tag values that should be enrolled')
param targetEnvironments array = ['dev','test','preprod']

resource policyDefinition 'Microsoft.Authorization/policyDefinitions@2024-05-01' = {
  name: 'deploy-vm-autoshutdown'
  properties: {
    displayName: 'Deploy auto-shutdown schedule on DEV/TEST VMs'
    description: 'Ensures every VM tagged Environment=dev/test/preprod has an auto-shutdown schedule.'
    policyType: 'Custom'
    mode: 'Indexed'
    metadata: {
      category: 'FinOps'
      version: '1.0.0'
    }
    parameters: {
      shutdownTime: {
        type: 'String'
        defaultValue: shutdownTime
      }
      timeZoneId: {
        type: 'String'
        defaultValue: timeZoneId
      }
      targetEnvironments: {
        type: 'Array'
        defaultValue: targetEnvironments
      }
    }
    policyRule: {
      if: {
        allOf: [
          { field: 'type', equals: 'Microsoft.Compute/virtualMachines' }
          { field: 'tags[\'Environment\']', in: '[parameters(\'targetEnvironments\')]' }
        ]
      }
      then: {
        effect: 'deployIfNotExists'
        details: {
          type: 'Microsoft.DevTestLab/schedules'
          name: '[concat(\'shutdown-computevm-\', field(\'name\'))]'
          existenceCondition: {
            allOf: [
              { field: 'Microsoft.DevTestLab/schedules/status', equals: 'Enabled' }
              { field: 'Microsoft.DevTestLab/schedules/taskType', equals: 'ComputeVmShutdownTask' }
            ]
          }
          roleDefinitionIds: [
            '/providers/Microsoft.Authorization/roleDefinitions/b24988ac-6180-42a0-ab88-20f7382dd24c'  // Contributor
          ]
          deployment: {
            properties: {
              mode: 'incremental'
              parameters: {
                vmName: { value: '[field(\'name\')]' }
                vmId: { value: '[field(\'id\')]' }
                location: { value: '[field(\'location\')]' }
                shutdownTime: { value: '[parameters(\'shutdownTime\')]' }
                timeZoneId: { value: '[parameters(\'timeZoneId\')]' }
              }
              template: {
                '$schema': 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
                contentVersion: '1.0.0.0'
                parameters: {
                  vmName: { type: 'String' }
                  vmId: { type: 'String' }
                  location: { type: 'String' }
                  shutdownTime: { type: 'String' }
                  timeZoneId: { type: 'String' }
                }
                resources: [
                  {
                    type: 'Microsoft.DevTestLab/schedules'
                    apiVersion: '2018-09-15'
                    name: '[concat(\'shutdown-computevm-\', parameters(\'vmName\'))]'
                    location: '[parameters(\'location\')]'
                    properties: {
                      status: 'Enabled'
                      taskType: 'ComputeVmShutdownTask'
                      dailyRecurrence: { time: '[parameters(\'shutdownTime\')]' }
                      timeZoneId: '[parameters(\'timeZoneId\')]'
                      targetResourceId: '[parameters(\'vmId\')]'
                    }
                  }
                ]
              }
            }
          }
        }
      }
    }
  }
}

resource assignment 'Microsoft.Authorization/policyAssignments@2024-05-01' = {
  name: 'autoshutdown-devtest-assignment'
  properties: {
    displayName: 'Auto-shutdown DEV/TEST VMs (assignment)'
    policyDefinitionId: policyDefinition.id
    enforcementMode: 'Default'
  }
  identity: { type: 'SystemAssigned' }
  location: deployment().location
}

output policyDefinitionId string = policyDefinition.id
output assignmentId string = assignment.id
