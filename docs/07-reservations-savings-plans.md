# Quick Win #7 — Réservations & Savings Plans for Compute

> **Économies typiques** : 15-72 %
> **Effort** : Réflexion (engagement 1-3 ans)
> **Risque** : Modéré (engagement financier ferme, mais échangeable)

C'est **LE quick win le plus impactant en valeur absolue**. Mais aussi celui qui demande le plus de réflexion.

## Le principe

Vous payez à l'avance (upfront ou mensuel) pour un engagement de **1 ou 3 ans**. Microsoft vous donne en échange une **réduction massive** sur le tarif horaire.

Deux modèles complémentaires : **Reserved Instances (RI)** et **Savings Plans for Compute**.

---

## Reserved Instances (RI)

| Aspect | Valeur |
|---|---|
| **Économies** | Jusqu'à **-72 %** (3 ans, upfront) |
| **Engagement** | 1 ou 3 ans, sur un **SKU précis** + région |
| **Idéal pour** | VMs PROD stables, AKS, SQL DB, Redis, App Service, Cosmos DB |
| **Flexibilité** | Échange / annulation possibles (frais 12 % max sur la valeur résiduelle) |

### Comment ça marche

- Vous engagez sur un SKU précis (ex: `Standard_D8s_v3`) dans une région précise
- **L'engagement est sur la capacité réservée, pas sur la VM** : si vous shutdown la VM, vous payez quand même la réservation
- Si vous changez de SKU, il faut faire un **échange** (gratuit dans la limite des règles d'échange)

### Avantages / Inconvénients

| | |
|---|---|
| Prix garanti | Inflexible si changement d'archi |
| Économies maximales si workload stable | Échange requis pour changement SKU |
| Applicable sur de nombreux services (VMs, SQL, AKS, Cosmos, Redis...) | Engagement par région |

### Services couverts par les Reserved Instances

- VMs Linux/Windows
- Azure SQL Database (Single + Elastic Pool, Managed Instance, Hyperscale)
- Azure Cosmos DB
- Azure Cache for Redis
- Storage (Block Blob, File, Disk)
- App Service Plans (Premium V3, Premium V4)
- Synapse Analytics
- Databricks DBUs

---

## Savings Plans for Compute (depuis fin 2022)

| Aspect | Valeur |
|---|---|
| **Économies** | Jusqu'à **-65 %** (3 ans) |
| **Engagement** | $/heure pendant 1 ou 3 ans (toutes régions, tout SKU compute) |
| **Idéal pour** | Workloads compute **hétérogènes ou en évolution** (multi-régions, multi-SKUs) |
| **Flexibilité** | **Très flexible** (s'applique automatiquement) |

### Comment ça marche

- Vous engagez sur un **montant horaire** ($/h) à dépenser en compute
- S'applique **automatiquement** sur tout le compute :
  - VMs (toutes familles)
  - Azure Kubernetes Service (AKS)
  - App Service
  - Container Instances
  - Azure Functions Premium
  - **Toutes régions** confondues

### Avantages / Inconvénients

| | |
|---|---|
| Flexibilité maximale (idéal en modernisation) | Économies un peu moins fortes que RI |
| Applicable cross-régions, cross-SKUs | Couvre uniquement le **compute** (pas SQL, pas Cosmos) |
| Évolutions architecturales sans pénalité | |

---

## Comment choisir : RI vs Savings Plans

| Profil de workload | Recommandation |
|---|---|
| Workload mature et stable, peu d'évolution | **RI 3 ans** sur le core |
| Workload en migration / modernisation / multi-régions | **Savings Plans 1 an** |
| Mix prod stable + dev en évolution | **Mix : RI sur core stable + Savings Plans sur reste** |
| SQL Database / Cosmos | **RI uniquement** (Savings Plans ne couvre pas) |

### En pratique : un mix des deux

| Workload | Type | Durée |
|---|---|---|
| Core AD, SQL prod, services AD | RI | 3 ans |
| App Service production | RI ou Savings Plans | 1 ou 3 ans |
| AKS nodes baseline | Savings Plans | 1 an |
| Compute hétérogène applicatif | Savings Plans | 1 an |
| Dev en évolution | Pay-as-you-go (avec auto-shutdown) | — |

---

## Méthode pour démarrer

### Étape 1 — Analyser les recommandations

Azure analyse votre historique de consommation et propose des recommandations chiffrées :

```bash
# Reservations recommendations
az consumption reservation recommendation list --query "[?term=='P1Y'].{Sku:skuName,Quantity:quantity,YearlySavings:netSavings}" -o table

# Savings Plans recommendations (via API)
az rest --method POST \
  --url "https://management.azure.com/providers/Microsoft.BillingBenefits/savingsPlanOrderAliases?api-version=2022-11-01" \
  --headers Content-Type=application/json
```

Ou via le portail : **Cost Management → Reservations → Recommendations** et **Savings Plans → Recommendations**.

### Étape 2 — Démarrer prudent

| Recommandation | Pourquoi |
|---|---|
| Commencer en **1 an** | Moins risqué, courbe d'apprentissage |
| **Paiement mensuel** plutôt qu'upfront | Préserve le cash |
| Réserver **70 % de la baseline**, pas 100 % | Garde une marge pour absorber les variations |
| Réviser tous les trimestres | Le cloud bouge |

### Étape 3 — Activer et monitorer

- Achat depuis Cost Management → Reservations / Savings Plans
- **Suivre l'utilisation** : Reservations → "Utilization (%)"
- Si utilisation < 95 % sur 30j → considérer un **échange** vers un SKU plus utilisé

---

## Erreur classique

> "On préfère attendre d'être stables avant d'engager."

**Vous payez 30 % de trop pendant ce temps.** Mieux vaut réserver **70 % de votre baseline** et garder 30 % en pay-as-you-go pour absorber les variations.

---

## Audit — utilisation des réservations existantes

```bash
# Voir l'utilisation des réservations sur les 30 derniers jours
az consumption reservation summary list \
  --reservation-order-id <order-id> \
  --grain monthly \
  --start-date 2026-04-01 \
  --end-date 2026-04-30
```

Voir [scripts/powershell/Get-ReservationRecommendations.ps1](../scripts/powershell/Get-ReservationRecommendations.ps1).

---

## Échanges et annulations

| Opération | Frais | Limite |
|---|---|---|
| **Échange** vers un autre SKU/région | Gratuit (avec conditions) | $50 000 / an d'échanges depuis 2024 |
| **Annulation anticipée** | 12 % de la valeur résiduelle | Max $50 000 / an d'annulations |

➡ Plus de souplesse que ce qu'imaginent la plupart des DAF. À mentionner pour lever les objections.

---

## Économies typiques

| Scénario | Économie |
|---|---|
| RI 3 ans sur 100 VMs D8s_v3 stables | -55 à -72 % vs PAYG |
| RI 1 an sur AKS nodes baseline | -25 à -40 % |
| Savings Plans 3 ans, compute hétérogène multi-régions | -40 à -65 % |
| RI 3 ans sur SQL Database GP_Gen5_8 | -45 à -55 % |
| Cumul **RI + Hybrid Benefit** sur Windows | jusqu'à **-80 %** |

Sur un parc compute de 100 k€/mois, le cumul **RI 3 ans + Savings Plans 1 an + Hybrid Benefit** permet typiquement **40-55 % d'économies durables**.

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| RI sur une région non utilisée | Économies nulles, paiement à vide |
| RI sur un SKU en cours de dépréciation | Échange forcé, friction |
| Engager 100 % de la consommation actuelle | Sur-réservation si baseline baisse |
| Ne pas suivre l'utilisation mensuelle | Réservations gaspillées (échange tardif) |
| Confondre **Capacity Reservation** et **Reserved Instance** | Voir [Quick Win #4](04-orphan-resources.md) — le CRG facture sans réduction |

---

## Liens utiles

- [Azure Reservations — Overview](https://learn.microsoft.com/azure/cost-management-billing/reservations/save-compute-costs-reservations)
- [Savings Plans for Compute — Overview](https://learn.microsoft.com/azure/cost-management-billing/savings-plan/savings-plan-compute-overview)
- [Reservations vs Savings Plans](https://learn.microsoft.com/azure/cost-management-billing/savings-plan/decide-between-savings-plan-reservation)
- [Reservation exchanges and refunds](https://learn.microsoft.com/azure/cost-management-billing/reservations/exchange-and-refund-azure-reservations)
- [Reservation recommendations API](https://learn.microsoft.com/rest/api/consumption/reservationrecommendations)

---

## Artefacts du repo

- [scripts/powershell/Get-ReservationRecommendations.ps1](../scripts/powershell/Get-ReservationRecommendations.ps1)
- [kql/inventory/eligible-for-reservations.kql](../kql/inventory/eligible-for-reservations.kql)

---

**Précédent** : [06 — Disques managés](06-managed-disks.md) · **Suivant** : [08 — Azure Hybrid Benefit](08-azure-hybrid-benefit.md)
