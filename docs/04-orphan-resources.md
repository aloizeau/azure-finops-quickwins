# Quick Win #4 — La chasse aux ressources orphelines

> **Économies typiques** : 5-15 % du compute, parfois bien plus sur des tenants legacy
> **Effort** : Faible
> **Risque** : Faible si snapshot avant suppression

## Concept

Quand vous supprimez une VM, **Azure NE supprime PAS** automatiquement le disque managé associé. C'est un comportement *secure by default* — on évite la perte de données accidentelle — mais ça crée des ressources fantômes qui continuent à facturer.

Le pattern se répète sur **toutes** les ressources liées : IPs publiques, NICs, snapshots, App Service Plans vides...

---

## Ce qu'il faut traquer

| Ressource | Coût indicatif | Détection |
|---|---|---|
| **Capacity Reservation Groups inutilisés** | Coût d'une VM allumée 24/7 (le plus cher !) | Voir section dédiée ci-dessous |
| Disques managés non rattachés | ~10 à 50 €/disque/mois | KQL `managedBy == ''` |
| Public IPs réservées non utilisées | ~3 €/IP/mois | KQL `ipConfiguration == ''` |
| NICs orphelines | Gratuit mais polluent | KQL `virtualMachine == ''` |
| Snapshots oubliés | Coût équivalent au disque | KQL `disks/snapshots` |
| App Service Plans vides | ~13 à 200 €/plan/mois | KQL `numberOfSites == 0` |
| Load Balancers sans backend | ~18 €/LB/mois (Standard) | KQL `backendAddressPools` vide |
| Application Gateways sans listeners actifs | ~250 €/mois | Manuel |
| Comptes de stockage vides | Variable | Métriques |
| Route Tables non attachées | Gratuit mais polluent | KQL `subnets == ''` |
| NSGs non attachés | Gratuit mais polluent | KQL `subnets/networkInterfaces == ''` |
| Disk Encryption Sets non utilisés | Variable | KQL |
| Front Door endpoints orphelins | Variable | KQL |
| Private Endpoints orphelins | ~7,30 €/mois + data | KQL |

---

## Le piège le plus coûteux : les Capacity Reservation Groups

> ⚠️ **Source d'erreur la plus fréquente et la plus chère que je rencontre en mission.**

### Principe

Un **Capacity Reservation Group (CRG)** garantit qu'Azure réserve **physiquement** de la capacité compute pour vos VMs futures, typiquement pour les scénarios de Disaster Recovery ou les déploiements à grande échelle.

### La règle de facturation qui surprend tout le monde

