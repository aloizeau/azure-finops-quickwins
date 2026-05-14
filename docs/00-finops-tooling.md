# 00 — Outils natifs Azure pour le FinOps

> Les 4 outils natifs **gratuits** à connaître avant d'attaquer les quick wins, plus un bonus open-source officiel Microsoft.

## 1. Microsoft Cost Management

Le tableau de bord financier de votre tenant. Inclus gratuitement dans toute souscription Azure.

### Capacités principales

- Vue **Cost analysis** : par souscription, RG, service, région, tag, ressource
- **Forecasting** automatique de fin de mois
- **Exports** programmés (CSV vers un Storage Account)
- Branchement **Power BI** via le connecteur officiel
- Détection d'anomalies (preview)

### Le rituel mensuel à instaurer (15 min/mois)

| À regarder | Question à se poser |
|---|---|
| Top 5 services par coût | Surprise vs prévision ? |
| Évolution mensuelle (forecast) | Trajectoire vs budget annuel |
| Coûts par tag (équipes / projets) | Refacturation à jour ? |
| Coûts par région | Egress inter-régions à investiguer |
| Anomalies (pic soudain) | Cause identifiée et traitée ? |

### Astuce non documentée

Le bouton **Save view** en haut à droite permet de créer une vue "Top services PROD" partageable. Plus besoin de refaire les filtres à chaque fois. Vous pouvez ensuite l'épingler comme tile dans un dashboard Azure.

### Liens

