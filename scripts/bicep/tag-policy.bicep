// =============================================================================
// tag-policy.bicep
// Déploie une initiative Azure Policy "Require FinOps tags" au niveau MG.
//
// Quick Win #9 — Tags + Budgets
//
// Policies incluses :
//   - Require Environment tag on Resource Groups (Deny)
//   - Require Owner tag on Resource Groups (Deny)
//   - Require CostCenter tag on Resource Groups (Deny)
//   - Inherit tags from resource group to resources (Modify)
//
// Scope : Management Group
// Deploy:
//   az deployment mg create --management-group-id <mg-id> \
//     --location francecentral --template-file tag-policy.bicep
// =============================================================================

targetScope = 'managementGroup'

@description('Management Group ID (without the /providers prefix)')
param managementGroupId string = managementGroup().name

@description('Initiative display name')
param initiativeDisplayName string = 'FinOps - Require tags'

// Built-in policy definition IDs
var requireTagAndValueOnRgs = '/providers/Microsoft.Authorization/policyDefinitions/8ce3da23-7156-49e4-b145-24f95f9dcb46'
var inheritTagFromRG = '/providers/Microsoft.Authorization/policyDefinitions/4f9dc7db-30c1-420c-b61a-e1d640128d26'

resource initiative 'Microsoft.Authorization/policySetDefinitions@2024-05-01' = {
  name: 'finops-require-tags'
  properties: {
    displayName: initiativeDisplayName
    description: 'Enforce Environment, Owner, CostCenter tags on resource groups + inherit to resources'
    policyType: 'Custom'
    metadata: {
      category: 'FinOps'
      version: '1.0.0'
    }
    parameters: {}
    policyDefinitions: [
      {
        policyDefinitionReferenceId: 'require-environment-tag-on-rg'
        policyDefinitionId: requireTagAndValueOnRgs
        parameters: {
          tagName: { value: 'Environment' }
        }
      }
      {
        policyDefinitionReferenceId: 'require-owner-tag-on-rg'
        policyDefinitionId: requireTagAndValueOnRgs
        parameters: {
          tagName: { value: 'Owner' }
        }
      }
      {
        policyDefinitionReferenceId: 'require-costcenter-tag-on-rg'
        policyDefinitionId: requireTagAndValueOnRgs
        parameters: {
          tagName: { value: 'CostCenter' }
        }
      }
      {
        policyDefinitionReferenceId: 'inherit-environment'
        policyDefinitionId: inheritTagFromRG
        parameters: {
          tagName: { value: 'Environment' }
        }
      }
      {
        policyDefinitionReferenceId: 'inherit-owner'
        policyDefinitionId: inheritTagFromRG
        parameters: {
          tagName: { value: 'Owner' }
        }
      }
    ]
  }
}

resource assignment 'Microsoft.Authorization/policyAssignments@2024-05-01' = {
  name: 'finops-require-tags-assignment'
  properties: {
    displayName: 'FinOps - Require tags (assignment)'
    policyDefinitionId: initiative.id
    enforcementMode: 'Default'
  }
  identity: {
    type: 'SystemAssigned'
  }
  location: deployment().location
}

output initiativeId string = initiative.id
output assignmentId string = assignment.id