> "Capacity reservations are priced at the same rate as the underlying VM size. For example, if you create a reservation for 10 D2s_v3 VMs, you start getting billed for 10 D2s_v3 VMs, **even if the reservation isn't being used**."
>
> — [Microsoft Learn — Capacity reservation pricing](https://learn.microsoft.com/azure/virtual-machines/capacity-reservation-overview)

**Traduction** : un CRG facture exactement comme si les VMs tournaient déjà, **même si aucune VM n'est déployée dessus**.

### Pourquoi c'est un piège invisible

1. Les CRGs ne sortent pas dans les requêtes classiques `managedBy == ''` car ce sont des objets actifs
2. Ils apparaissent dans Cost Management comme une ligne **"VM compute" normale**, indistinguable des vraies VMs
3. Les équipes les créent pour la DR puis oublient de les supprimer
4. Le coût peut atteindre **plusieurs milliers d'euros par mois** si CRG sur des SKUs costauds (E32, M-series)

### Cas réel

Un client avec **47 CRGs** créés en 2023 pour une bascule DR jamais opérationnalisée.
- Coût mensuel : **8 400 €**
- Coût annuel : **100 000 €**
- VMs déployées dessus : **0**

### Requête KQL pour les détecter

```kql
Resources
| where type =~ 'microsoft.compute/capacityreservationgroups'
| extend reservedVMs = array_length(properties.capacityReservations)
| extend associatedVMs = array_length(properties.virtualMachinesAssociated)
| extend ratio = todouble(associatedVMs) / iff(reservedVMs == 0, 1.0, todouble(reservedVMs))
| where ratio < 0.5  // CRG sous-utilisés ou vides
| project name, resourceGroup, location, reservedVMs, associatedVMs, ratio_pct = ratio * 100
| order by ratio asc
```

Voir [kql/orphan-resources/unused-capacity-reservation-groups.kql](../kql/orphan-resources/unused-capacity-reservation-groups.kql).

### Process d'audit recommandé

1. Lister tous les CRGs du tenant
2. Pour chacun, vérifier le ratio "VMs associées / capacité réservée"
3. Si ratio < 50 % pendant 30 jours : remettre en question le besoin
4. Si CRG créé pour DR non opérationnalisée : **supprimer** (et documenter la décision)
5. Si DR réelle : valider que le coût est budgété et accepté par le métier

---

## Les requêtes KQL essentielles

### Disques non attachés

```kql
Resources
| where type =~ 'microsoft.compute/disks'
| where managedBy == ''
| project name, resourceGroup, location, sizeGB = properties.diskSizeGB,
          sku = sku.name, subscriptionId, timeCreated = properties.timeCreated
| order by sizeGB desc
```

### Public IPs non utilisées

```kql
Resources
| where type =~ 'microsoft.network/publicipaddresses'
| where properties.ipConfiguration == '' and properties.natGateway == ''
| project name, resourceGroup, location, sku = sku.name, allocationMethod = properties.publicIPAllocationMethod
| order by resourceGroup
```

### NICs orphelines

```kql
Resources
| where type =~ 'microsoft.network/networkinterfaces'
| where isnull(properties.virtualMachine.id)
| project name, resourceGroup, location, privateIp = properties.ipConfigurations[0].properties.privateIPAddress
```

### Snapshots oubliés (> 90 jours)

```kql
Resources
| where type =~ 'microsoft.compute/snapshots'
| extend createdTime = todatetime(properties.timeCreated)
| where createdTime < ago(90d)
| project name, resourceGroup, location, sizeGB = properties.diskSizeGB,
          createdTime, ageDays = datetime_diff('day', now(), createdTime)
| order by ageDays desc
```

### App Service Plans vides

```kql
Resources
| where type =~ 'microsoft.web/serverfarms'
| extend numberOfSites = toint(properties.numberOfSites)
| where numberOfSites == 0
| project name, resourceGroup, location, sku = sku.name, tier = sku.tier
| order by tier
```

### Load Balancers sans backend

```kql
Resources
| where type =~ 'microsoft.network/loadbalancers'
| extend backendPoolCount = array_length(properties.backendAddressPools)
| extend hasBackends = iff(backendPoolCount == 0, false,
    array_length(properties.backendAddressPools[0].properties.backendIPConfigurations) > 0 or
    array_length(properties.backendAddressPools[0].properties.loadBalancerBackendAddresses) > 0)
| where hasBackends == false and sku.name =~ 'Standard'
| project name, resourceGroup, location, sku = sku.name
```

➡ Toutes les requêtes : [kql/orphan-resources/](../kql/orphan-resources/).

---

## Process d'audit recommandé

```mermaid
graph LR
  A[Run KQL queries] --> B[Tag review-required:YYYY-MM-DD]
  B --> C[Notify owner via tag]
  C --> D[Wait 30 days]
  D --> E{Owner replied?}
  E -->|Yes - keep| F[Remove review tag]
  E -->|No / approve| G[Snapshot if disk]
  G --> H[Delete resource]
```

### Étape 1 — Détection

Exécuter les KQL ci-dessus dans **Resource Graph Explorer**, exporter en CSV.

### Étape 2 — Tagging

Tagger les ressources candidates :
- `review-required` = `2026-06-15` (date butoir)
- `review-by` = `finops-team@company.com`

### Étape 3 — Notification

Récupérer le tag `Owner` (si présent) et notifier par mail. Voir [scripts/powershell/Get-OrphanResources.ps1](../scripts/powershell/Get-OrphanResources.ps1).

### Étape 4 — Suppression sécurisée

Pour les **disques** : **snapshot avant suppression** (très bon marché vs disque actif).

```bash
# Snapshot d'un disque orphelin avant suppression
DISK_ID="/subscriptions/xxx/resourceGroups/rg-legacy/providers/Microsoft.Compute/disks/disk-orphan-01"
SNAPSHOT_NAME="snap-pre-delete-$(date +%Y%m%d)"

az snapshot create -g rg-snapshots-archive \
  --source "$DISK_ID" \
  --name "$SNAPSHOT_NAME" \
  --sku Standard_LRS

az disk delete --ids "$DISK_ID" --yes
```

Voir [scripts/az-cli/delete-unattached-disks.sh](../scripts/az-cli/delete-unattached-disks.sh).

---

## Outils de référence

### dolevshor/azure-orphan-resources

**[github.com/dolevshor/azure-orphan-resources](https://github.com/dolevshor/azure-orphan-resources)**

Repository communautaire de référence. Couvre 20+ types de ressources :
- Disques, NICs, IPs, NSGs, App Service Plans vides
- Front Door endpoints, Route Tables non attachées
- App Gateways inutilisées, Private Endpoints orphelins
- Et plus...

Maintenu activement. Vous pouvez le forker et l'adapter à votre contexte.

### Microsoft FastTrack — Workbook officiel

**[Article FastTrack — Azure Orphan Resources](https://techcommunity.microsoft.com/blog/fasttrackforazureblog/azure-orphan-resources/3492198)**

Méthodologie **officielle** Microsoft. L'article fournit un **Workbook Azure Monitor** prêt à déployer dans votre tenant qui agrège les requêtes du repo Dolev Shor dans une vue graphique.

Pour les organisations qui veulent **industrialiser** plutôt que faire du one-shot manuel.

### Mon guide pratique

📝 [blog.smartcloudarchitect.fr — Identifier vos ressources Azure orphelines](https://blog.smartcloudarchitect.fr/azure-orphan-resources) — méthodologie, scripts, ROI typique.

---

## Économies typiques

| Ressource | Sur tenant moyen (50 RGs) |
|---|---|
| Disques orphelins (20-50) | 600-1500 €/mois |
| Public IPs (20-100) | 60-300 €/mois |
| Snapshots > 90j (50-200) | 200-1000 €/mois |
| App Service Plans vides | 100-1000 €/mois |
| **Capacity Reservation Groups inutilisés** | **1000-10000+ €/mois** |

Total typique : **5-15 % du compute**. Sur un tenant legacy avec turn-over de VMs : parfois bien plus.

---

## Liens utiles

- [Azure Resource Graph — Documentation](https://learn.microsoft.com/azure/governance/resource-graph/)
- [Azure Resource Graph — Samples](https://learn.microsoft.com/azure/governance/resource-graph/samples/)
- [Capacity Reservations — Overview](https://learn.microsoft.com/azure/virtual-machines/capacity-reservation-overview)
- [Article FastTrack — Orphan Resources](https://techcommunity.microsoft.com/blog/fasttrackforazureblog/azure-orphan-resources/3492198)
- [github.com/dolevshor/azure-orphan-resources](https://github.com/dolevshor/azure-orphan-resources)

---

## Artefacts du repo

- [kql/orphan-resources/](../kql/orphan-resources/) — 12 requêtes prêtes à l'emploi
- [scripts/powershell/Get-OrphanResources.ps1](../scripts/powershell/Get-OrphanResources.ps1)
- [scripts/az-cli/delete-unattached-disks.sh](../scripts/az-cli/delete-unattached-disks.sh)

---

**Précédent** : [03 — Spot VMs](03-spot-vms.md) · **Suivant** : [05 — Storage tiering](05-storage-tiering.md)
