# Azure Monitor Workbooks

Cette section référence les workbooks Azure Monitor utiles pour le FinOps, et présente un workbook de démarrage.

## Workbooks officiels Microsoft

### Cost & Optimization

- **[Cost Optimization Workbook](https://learn.microsoft.com/azure/cost-management-billing/costs/cost-optimization-workbook)** — workbook officiel Microsoft, fournit des insights groupés et exécutables
- **[Azure Optimization Engine — Workbook](https://github.com/helderpinto/AzureOptimizationEngine/tree/master/views)** — workbook communautaire couplé à AOE

### FastTrack for Azure

- **[Orphan Resources Workbook](https://techcommunity.microsoft.com/blog/fasttrackforazureblog/azure-orphan-resources/3492198)** — workbook officiel FastTrack qui agrège les requêtes du repo dolevshor/azure-orphan-resources

### Sentinel / Log Analytics

- **[Workspace Usage workbook](https://learn.microsoft.com/azure/azure-monitor/logs/cost-logs#monitor-usage-and-estimated-costs)** — analyse de coûts ingestion par table
- **[Cost Management workbook for Microsoft Sentinel](https://learn.microsoft.com/azure/sentinel/billing-monitor-costs)**

## Importer un workbook

### Via portail

1. Azure Monitor → **Workbooks** → **+ New** → ouvrir l'éditeur
2. Cliquer sur **`</>`** (advanced editor) → coller le JSON du workbook
3. Sauvegarder (My workbook ou shared)

### Via Bicep

```bicep
resource workbook 'Microsoft.Insights/workbooks@2023-06-01' = {
  name: guid('finops-cost-workbook')
  location: resourceGroup().location
  kind: 'shared'
  properties: {
    displayName: 'FinOps - Cost overview'
    serializedData: loadTextContent('cost-overview.workbook.json')
    category: 'workbook'
    sourceId: subscription().id
    version: '1.0'
  }
}
```

## Workbook de démarrage : cost-overview

Un workbook minimal avec 4 sections :
1. **Top services** par coût (graphique camembert)
2. **Top resource groups** (table)
3. **Évolution mensuelle** (graphique ligne)
4. **Orphan resources** (table avec lien vers KQL)

➡ **À venir** : `cost-overview.workbook.json` (template prêt à importer).

Pour démarrer rapidement, le workbook officiel **[Cost Optimization Workbook](https://learn.microsoft.com/azure/cost-management-billing/costs/cost-optimization-workbook)** est largement suffisant.

## Liens utiles

- [Azure Monitor Workbooks — Overview](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-overview)
- [Workbook gallery](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-templates)
- [Authoring guide](https://learn.microsoft.com/azure/azure-monitor/visualize/workbooks-create-workbook)
