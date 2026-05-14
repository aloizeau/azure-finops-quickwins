# Azure FinOps Quick Wins

> **11 actions concrètes pour réduire votre facture Azure dès aujourd'hui** — requêtes KQL, scripts Azure CLI / PowerShell / Bicep, policies et documentation, basés sur le webinar [Quick Wins: Cost Optimization in Azure](https://smartcloudarchitect.fr).

Dans 80 % des organisations, on identifie **15 à 30 % d'économies** réalisables en moins d'une semaine, sans dégrader le service. Ce repository regroupe les artefacts techniques nécessaires pour activer ces économies sur votre tenant Azure.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Azure](https://img.shields.io/badge/Azure-FinOps-0078D4?logo=microsoft-azure)](https://learn.microsoft.com/azure/cost-management-billing/)
[![FinOps Framework](https://img.shields.io/badge/FinOps-Framework%202026-blue)](https://www.finops.org/framework/)

---

## Le constat

| Indicateur | Valeur | Source |
|---|---|---|
| Gaspillage moyen des dépenses cloud | **~30 %** | Flexera State of the Cloud, FinOps Foundation |
| VMs sur-dimensionnées | **~67 %** | Azure Advisor (tenants observés) |
| Économies typiques via Réservations | **15-72 %** | Microsoft (1 à 3 ans d'engagement) |
| Économies cumulées Hybrid Benefit + RI | **jusqu'à -80 %** | [Microsoft AHB pricing](https://azure.microsoft.com/pricing/offers/hybrid-benefit) |

Les causes habituelles : ressources POC oubliées, VMs allumées 24/7 alors qu'elles servent 8h/jour, disques managés orphelins, stockage en Hot tier pour des données quasi jamais lues, aucune Réservation sur des charges pourtant prévisibles.

---

## Les 11 Quick Wins

| # | Quick Win | Effort | Économies typiques | Détails |
|---|---|:---:|:---:|---|
| 1 | [Right-sizing des VMs](docs/01-rightsizing-vms.md) | Moyen | 20-40 % | Chantier de fond — 3 mois min. de métriques |
| 2 | [Auto-shutdown DEV/TEST](docs/02-auto-shutdown-dev-test.md) | Faible | **~67 %** | Le meilleur ROI/effort |
| 3 | [Spot Virtual Machines](docs/03-spot-vms.md) | Moyen | jusqu'à **-90 %** | Workloads stateless / tolérants à l'éviction |
| 4 | [Ressources orphelines](docs/04-orphan-resources.md) | Faible | 5-15 % | Disques, IPs, NICs, snapshots, CRGs |
| 5 | [Tiering du stockage Blob](docs/05-storage-tiering.md) | Faible | 30-50 % | Lifecycle Management + Smart Tier |
| 6 | [Bon type de disque managé](docs/06-managed-disks.md) | Faible | 30-60 % | Pas de Premium par défaut |
| 7 | [Réservations & Savings Plans](docs/07-reservations-savings-plans.md) | Réflexion | 15-72 % | Le quick win le plus impactant |
| 8 | [Azure Hybrid Benefit (AHB)](docs/08-azure-hybrid-benefit.md) | 1 clic | jusqu'à -80 % | Si vous avez la Software Assurance |
| 9 | [Tags + Budgets](docs/09-tags-budgets.md) | Faible | Gouvernance | Le socle de toute la démarche |
| 10 | [SQL Serverless + App Service partagés](docs/10-sql-serverless-app-service.md) | Faible | 30-80 % | Ne payez pas du compute immobilisé |
| 11 | [Coûts cachés : egress & Log Analytics](docs/11-hidden-costs-egress-logs.md) | Audit | 30-50 % | Les postes les plus sournois |

➡ **Démarrer maintenant ?** Suivez le [Plan d'action 7 jours](docs/99-action-plan-7-days.md).

---

## Structure du repository

```
.
├── docs/                       Documentation détaillée de chaque quick win
│   ├── 00-finops-tooling.md    Cost Management, Advisor, Budgets, Resource Graph
│   ├── 01-rightsizing-vms.md
│   ├── ...
│   └── 99-action-plan-7-days.md
│
├── kql/                        Requêtes Azure Resource Graph (KQL)
│   ├── orphan-resources/       Disques, IPs, NICs, snapshots, CRGs, App Service Plans...
│   ├── inventory/              Cartographie SKUs, disques Premium, tags...
│   ├── governance/             Audits de conformité (tags, SKUs autorisés, exposition publique)
│   └── cost-anomalies/         Détection d'anomalies via Log Analytics
│
├── scripts/                    Scripts d'automatisation
│   ├── az-cli/                 Bash + Azure CLI (multi-plateforme)
│   ├── powershell/             PowerShell + Az module
│   └── bicep/                  Templates Bicep (budgets, policies)
│
├── policies/                   Azure Policy definitions JSON
│
├── workbooks/                  Azure Monitor Workbooks (références)
│
└── resources/                  Liens externes, glossaire, références pricing
```

---

## Démarrage rapide

### 1. Lister vos ressources orphelines en 30 secondes

```kql
// Disques managés non rattachés (à exécuter dans Azure Resource Graph Explorer)
Resources
| where type =~ 'microsoft.compute/disks'
| where managedBy == ''
| project name, resourceGroup, location, sizeGB = properties.diskSizeGB,
          sku = sku.name, costEstimateMonthly = todouble(properties.diskSizeGB) * 0.05
| order by sizeGB desc
```

Plus de requêtes : [kql/orphan-resources/](kql/orphan-resources/).

### 2. Activer l'auto-shutdown sur toutes vos VMs DEV

```bash
# Voir scripts/az-cli/enable-auto-shutdown-vms.sh
./scripts/az-cli/enable-auto-shutdown-vms.sh \
  --resource-group rg-dev \
  --shutdown-time 1900 \
  --timezone "Romance Standard Time"
```

### 3. Créer un budget mensuel avec alertes

```bash
./scripts/az-cli/set-budget.sh \
  --subscription "<sub-id>" \
  --name "Monthly-Budget-Prod" \
  --amount 10000 \
  --alert-emails finops@company.com
```

---

## Outils natifs Azure à connaître (tous gratuits)

| Outil | Usage |
|---|---|
| **[Microsoft Cost Management](https://learn.microsoft.com/azure/cost-management-billing/)** | Analyse, exports, allocation — le tableau de bord financier du tenant |
| **[Azure Advisor — Cost](https://learn.microsoft.com/azure/advisor/advisor-reference-cost-recommendations)** | Recommandations chiffrées priorisées par impact financier |
| **[Budgets & Alertes](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)** | Détection des dérives en temps réel par scope / tag |
| **[Azure Resource Graph](https://learn.microsoft.com/azure/governance/resource-graph/)** | Requêtes KQL sur tout le tenant pour traquer l'orphelin |
| **[Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)** | Simulation avant provisionnement |
| **[Microsoft FinOps Toolkit](https://learn.microsoft.com/cloud-computing/finops/toolkit/finops-toolkit-overview)** | Templates Power BI, FinOps Hub, scripts d'export — open-source |

Détails sur leur configuration et leur usage : [docs/00-finops-tooling.md](docs/00-finops-tooling.md).

---

## Ressources externes recommandées

### Repositories GitHub indispensables

| Repo | Description |
|---|---|
| **[microsoft/finops-toolkit](https://github.com/microsoft/finops-toolkit)** | Toolkit officiel Microsoft (FinOps Hubs, Power BI, scripts PowerShell, alignement FOCUS) |
| **[dolevshor/azure-orphan-resources](https://github.com/dolevshor/azure-orphan-resources)** | 20+ requêtes KQL et un Workbook pour les ressources orphelines |
| **[Azure/azure-quickstart-templates](https://github.com/Azure/azure-quickstart-templates)** | Templates ARM/Bicep officiels |
| **[microsoft/azure-skills](https://github.com/microsoft/azure-skills)** | Skills officiels Microsoft pour Claude Code, GitHub Copilot CLI — incluant `azure-cost-optimization` |
| **[helderpinto/AzureOptimizationEngine](https://github.com/helderpinto/AzureOptimizationEngine)** | Engine communautaire d'export et de recommandations |
| **[Azure-Samples/azure-monitor-baseline-alerts](https://github.com/Azure/azure-monitor-baseline-alerts)** | Baseline d'alerting officielle Microsoft (utile pour les budgets) |

### Documentation officielle Microsoft

- [Cost Management — Overview](https://learn.microsoft.com/azure/cost-management-billing/)
- [Azure Well-Architected Framework — Cost optimization](https://learn.microsoft.com/azure/well-architected/cost-optimization/)
- [Reservations & Savings Plans](https://learn.microsoft.com/azure/cost-management-billing/reservations/)
- [Azure Hybrid Benefit](https://learn.microsoft.com/azure/virtual-machines/windows/hybrid-use-benefit-licensing)
- [Resource Graph — Samples](https://learn.microsoft.com/azure/governance/resource-graph/samples/)

### FinOps Foundation & communauté

- [FinOps Framework](https://www.finops.org/framework/) — référentiel international
- [State of FinOps](https://www.finops.org/insights/state-of-finops/) — rapport annuel
- [FOCUS — FinOps Open Cost & Usage Specification](https://focus.finops.org/) — standard multi-cloud

### Blogs et séries d'articles

- **[Série FinOps — blog.smartcloudarchitect.fr](https://blog.smartcloudarchitect.fr/series/finops)** — 6 articles techniques détaillés (ressources orphelines, Infracost en CI/CD, Smart Tier, etc.)
- [Microsoft Tech Community — Cost Management](https://techcommunity.microsoft.com/category/azure/azure_cost_management)

Liste complète : [resources/external-resources.md](resources/external-resources.md).

---

## Plan d'action 7 jours (synthèse)

| Jour | Action | Effort |
|:--:|---|:--:|
| **J1** | Audit Cost Management (top 10 services / RG, anomalies 30j) | 1/2 j |
| **J2** | Activer Advisor + 1 budget par souscription + tag inheritance | 1/2 j |
| **J3** | Auto-shutdown DEV/TEST + Spot VMs sur batchs et runners CI/CD | 1 j |
| **J4** | Lifecycle policies + nettoyage disques orphelins (KQL) | 1 j |
| **J5** | Analyse Reservations + activer Hybrid Benefit Windows/SQL | 1 j |
| **J6** | Audit Log Analytics + Basic Logs sur tables verbeuses + filtres egress | 1 j |
| **J7+** | Chantier de fond : right-sizing (collecte 3 mois métriques) | 2-3 mois |

Résultat typique : **15 à 30 % d'économies** sur la facture mensuelle pour **5 à 10 jours·homme** d'effort.

Détails et checklists : [docs/99-action-plan-7-days.md](docs/99-action-plan-7-days.md).

---

## Contribuer

Les contributions sont les bienvenues : nouvelles requêtes KQL, scripts d'automatisation, corrections, traductions. Voir [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Auteur

**Antoine Loizeau** — Senior Cloud Architect, Ex-MVP Azure 2024, MCT
- [smartcloudarchitect.fr](https://smartcloudarchitect.fr)
- [blog.smartcloudarchitect.fr](https://blog.smartcloudarchitect.fr)
- [LinkedIn](https://www.linkedin.com/in/antoineloizeau/)

Webinar **Quick Wins: Cost Optimization in Azure** organisé par [CloudDev Fusion](https://clouddevfusion.com).

---

## License

[MIT](LICENSE) — utilisable librement en interne ou comme base d'un kit FinOps client.
