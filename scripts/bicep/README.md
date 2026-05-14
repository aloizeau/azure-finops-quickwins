# Bicep templates

Templates Infrastructure-as-Code Bicep pour les actions FinOps qui méritent d'être versionnées.

## Pré-requis

```bash
az --version             # Azure CLI 2.50+ (Bicep CLI inclus)
az bicep version         # ou : az bicep install
```

## Templates

| Template | Scope | Description |
|---|---|---|
| [budget-with-alerts.bicep](budget-with-alerts.bicep) | Subscription | Budget mensuel + Action Group + alertes 50/80/100/110 % |
| [tag-policy.bicep](tag-policy.bicep) | Management Group | Policy "Require tag" + initiative |
| [vmss-spot.bicep](vmss-spot.bicep) | Resource Group | VMSS avec Spot mix (baseline On-Demand + scale Spot) |
| [autoshutdown-policy.bicep](autoshutdown-policy.bicep) | Subscription | Policy DeployIfNotExists pour auto-shutdown DEV/TEST |

## Déploiement

### Subscription scope

```bash
az deployment sub create \
  --location francecentral \
  --template-file budget-with-alerts.bicep \
  --parameters budgetName=Monthly-Prod amount=10000 contactEmails=finops@example.com
```

### Resource Group scope

```bash
az deployment group create \
  --resource-group rg-batch \
  --template-file vmss-spot.bicep \
  --parameters vmssName=vmss-batch-spot maxSpotInstances=10
```

### Management Group scope

```bash
az deployment mg create \
  --management-group-id <mg-id> \
  --location francecentral \
  --template-file tag-policy.bicep
```

## Validation préalable

Always run a what-if before applying :

```bash
az deployment sub what-if \
  --location francecentral \
  --template-file budget-with-alerts.bicep \
  --parameters @params.json
```
