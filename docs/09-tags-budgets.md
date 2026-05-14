# Quick Win #9 — Tags + Budgets : la base de la gouvernance

> **Sans tags, vous êtes aveugle. Sans budgets, vous êtes sourd.**
> Les deux ensemble font 80 % du travail de gouvernance FinOps.

## Les 5 tags incontournables à imposer dès demain

| Tag | Valeurs typiques | Pourquoi |
|---|---|---|
| **Environment** | `prod` / `preprod` / `dev` / `test` | Politiques d'auto-shutdown, allocation budgétaire |
| **CostCenter** | Code analytique (`CC-1234`) | Refacturation interne, suivi par BU |
| **Owner** | `email@company.com` | Notification anomalies, ressources orphelines |
| **Application** | Nom du produit/service | TCO par application, décisions d'archi |
| **Project** | Code projet ou ticket | Coût des POCs, ressources temporaires |

> **Owner doit être un email valide**, pas un nom. Sinon impossible d'envoyer des notifications automatiques.

---

## Imposer les tags

### Méthode 1 — Azure Policy "Require tag and its value"

Bloque la création de ressources sans le tag obligatoire.

```bash
# Liste des definitions built-in
az policy definition list --query "[?contains(displayName, 'Require a tag')].{Name:displayName, Id:name}" -o table
```

Built-in à utiliser :
- `Require a tag and its value on resources` (`1e30110a-5ceb-460c-a204-c1c3969c6d62`)
- `Require a tag and its value on resource groups` (`8ce3da23-7156-49e4-b145-24f95f9dcb46`)

### Méthode 2 — Tag inheritance (depuis fin 2022)

Depuis 2022, on peut **hériter automatiquement** les tags du Resource Group sur les ressources.

```bash
# Activer le tag inheritance (Cost Management settings)
# Via portail uniquement pour le moment : Cost Management → Manage tag inheritance
```

➡ Gratuit, à activer dans Cost Management settings. Réduit drastiquement la friction d'application des tags.

### Méthode 3 — Tag Compliance report dans Azure Policy

Compliance dashboard sous Azure Policy → ouverture de PRs Bicep/Terraform automatiques pour combler les manques.

---

## Audit — ressources sans tags obligatoires

```kql
// Ressources sans tag Environment
Resources
| where type !in (
    'microsoft.resources/subscriptions',
    'microsoft.resources/resourcegroups',
    'microsoft.compute/virtualmachines/extensions',
    'microsoft.network/networkinterfaces'
)
| extend hasEnvTag = isnotempty(tags.Environment)
| where hasEnvTag == false
| project id, name, resourceGroup, type, location, subscriptionId
| order by type, resourceGroup
```

```kql
// Tag compliance — vue par type de ressource
Resources
| where type startswith 'microsoft.compute' or type startswith 'microsoft.storage' or type startswith 'microsoft.sql'
| extend missingEnv = iff(isnotempty(tags.Environment), 0, 1),
         missingOwner = iff(isnotempty(tags.Owner), 0, 1),
         missingCostCenter = iff(isnotempty(tags.CostCenter), 0, 1)
| summarize total = count(),
            noEnv = sum(missingEnv),
            noOwner = sum(missingOwner),
            noCostCenter = sum(missingCostCenter) by type
| extend complianceEnv = round(100.0 * (total - noEnv) / total, 1)
| order by total desc
```

Voir [kql/governance/missing-tags.kql](../kql/governance/missing-tags.kql).

---

## Budgets

Un **budget** Azure se définit avec :
- Un **scope** (subscription, RG, MG, ou tag)
- Un **montant**
- Une **période** (mensuelle, trimestrielle, annuelle)
- Des **alertes** à X % du budget

### Scopes possibles

| Scope | Cas d'usage |
|---|---|
| **Subscription** | Suivi global par environnement |
| **Resource Group** | Suivi projet |
| **Management Group** | Suivi BU ou département |
| **Tag** | Refacturation cross-projets |

### Création via CLI

