# Ressources externes — Azure FinOps

Compilation des liens utiles pour aller plus loin sur le FinOps Azure.

## Documentation officielle Microsoft

### Cost Management & Billing

- [Cost Management — Overview](https://learn.microsoft.com/azure/cost-management-billing/)
- [Quickstart — Explore costs](https://learn.microsoft.com/azure/cost-management-billing/costs/quick-acm-cost-analysis)
- [Tutorial — Create budgets](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-acm-create-budgets)
- [Exports vers Storage](https://learn.microsoft.com/azure/cost-management-billing/costs/tutorial-improved-exports)
- [Connecteur Power BI](https://learn.microsoft.com/power-bi/connect-data/desktop-connect-azure-cost-management)
- [Cost anomaly detection (preview)](https://learn.microsoft.com/azure/cost-management-billing/understand/analyze-unexpected-charges)

### Advisor & recommendations

- [Advisor — Cost recommendations reference](https://learn.microsoft.com/azure/advisor/advisor-reference-cost-recommendations)
- [Advisor — REST API](https://learn.microsoft.com/rest/api/advisor/)
- [Reservation recommendations API](https://learn.microsoft.com/rest/api/consumption/reservationrecommendations)

### Reservations & Savings Plans

- [Reservations overview](https://learn.microsoft.com/azure/cost-management-billing/reservations/save-compute-costs-reservations)
- [Savings Plans for Compute](https://learn.microsoft.com/azure/cost-management-billing/savings-plan/savings-plan-compute-overview)
- [Decide between Savings Plan and Reservation](https://learn.microsoft.com/azure/cost-management-billing/savings-plan/decide-between-savings-plan-reservation)
- [Reservation exchanges and refunds](https://learn.microsoft.com/azure/cost-management-billing/reservations/exchange-and-refund-azure-reservations)

### Azure Hybrid Benefit

- [Hybrid Benefit overview](https://learn.microsoft.com/azure/virtual-machines/windows/hybrid-use-benefit-licensing)
- [Hybrid Benefit pricing page](https://azure.microsoft.com/pricing/offers/hybrid-benefit/)
- [Hybrid Benefit calculator](https://azure.microsoft.com/pricing/hybrid-benefit/)
- [Hybrid Benefit for SQL](https://learn.microsoft.com/azure/azure-sql/database/cost-management?view=azuresql#azure-hybrid-benefit)
- [Hybrid Benefit for Linux (RHEL/SUSE)](https://learn.microsoft.com/azure/virtual-machines/linux/azure-hybrid-benefit-linux)

### Compute & Spot

- [Virtual Machine sizes](https://learn.microsoft.com/azure/virtual-machines/sizes)
- [Spot Virtual Machines](https://learn.microsoft.com/azure/virtual-machines/spot-vms)
- [Spot pricing & eviction rates](https://azure.microsoft.com/pricing/spot/)
- [B-series burstable VMs](https://learn.microsoft.com/azure/virtual-machines/sizes-b-series-burstable)
- [Capacity Reservations](https://learn.microsoft.com/azure/virtual-machines/capacity-reservation-overview)
- [Auto-shutdown on VMs](https://learn.microsoft.com/azure/virtual-machines/auto-shutdown-vm)
- [Start/Stop VMs v2](https://learn.microsoft.com/azure/azure-functions/start-stop-vms/overview)

### AKS

- [AKS Spot node pools](https://learn.microsoft.com/azure/aks/spot-node-pool)
- [AKS Cost Analysis](https://learn.microsoft.com/azure/aks/cost-analysis)

### Storage

- [Blob access tiers](https://learn.microsoft.com/azure/storage/blobs/access-tiers-overview)
- [Lifecycle Management overview](https://learn.microsoft.com/azure/storage/blobs/lifecycle-management-overview)
- [Last access time tracking](https://learn.microsoft.com/azure/storage/blobs/lifecycle-management-overview#move-data-based-on-last-accessed-time)
- [Managed disk types](https://learn.microsoft.com/azure/virtual-machines/disks-types)
- [Premium SSD v2](https://learn.microsoft.com/azure/virtual-machines/disks-types#premium-ssd-v2)

### SQL & App Service

- [SQL Database Serverless](https://learn.microsoft.com/azure/azure-sql/database/serverless-tier-overview)
- [App Service plans](https://learn.microsoft.com/azure/app-service/overview-hosting-plans)
- [App Service Premium V3 announcement](https://learn.microsoft.com/azure/app-service/app-service-configure-premium-tier)

### Logs, Monitor & Sentinel

- [Log Analytics cost optimization](https://learn.microsoft.com/azure/azure-monitor/logs/cost-logs)
- [Basic & Auxiliary log tiers](https://learn.microsoft.com/azure/azure-monitor/logs/basic-logs-configure)
- [Commitment Tiers](https://learn.microsoft.com/azure/azure-monitor/logs/cost-logs#commitment-tiers)
- [Sentinel billing](https://learn.microsoft.com/azure/sentinel/billing)

### Governance & policy

- [Azure Resource Graph](https://learn.microsoft.com/azure/governance/resource-graph/)
- [KQL Quickstart](https://learn.microsoft.com/azure/governance/resource-graph/concepts/query-language)
- [Resource Graph samples](https://learn.microsoft.com/azure/governance/resource-graph/samples/starter)
- [Azure Policy overview](https://learn.microsoft.com/azure/governance/policy/overview)
- [Tag resources & RGs](https://learn.microsoft.com/azure/azure-resource-manager/management/tag-resources)
- [Tag inheritance](https://learn.microsoft.com/azure/cost-management-billing/costs/enable-tag-inheritance)
- [Azure Well-Architected — Cost optimization](https://learn.microsoft.com/azure/well-architected/cost-optimization/)
- [Cloud Adoption Framework — Naming and tagging](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/naming-and-tagging)

### Pricing

- [Pricing calculator](https://azure.microsoft.com/pricing/calculator/)
- [Bandwidth pricing](https://azure.microsoft.com/pricing/details/bandwidth/)
- [Retail Prices API](https://learn.microsoft.com/rest/api/cost-management/retail-prices/azure-retail-prices)
- [Total Cost of Ownership (TCO) calculator](https://azure.microsoft.com/pricing/tco/calculator/)

---

## Repositories GitHub indispensables

### Microsoft officiels

| Repo | Description |
|---|---|
| **[microsoft/finops-toolkit](https://github.com/microsoft/finops-toolkit)** | FinOps Hubs, Power BI templates, scripts PowerShell, alignement FOCUS |
| **[microsoft/azure-skills](https://github.com/microsoft/azure-skills)** | Skills officiels Claude/GitHub Copilot CLI dont `azure-cost-optimization` |
| **[Azure/azure-quickstart-templates](https://github.com/Azure/azure-quickstart-templates)** | Templates ARM/Bicep officiels |
| **[Azure/azure-monitor-baseline-alerts](https://github.com/Azure/azure-monitor-baseline-alerts)** | Baseline d'alerting Microsoft (utile pour les budgets) |
| **[Azure/Azure-Verified-Modules](https://github.com/Azure/Azure-Verified-Modules)** | Modules Bicep/Terraform certifiés Microsoft |
| **[Azure-Samples/azure-monitor-cost-management](https://github.com/Azure-Samples/azure-monitor-cost-management)** | Exemples de gouvernance des coûts Monitor |

### Communautaires de référence

| Repo | Description |
|---|---|
| **[dolevshor/azure-orphan-resources](https://github.com/dolevshor/azure-orphan-resources)** | 20+ requêtes KQL + Workbook pour ressources orphelines |
| **[helderpinto/AzureOptimizationEngine](https://github.com/helderpinto/AzureOptimizationEngine)** | Engine communautaire d'export et de recommandations |
| **[mivano/azure-cost-cli](https://github.com/mivano/azure-cost-cli)** | CLI pour exporter et analyser les coûts Azure |
| **[infracost/infracost](https://github.com/infracost/infracost)** | Estimation des coûts dans la CI/CD (Terraform) |
| **[komiser-io/komiser](https://github.com/tailwarden/komiser)** | Dashboard multi-cloud FinOps open-source |
| **[awslabs/aws-cost-explorer-report](https://github.com/awslabs/aws-cost-explorer-report)** | Référence multi-cloud (pour comparaison) |

---

## FinOps Foundation

- **[FinOps Framework](https://www.finops.org/framework/)** — référentiel international
- **[FOCUS — FinOps Open Cost & Usage Specification](https://focus.finops.org/)** — standard multi-cloud
- **[State of FinOps](https://www.finops.org/insights/state-of-finops/)** — rapport annuel
- **[FinOps Certified Practitioner](https://www.finops.org/certifications/)** — certification individuelle
- **[FinOps Slack](https://www.finops.org/community/get-involved/)** — communauté

---

## Communauté Azure francophone

- **[CloudDev Fusion](https://clouddevfusion.com)** — communauté cloud francophone, organisation d'événements
- **[Microsoft Tech Community Azure](https://techcommunity.microsoft.com/category/azure)** — forums officiels Microsoft
- **[Azure Cost Management blog](https://techcommunity.microsoft.com/category/azure/azure_cost_management)** — actualités produit

---

## Blogs & séries d'articles

### Smart Cloud Architect (FR)

- **[Série FinOps complète](https://blog.smartcloudarchitect.fr/series/finops)** — 6 articles techniques
  - Identifier vos ressources Azure orphelines
  - Infracost en CI/CD
  - Smart Tier (Storage)
  - Azure golden rules FinOps
  - Et plus...

### Microsoft FastTrack

- [**Azure Orphan Resources**](https://techcommunity.microsoft.com/blog/fasttrackforazureblog/azure-orphan-resources/3492198) — méthodologie + Workbook officiel
- [**FastTrack for Azure blog**](https://techcommunity.microsoft.com/blog/fasttrackforazureblog) — guides techniques

---

## Outils et plateformes

### Outils Microsoft

| Outil | Description |
|---|---|
| **Azure Copilot** (intégré Cost Management) | Questions en langage naturel sur la facture |
| **FinOps Toolkit** | Templates Power BI + FinOps Hubs |
| **Azure MCP Server** | Exposition des données Azure aux LLMs externes via MCP |

### Plateformes tierces

| Plateforme | Forces |
|---|---|
| Apptio / CloudHealth | Leader multi-cloud entreprise |
| Cloudability | Multi-cloud, Reservations automation |
| Finout | Plateforme FinOps avec agent IA "Billy" |
| CloudZero | Allocation coûts AI / par feature |
| Vantage | Multi-cloud, dashboards visuels |

### Open-source / DIY

| Outil | Description |
|---|---|
| Komiser | Dashboard multi-cloud open-source |
| Infracost | Estimation coûts dans Terraform PR |
| azure-cost-cli | Export et reporting depuis CLI |
| OpenCost | Standard CNCF pour Kubernetes |

---

## Formations & certifications

- **[Microsoft Learn — FinOps Learning Path](https://learn.microsoft.com/training/paths/microsoft-azure-well-architected-framework/)**
- **[FinOps Foundation — Certified Practitioner](https://www.finops.org/certifications/)**
- **[Microsoft Certified: Azure Solutions Architect Expert](https://learn.microsoft.com/certifications/azure-solutions-architect/)** (inclut Cost optimization)

---

## Outils complémentaires recommandés

- **[Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)** — simulation avant provisionnement
- **[Azure TCO Calculator](https://azure.microsoft.com/pricing/tco/calculator/)** — comparaison on-prem vs cloud
- **[Azure Spot pricing page](https://azure.microsoft.com/pricing/spot/)** — eviction rates par SKU/région
- **[Azure Hybrid Benefit Savings Calculator](https://azure.microsoft.com/pricing/hybrid-benefit/)**
