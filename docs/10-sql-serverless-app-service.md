# Quick Win #10 — SQL Database Serverless + App Service Plans partagés

> **Économies typiques** : 60-80 % sur SQL DEV/TEST, 30-50 % sur App Service via mutualisation
> **Effort** : Faible
> **Risque** : Faible

Deux quick wins pour le prix d'un — même logique : **ne payez pas du compute immobilisé**.

---

## Partie A — SQL Database Serverless

Tier de **vCore-based** des Azure SQL Database. Auto-pause après une période d'inactivité paramétrable.

### Le principe

- Auto-pause après inactivité (1h par défaut, jusqu'à 7j)
- Quand en pause → vous **payez uniquement le storage** (pas le compute)
- Première requête après pause : warm-up de quelques secondes
- Facturation au **vCore-seconde**

### Cas d'usage

| Profil DB | Adapté ? |
|---|:---:|
| Bases DEV / TEST | Oui — gros gain |
| Bases reporting batch (utilisé 1h/jour) | Oui |
| Bases internes peu utilisées (RH, intranet, outils internes) | Oui |
| Bases avec usage sporadique (POCs, sandbox équipes) | Oui |
| **Bases PROD critiques avec trafic continu** | **Non** — rester en Provisioned |
| Bases nécessitant un SLA latence < 1 s | Non (warm-up) |

### Calcul

Une DB `GP_S_Gen5_2 vCore` :

| Configuration | Coût mensuel | vs Provisioned |
|---|---|---|
| Provisioned 24/7 (`GP_Gen5_2`) | ~360 €/mois | — |
| Serverless utilisée 4 h/jour | ~80 €/mois | **-78 %** |
| Serverless utilisée 1 h/jour | ~25 €/mois | **-93 %** |

### Création / migration vers Serverless

```bash
# Créer une nouvelle DB en Serverless
az sql db create -g rg-sql -s sqlsrv-dev -n mydb \
  --edition GeneralPurpose \
  --family Gen5 \
  --min-capacity 0.5 \
  --capacity 2 \
  --compute-model Serverless \
  --auto-pause-delay 60   # minutes avant pause

# Migrer une DB existante de Provisioned vers Serverless
az sql db update -g rg-sql -s sqlsrv-dev -n mydb \
  --edition GeneralPurpose \
  --family Gen5 \
  --compute-model Serverless \
  --min-capacity 0.5 \
  --capacity 2 \
  --auto-pause-delay 60
```

### Paramètres clés

| Paramètre | Recommandé |
|---|---|
| `min-capacity` | 0.5 vCore (minimum facturé quand active) |
| `capacity` | 2 ou 4 vCores (plafond) |
| `auto-pause-delay` | 60 min DEV, 360 min reporting, -1 (no auto-pause) si prod |

### Liens

- [SQL Database Serverless — Overview](https://learn.microsoft.com/azure/azure-sql/database/serverless-tier-overview)
- [Auto-pause / auto-resume](https://learn.microsoft.com/azure/azure-sql/database/serverless-tier-overview#auto-pausing)

---

## Partie B — App Service Plans partagés

### Erreur classique

> Créer **1 App Service Plan par Web App.**

Un plan **B1** (~13 €/mois) peut héberger jusqu'à 10 Web Apps. Un plan **P1v3** peut en héberger 30+.

### Stratégie

1. **Auditer** les App Service Plans existants. Combien d'apps par plan ? Quelle utilisation CPU/RAM ?
2. **Mutualiser** :
   - Un seul plan pour tout l'environnement DEV (Free ou Shared tier)
   - Pour PROD : 1 plan par **domaine fonctionnel** (front, API, batch...)

### Audit en KQL

```kql
// App Service Plans et nombre d'apps par plan
Resources
| where type =~ 'microsoft.web/serverfarms'
| extend numberOfSites = toint(properties.numberOfSites)
| extend sku = tostring(sku.name), tier = tostring(sku.tier)
| project name, resourceGroup, location, sku, tier, numberOfSites,
          cpuFamily = tostring(properties.kind)
| order by numberOfSites asc, tier desc
```

➡ Cible : **0 plan avec 1 seule app**, sauf si tier Free/Shared.

### ATTENTION pour les plans partagés

- Le SKU s'applique à **toutes les apps** du plan
- Si une app a besoin de Premium (slots de déploiement, VNet integration), tout le plan est en Premium
- **Donc grouper par exigences techniques similaires**

### Migration vers Premium V3

Si vous êtes encore sur **S1/S2/S3 (V2)** → passer en **P0v3/P1v3 (V3)** est souvent **moins cher avec plus de perf**.

| SKU | Cœurs | RAM | Prix mensuel indicatif |
|---|---|---|---|
| S1 (V2) | 1 | 1.75 GB | ~70 € |
| **P0v3** | 1 | 4 GB | ~60 € |
| S2 (V2) | 2 | 3.5 GB | ~140 € |
| **P1v3** | 2 | 8 GB | ~125 € |

➡ Disponible depuis 2022, **peu connu**. Migration : **arrêt + démarrage** du plan.

```bash
# Migrer un App Service Plan vers Premium V3
az appservice plan update -g rg-prod -n plan-web-prod-01 --sku P1v3
```

### Liens

- [App Service plans overview](https://learn.microsoft.com/azure/app-service/overview-hosting-plans)
- [App Service pricing](https://azure.microsoft.com/pricing/details/app-service/linux/)
- [Premium V3 announcement](https://learn.microsoft.com/azure/app-service/app-service-configure-premium-tier)

---

## Économies typiques combinées

| Action | Économie |
|---|---|
| 10 SQL DEV/TEST → Serverless | ~2 500 €/mois sur un parc de 10 DBs |
| Mutualisation 20 App Service Plans → 5 | ~600 €/mois |
| Migration S1 → P0v3 sur 30 plans PROD | ~300 €/mois (+ meilleures perfs) |

Sur un parc moyen (50 DBs + 100 Web Apps) : **3-7 k€/mois d'économies**.

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Serverless sur DB PROD avec trafic continu | Pas d'auto-pause → pas d'économie + risque warm-up |
| Mutualisation forçant le tier Premium pour tout | Coût plus élevé que des plans séparés |
| Migration P0v3 d'un plan avec Function App | Vérifier la compatibilité |
| Auto-pause delay trop court (5 min) sur reporting | Warm-up à chaque requête utilisateur |

---

## Artefacts du repo

- [scripts/az-cli/migrate-sql-to-serverless.sh](../scripts/az-cli/migrate-sql-to-serverless.sh)
- [scripts/powershell/Find-AppServicePlansToMutualize.ps1](../scripts/powershell/Find-AppServicePlansToMutualize.ps1)
- [kql/inventory/app-service-plans-by-density.kql](../kql/inventory/app-service-plans-by-density.kql)
- [kql/inventory/sql-databases-by-tier.kql](../kql/inventory/sql-databases-by-tier.kql)

---

**Précédent** : [09 — Tags + Budgets](09-tags-budgets.md) · **Suivant** : [11 — Coûts cachés (egress + logs)](11-hidden-costs-egress-logs.md)