- [Cost Management — Quickstart](https://learn.microsoft.com/azure/cost-management-billing/costs/quick-acm-cost-analysis)
- [Exports vers un Storage Account](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-improved-exports)
- [Connecteur Power BI](https://learn.microsoft.com/power-bi/connect-data/desktop-connect-azure-cost-management)
- [Azure Cost CLI (community)](https://github.com/mivano/azure-cost-cli)

---

## 2. Azure Advisor — Cost

La meilleure source de **quick wins chiffrés**. Azure analyse vos métriques (CPU, mémoire, IOPS) et propose des actions priorisées par impact financier.

### Types de recommandations Cost

- **Right-size or shutdown** underutilized VMs
- **Reserved Instances** recommendations (compute, SQL, Cosmos DB...)
- **Savings Plan** recommendations
- **Idle public IPs / VPN gateways / Application Gateways**
- **Unattached managed disks**

### Limite à connaître

Les recommandations Right-size sont basées sur les **7-14 derniers jours** uniquement. Pour la production, considérez-les comme un point de départ mais **vérifiez sur 3 mois minimum** via Azure Monitor (voir [01-rightsizing-vms.md](01-rightsizing-vms.md)).

### Récupérer les recommandations en CLI

```bash
# Toutes les recommandations de catégorie Cost
az advisor recommendation list --category Cost --output table

# Filtrer sur le type Right-size
az advisor recommendation list --category Cost \
  --query "[?shortDescription.solution=='Right-size or shutdown underutilized virtual machines']"
```

### Liens

- [Advisor — Cost recommendations reference](https://learn.microsoft.com/azure/advisor/advisor-reference-cost-recommendations)
- [Advisor — REST API](https://learn.microsoft.com/rest/api/advisor/)

---

## 3. Budgets & Alertes

À mettre en place **immédiatement** après avoir lu cette section. Vous fixez un seuil mensuel et Azure vous envoie un mail à 50 / 80 / 100 / 110 %.

### Scopes possibles

| Scope | Cas d'usage |
|---|---|
| **Subscription** | Suivi global par environnement |
| **Resource Group** | Suivi projet |
| **Management Group** | Suivi BU ou département |
| **Tag** (depuis 2023) | Refacturation cross-projets |

### Point important

Un budget Azure **n'arrête pas automatiquement les ressources** quand atteint. Il déclenche des **alertes** et peut invoquer un **Action Group** (Logic App, Function, Runbook).

Pour un **cap dur**, il faut implémenter une Logic App qui, sur déclenchement, dé-alloue ou supprime des ressources tagguées.

### Création d'un budget en CLI

```bash
az consumption budget create \
  --budget-name "Monthly-Budget-Prod" \
  --amount 10000 \
  --time-grain Monthly \
  --start-date 2026-01-01 \
  --end-date 2030-12-31 \
  --category Cost
```

Pour des paramètres avancés (alertes multiples, action groups), utiliser Bicep : voir [scripts/bicep/budget-with-alerts.bicep](../scripts/bicep/budget-with-alerts.bicep).

### Liens

- [Tutorial — Create budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
- [Manage costs with budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/cost-mgt-best-practices)

---

## 4. Azure Resource Graph

L'outil power-user. Avec une requête **KQL** en 5 lignes, vous interrogez **tout le tenant** (toutes souscriptions, toutes régions) en quelques secondes.

### Cas d'usage FinOps

- Lister toutes les ressources orphelines (disques, IPs, NICs, snapshots)
- Inventaire des SKUs déployés (VMs, disques Premium, App Service Plans)
- Audit de conformité (tags manquants, ressources non chiffrées, exposition publique)

### Accès

- **Portail Azure → Resource Graph Explorer** (UI interactive)
- **Azure CLI** : `az graph query -q "<KQL>"`
- **PowerShell** : `Search-AzGraph -Query "<KQL>"`
- **REST API** : `POST https://management.azure.com/providers/Microsoft.ResourceGraph/resources?api-version=2022-10-01`

### Exemple : disques orphelins

```kql
Resources
| where type =~ 'microsoft.compute/disks'
| where managedBy == ''
| project name, resourceGroup, location, sizeGB = properties.diskSizeGB,
          sku = sku.name, subscriptionId
| order by sizeGB desc
```

Bibliothèque complète : voir [kql/](../kql/).

### Liens

- [Azure Resource Graph — Documentation](https://learn.microsoft.com/azure/governance/resource-graph/)
- [KQL Quickstart](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)
- [Bibliothèque officielle d'exemples KQL](https://learn.microsoft.com/azure/governance/resource-graph/samples/starter)

---

## BONUS — Microsoft FinOps Toolkit

Une fois que vous maîtrisez les 4 outils natifs, l'étape suivante est le **FinOps Toolkit**, projet open-source maintenu par Microsoft.

### Ce qu'il apporte

- **Templates Power BI** prêts à brancher sur vos exports Cost Management (vues consolidées multi-souscriptions, allocation par BU, forecast)
- **FinOps Hub** : déploiement Bicep qui automatise l'ingestion des données de coûts dans Azure Data Explorer et expose des rapports
- **Scripts PowerShell** d'optimisation packagés
- **Alignement FOCUS** (FinOps Open Cost & Usage Specification) — utile en multi-cloud

### Quand l'adopter

| Maturité | Recommandation |
|---|---|
| Dépenses < 10 k€/mois sur Azure | Rester sur Cost Management + KQL ad-hoc |
| 10-50 k€/mois | Power BI + exports Cost Management |
| **> 50 k€/mois** | **Déployer FinOps Hub + Power BI Toolkit** |
| Multi-cloud + besoin FOCUS | FinOps Hub avec mapping FOCUS activé |

### Liens

- **GitHub** : [microsoft/finops-toolkit](https://github.com/microsoft/finops-toolkit)
- **Documentation** : [learn.microsoft.com/cloud-computing/finops/toolkit/](https://learn.microsoft.com/cloud-computing/finops/toolkit/finops-toolkit-overview)
- **FinOps Hub** : [Architecture](https://learn.microsoft.com/cloud-computing/finops/toolkit/hubs/finops-hubs-overview)

---

## Récapitulatif : la stack FinOps minimale

| Outil | Setup | Maintenance | Quand l'utiliser |
|---|:---:|:---:|---|
| Cost Management | 0 min | 15 min/mois | Toujours — rituel mensuel |
| Azure Advisor | 0 min | 30 min/trimestre | Avant chaque revue de quick wins |
| Budgets | 5 min / sub | 0 | Sur **chaque** souscription |
| Resource Graph | 0 min | À la demande | Audit, chasse aux orphelins |
| FinOps Toolkit | 1/2 j | 1 j/mois | À partir de 50 k€/mois |

---

## Prochain : [01 — Right-sizing des VMs](01-rightsizing-vms.md)
