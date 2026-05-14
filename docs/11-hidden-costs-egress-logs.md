# Quick Win #11 — Les coûts cachés : egress réseau & Log Analytics

> **Économies typiques** : 30-50 % sur les postes egress et Monitor/Sentinel
> **Effort** : Audit moyen
> **Risque** : Faible (les actions sont réversibles)

Les deux postes les plus **sournois** car invisibles tant qu'on ne les regarde pas spécifiquement.

---

## Partie A — Egress réseau

### Règle d'or Azure

| Direction | Facturation |
|---|---|
| **Entrant (ingress)** | **Gratuit** |
| **Sortant Internet (egress)** | ~0,08 €/Go au-delà des 5 premiers Go/mois |
| **Inter-régions** | ~0,02 €/Go |
| **Intra-région, inter-AZ** | Variable selon le service |
| **Intra-région, intra-AZ** | Variable |

### Cas typiques de "fuites"

1. App déployée multi-régions avec **chaque appel inter-régions** (frontend EU + backend US)
2. **Backup inter-régions activé** alors que single-region suffit
3. **CDN mal configuré** (origin shield manquant — chaque cache miss frappe l'origine)
4. **SQL replication géo-redondante** mais utilisation locale uniquement
5. Inter-souscription via internet public (vs Private Link / Service Endpoint)

### Détection

```kql
// Coûts bandwidth via Log Analytics (nécessite export Cost Management vers LA)
AzureMetrics
| where ResourceProvider == "MICROSOFT.NETWORK"
| where MetricName == "BytesOut"
| summarize totalGB = sum(Total) / 1024 / 1024 / 1024 by Resource, bin(TimeGenerated, 1d)
| order by totalGB desc
```

Ou via Cost Management :
- Group by **Meter** → chercher `Bandwidth`
- Group by **Service** → `Bandwidth` family

### Solutions

| Action | Économie typique |
|---|---|
| **Co-localiser** services (App + DB + Storage même région) | -50 à -90 % egress |
| **Private Link** pour PaaS (SQL, Storage, etc.) | Pas d'egress public sur les appels internes |
| **CDN / Front Door** : caching réduit egress origine | -60 à -90 % egress |
| **Compression** : gzip côté app, parquet plutôt que CSV | -50 à -80 % volume |
| Désactiver replications cross-region inutiles | Variable |

### Pricing references

- [Bandwidth pricing](https://azure.microsoft.com/pricing/details/bandwidth/)
- [Private Link pricing](https://azure.microsoft.com/pricing/details/private-link/)
- [Front Door pricing](https://azure.microsoft.com/pricing/details/frontdoor/)

---

## Partie B — Log Analytics & Sentinel

> Le coût **Log Analytics peut dépasser le coût compute** sur certains tenants.

### Le coût

| Tier | Prix indicatif (France) |
|---|---|
| **Analytics** (par défaut) | ~2,80 €/Go ingéré |
| **Basic Logs** (depuis 2022) | ~0,50 €/Go (-80 %) |
| **Auxiliary** (depuis 2024) | ~0,15 €/Go (-95 %) |
| **Archive** (rétention longue) | ~0,02 €/Go/mois |
| **Sentinel** (addon) | ~2,30 €/Go en plus de Log Analytics |

### Stratégies d'optimisation

#### 1. Audit — identifier les top tables

```kql
// Top 5 tables par volume sur 30 jours
Usage
| where TimeGenerated > ago(30d)
| where IsBillable == true
| summarize TotalGB = sum(Quantity) / 1024 by DataType
| order by TotalGB desc
| take 5
```

```kql
// Coût mensuel estimé par table
Usage
| where TimeGenerated > ago(30d)
| where IsBillable == true
| summarize GB = sum(Quantity) / 1024 by DataType
| extend MonthlyCostEUR = GB * 2.80
| order by MonthlyCostEUR desc
| take 20
```

Voir [kql/cost-anomalies/log-analytics-top-tables.kql](../kql/cost-anomalies/log-analytics-top-tables.kql).

#### 2. Filtrer à la source — Diagnostic Settings

Ne pas envoyer les logs inutiles. Par exemple `AzureDiagnostics` peut être très verbose :

```bash
# Voir les Diagnostic Settings d'un Storage Account
az monitor diagnostic-settings list --resource <resource-id>
```

Action : reconfigurer les Diagnostic Settings pour n'envoyer **que les categories utiles**.

#### 3. Basic Logs — tier moins cher

Pour les tables où vous ne faites que des recherches ponctuelles (pas d'analytics complexes).

Disponible pour : tables custom, `ContainerLogV2`, `AppTraces`, et d'autres.

```bash
# Convertir une table en Basic Logs
az monitor log-analytics workspace table update \
  --resource-group rg-monitor \
  --workspace-name law-prod \
  --name ContainerLogV2 \
  --plan Basic
```

#### 4. Auxiliary tier (nouveau 2024)

Encore moins cher que Basic. Pour les logs purement d'audit, rarement requêtés.

#### 5. Commitment Tier

Engagement de **100 GB/jour, 200 GB/jour, etc.** → réduction 15-30 %.

```bash
# Configurer un Commitment Tier
az monitor log-analytics workspace update \
  --resource-group rg-monitor \
  --workspace-name law-prod \
  --sku CapacityReservation --capacity-reservation-level 100
```

#### 6. Rétention

| Pratique | Économie |
|---|---|
| Rétention 30j par défaut au lieu de 365j | -90 % stockage long terme |
| Archive Tier (rétention > rétention interactive) | -90 % vs hot |
| Export vers Storage Cold/Archive pour compliance | -95 % vs Log Analytics |

```bash
# Réduire la rétention par défaut à 30 jours
az monitor log-analytics workspace update \
  --resource-group rg-monitor \
  --workspace-name law-prod \
  --retention-time 30
```

```bash
# Définir une rétention spécifique par table
az monitor log-analytics workspace table update \
  --resource-group rg-monitor \
  --workspace-name law-prod \
  --name AzureActivity \
  --retention-time 30 \
  --total-retention-time 365   # archive jusqu'à 365j (moins cher)
```

#### 7. Sentinel — collection rules ciblées

Pour Microsoft Sentinel : **règles de collection basées sur l'utilité SecOps**. Les logs réseau verbose qui ne servent à **aucune detection rule** = à filtrer.

```kql
// Lister les tables Sentinel non utilisées par les detection rules
// (à croiser manuellement avec les analytics rules actives)
SecurityIncident
| where TimeGenerated > ago(90d)
| summarize incidents = count() by AlertName
| join kind=fullouter (
    Heartbeat | summarize tablesUsed = count() by Computer
) on $left.AlertName == $right.Computer
| order by incidents desc
```

---

## Économies typiques

| Action | Économie |
|---|---|
| Désactiver `AzureDiagnostics` verbose sur 100 ressources | 30-50 % volume Log Analytics |
| Basic Logs sur 3 tables verbeuses | -80 % sur ces tables |
| Auxiliary tier sur logs d'audit | -95 % sur ces tables |
| Commitment Tier 100 GB/jour | -15 à -30 % |
| Archive vers Storage pour compliance | -90 % vs hot retention |
| Compression + co-localisation egress | -50 à -90 % bandwidth |

Sur un tenant moyen, **30 à 50 % d'économies** sur la facture Monitor/Sentinel après audit.

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Filter à la source sans coordination SecOps | Perte de logs nécessaires aux investigations |
| Basic Logs sur des tables fréquemment analysées | Coûts d'**accès** > économies d'**ingestion** |
| Réduire la rétention sans vérifier compliance (RGPD, SOX) | Non-conformité légale |
| Désactiver réplication géo sans valider DR | Pas de RTO/RPO |
| Front Door sans WAF puis bypass | Failles de sécurité |

---

## Liens utiles

- [Bandwidth pricing](https://azure.microsoft.com/pricing/details/bandwidth/)
- [Log Analytics — Cost optimization](https://learn.microsoft.com/azure/azure-monitor/logs/cost-logs)
- [Basic & Auxiliary log tiers](https://learn.microsoft.com/azure/azure-monitor/logs/basic-logs-configure)
- [Commitment Tiers](https://learn.microsoft.com/azure/azure-monitor/logs/cost-logs#commitment-tiers)
- [Sentinel cost optimization](https://learn.microsoft.com/azure/sentinel/billing)
- [Private Link — Overview](https://learn.microsoft.com/azure/private-link/private-link-overview)
- [Front Door — Caching](https://learn.microsoft.com/azure/frontdoor/front-door-caching)

---

## Artefacts du repo

- [kql/cost-anomalies/log-analytics-top-tables.kql](../kql/cost-anomalies/log-analytics-top-tables.kql)
- [kql/cost-anomalies/egress-by-resource.kql](../kql/cost-anomalies/egress-by-resource.kql)
- [scripts/az-cli/configure-basic-logs.sh](../scripts/az-cli/configure-basic-logs.sh)
- [scripts/powershell/Audit-DiagnosticSettings.ps1](../scripts/powershell/Audit-DiagnosticSettings.ps1)

---

**Précédent** : [10 — SQL Serverless + App Service](10-sql-serverless-app-service.md) · **Suivant** : [99 — Plan d'action 7 jours](99-action-plan-7-days.md)
