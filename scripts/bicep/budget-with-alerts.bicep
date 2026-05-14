// =============================================================================
// budget-with-alerts.bicep
// Crée un budget mensuel sur la souscription courante avec 4 alertes
// (50%, 80%, 100% actuel + 110% prévu) et un Action Group email.
//
// Quick Win #9 — Tags + Budgets
//
// Scope: Subscription
// Deploy:
//   az deployment sub create --location francecentral \
//     --template-file budget-with-alerts.bicep \
//     --parameters budgetName=Monthly-Prod amount=10000 \
//                  contactEmails="['finops@example.com']"
// =============================================================================

targetScope = 'subscription'

@description('Budget name')
param budgetName string = 'Monthly-Budget'

@description('Monthly budget amount in subscription currency')
param amount int = 10000

@description('Start date (YYYY-MM-01 format)')
param startDate string = '${utcNow('yyyy-MM')}-01'

@description('End date (YYYY-MM-DD)')
param endDate string = '2030-12-31'

@description('List of contact emails for budget alerts')
param contactEmails array = []

@description('Resource group where to place the Action Group (created if missing)')
param actionGroupResourceGroup string = 'rg-finops'

@description('Location for the Action Group (RG must exist beforehand)')
param actionGroupLocation string = 'global'

@description('Action Group name')
param actionGroupName string = 'ag-budget-alerts'

// -----------------------------------------------------------------------------
// Action Group (created at subscription level requires RG; deploy separately if needed)
// Here we expect actionGroupResourceGroup to exist (rg-finops).
// -----------------------------------------------------------------------------

module actionGroupModule 'br/public:avm/res/insights/action-group:0.4.0' = if (length(contactEmails) > 0) {
  name: 'deploy-action-group'
  scope: resourceGroup(actionGroupResourceGroup)
  params: {
    name: actionGroupName
    location: actionGroupLocation
    groupShortName: take(actionGroupName, 12)
    emailReceivers: [for (email, i) in contactEmails: {
      name: 'email${i}'
      emailAddress: email
      useCommonAlertSchema: true
    }]
  }
}

// -----------------------------------------------------------------------------
// Budget with 4 alert thresholds
// -----------------------------------------------------------------------------

resource budget 'Microsoft.Consumption/budgets@2023-11-01' = {
  name: budgetName
  properties: {
    category: 'Cost'
    amount: amount
    timeGrain: 'Monthly'
    timePeriod: {
      startDate: startDate
      endDate: endDate
    }
    notifications: {
      Actual_50_Percent: {
        enabled: true
        operator: 'GreaterThan'
        threshold: 50
        thresholdType: 'Actual'
        contactEmails: contactEmails
      }
      Actual_80_Percent: {
        enabled: true
        operator: 'GreaterThan'
        threshold: 80
        thresholdType: 'Actual'
        contactEmails: contactEmails
      }
      Actual_100_Percent: {
        enabled: true
        operator: 'GreaterThanOrEqualTo'
        threshold: 100
        thresholdType: 'Actual'
        contactEmails: contactEmails
      }
      Forecast_110_Percent: {
        enabled: true
        operator: 'GreaterThan'
        threshold: 110
        thresholdType: 'Forecasted'
        contactEmails: contactEmails
      }
    }
  }
}

output budgetId string = budget.id
output budgetName string = budget.name