```bash
az consumption budget create \
  --budget-name "Budget-Dev-Monthly" \
  --amount 5000 \
  --category Cost \
  --time-grain Monthly \
  --start-date 2026-06-01 \
  --end-date 2030-12-31 \
  --notification "actual_GreaterThan_80_Percent" \
    enabled=true \
    operator=GreaterThan \
    threshold=80 \
    contactEmails=finops@company.com,dev-team@company.com
```

Voir [scripts/az-cli/set-budget.sh](../scripts/az-cli/set-budget.sh) et [scripts/bicep/budget-with-alerts.bicep](../scripts/bicep/budget-with-alerts.bicep) (recommandé : version Bicep avec Action Group).

### Démo type — budget par tag

```bash
# Budget sur l'environnement DEV (tag Environment = dev), 5000 €/mois
# Via portail Azure : Cost Management → Budgets → Add → Filter on Tag "Environment = dev"
```

### Action Groups pour notification

Pour pousser au-delà du simple email, créer un **Action Group** qui peut :
- Envoyer un SMS / appel téléphonique
- Déclencher une **Logic App** (notification Teams/Slack, ticket Jira)
- Invoquer une **Function** Azure (ex: stopper les VMs taguées DEV)
- Webhook custom

### Important

Un budget Azure **n'arrête pas automatiquement les ressources** quand atteint. Il déclenche juste des alertes ou Action Groups. Pour un **cap dur**, c'est manuel ou via Logic App custom.

---

## Tag inheritance — recommandation

Activer dans **Cost Management → Cost analysis settings** :

> ✅ Inherit tags from subscription/resource group to resources

Conséquence : les **rapports** Cost Management appliquent les tags du parent même si la ressource elle-même ne les a pas. Gratuit, sans risque.

---

## Pattern recommandé

```mermaid
graph TD
  A[Tagger les RGs : Environment + CostCenter] --> B[Activer tag inheritance]
  B --> C[Créer budgets par tag CostCenter]
  C --> D[Action Group → Notification + Logic App]
  D --> E[Logic App stoppe VMs dev si budget dépassé]
  A --> F[Azure Policy : Require tag Environment]
```

---

## Économies indirectes

Les tags + budgets ne sauvent pas d'argent **directement**, mais ils permettent :

- **Refacturation correcte** : IT devient un coût visible par BU, plus un coût caché → discussions plus saines
- **Détection précoce** des dérives (anomalies, runaway costs)
- **Allocation des Réservations** : Cost Management peut allouer le bénéfice RI par tag
- **Compliance et audit** : preuve d'usage par projet pour TVA, R&D crédits

ROI réel : **20-30 % de réduction des dépenses inutiles** dans les 6 mois suivant l'instauration d'une gouvernance par tags + budgets.

---

## Recommandation pratique

Commencer simple :
1. **2 tags** obligatoires (Environment + Owner)
2. **1 budget** par souscription avec alerts 50/80/100/110 %
3. **Tag inheritance** activé

C'est déjà énorme. Ajouter CostCenter / Application / Project quand l'organisation s'est habituée.

---

## Liens utiles

- [Tag resources, RGs, subscriptions](https://learn.microsoft.com/azure/azure-resource-manager/management/tag-resources)
- [Cost Management tag inheritance](https://learn.microsoft.com/azure/cost-management-billing/costs/enable-tag-inheritance)
- [Budgets — Tutorial](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
- [Action Groups](https://learn.microsoft.com/azure/azure-monitor/alerts/action-groups)
- [Tag Governance — Cloud Adoption Framework](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/naming-and-tagging)

---

## Artefacts du repo

- [scripts/az-cli/set-budget.sh](../scripts/az-cli/set-budget.sh)
- [scripts/bicep/budget-with-alerts.bicep](../scripts/bicep/budget-with-alerts.bicep)
- [scripts/bicep/tag-policy.bicep](../scripts/bicep/tag-policy.bicep)
- [policies/require-tags.json](../policies/require-tags.json)
- [kql/governance/missing-tags.kql](../kql/governance/missing-tags.kql)

---

**Précédent** : [08 — Azure Hybrid Benefit](08-azure-hybrid-benefit.md) · **Suivant** : [10 — SQL Serverless + App Service partagés](10-sql-serverless-app-service.md)
