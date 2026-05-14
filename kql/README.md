# KQL — Requêtes Azure Resource Graph & Log Analytics

Bibliothèque de requêtes KQL prêtes à l'emploi pour l'audit FinOps et la chasse aux gaspillages.

## Comment exécuter

### Azure Resource Graph (toutes les requêtes du dossier sauf `cost-anomalies/`)

#### Portail
1. Ouvrir [Resource Graph Explorer](https://portal.azure.com/#blade/HubsExtension/ArgQueryBlade)
2. Coller la requête
3. **Run query**
4. Exporter CSV / partager

#### Azure CLI
```bash
az graph query -q "$(cat kql/orphan-resources/unattached-disks.kql)" \
  --query "data" -o table
```

#### PowerShell
```powershell
Search-AzGraph -Query (Get-Content -Raw .\kql\orphan-resources\unattached-disks.kql)
```

### Log Analytics (requêtes du dossier `cost-anomalies/`)

#### Portail
1. Log Analytics Workspace → **Logs**
2. Coller la requête
3. Run

#### Azure CLI
```bash
az monitor log-analytics query \
  --workspace <workspace-id> \
  --analytics-query "$(cat kql/cost-anomalies/log-analytics-top-tables.kql)"
```

---

## Catégories

### `orphan-resources/` — Ressources orphelines

| Fichier | Détecte |
|---|---|
| [unattached-disks.kql](orphan-resources/unattached-disks.kql) | Disques managés non rattachés |
| [unused-public-ips.kql](orphan-resources/unused-public-ips.kql) | Public IPs réservées non utilisées |
| [orphan-nics.kql](orphan-resources/orphan-nics.kql) | NICs orphelines |
| [orphan-snapshots.kql](orphan-resources/orphan-snapshots.kql) | Snapshots oubliés (> 90j) |
| [empty-app-service-plans.kql](orphan-resources/empty-app-service-plans.kql) | App Service Plans vides |
| [unused-load-balancers.kql](orphan-resources/unused-load-balancers.kql) | Load Balancers sans backend |
| [unused-capacity-reservation-groups.kql](orphan-resources/unused-capacity-reservation-groups.kql) | **Capacity Reservation Groups inutilisés (le plus coûteux !)** |
| [unused-nsgs.kql](orphan-resources/unused-nsgs.kql) | NSGs non attachés |
| [unused-route-tables.kql](orphan-resources/unused-route-tables.kql) | Route Tables non attachées |
| [empty-storage-accounts.kql](orphan-resources/empty-storage-accounts.kql) | Comptes de stockage vides |
| [orphan-private-endpoints.kql](orphan-resources/orphan-private-endpoints.kql) | Private Endpoints orphelins |
| [unused-application-gateways.kql](orphan-resources/unused-application-gateways.kql) | Application Gateways sans listeners actifs |

### `inventory/` — Cartographie

| Fichier | Liste |
|---|---|
| [vms-by-sku.kql](inventory/vms-by-sku.kql) | VMs par taille |
| [vms-with-low-cpu.kql](inventory/vms-with-low-cpu.kql) | VMs avec CPU avg < 20 % (croiser avec Log Analytics) |
| [premium-disks.kql](inventory/premium-disks.kql) | Disques Premium déployés |
| [storage-accounts-hot-tier.kql](inventory/storage-accounts-hot-tier.kql) | Storage accounts en Hot uniquement |
| [app-service-plans-by-density.kql](inventory/app-service-plans-by-density.kql) | App Service Plans et nb d'apps |
| [sql-databases-by-tier.kql](inventory/sql-databases-by-tier.kql) | SQL DBs par tier |
| [eligible-for-reservations.kql](inventory/eligible-for-reservations.kql) | VMs candidates à Reservation |
| [spot-vms.kql](inventory/spot-vms.kql) | VMs déjà en mode Spot |

### `governance/` — Audits de conformité

| Fichier | Audit |
|---|---|
| [missing-tags.kql](governance/missing-tags.kql) | Ressources sans tags obligatoires |
| [tag-compliance-by-type.kql](governance/tag-compliance-by-type.kql) | % conformité tags par type |
| [windows-vms-without-ahb.kql](governance/windows-vms-without-ahb.kql) | VMs Windows sans Hybrid Benefit |
| [vms-without-autoshutdown.kql](governance/vms-without-autoshutdown.kql) | VMs DEV/TEST sans auto-shutdown |
| [public-ip-exposure.kql](governance/public-ip-exposure.kql) | Ressources exposées publiquement |
| [unencrypted-storage.kql](governance/unencrypted-storage.kql) | Storage Accounts sans chiffrement |

### `cost-anomalies/` — Détection d'anomalies (Log Analytics)

| Fichier | Détecte |
|---|---|
| [log-analytics-top-tables.kql](cost-anomalies/log-analytics-top-tables.kql) | Top tables par volume + coût estimé |
| [egress-by-resource.kql](cost-anomalies/egress-by-resource.kql) | Top ressources par bande passante sortante |
| [cost-spike-detection.kql](cost-anomalies/cost-spike-detection.kql) | Pics de coût > 50 % vs moyenne 30j |

---

## Conventions

- Toutes les requêtes utilisent `=~` (case-insensitive) pour les comparaisons de types.
- Les champs projetés sont nommés explicitement.
- Quand un coût est estimable, une colonne `costEstimateMonthly` (en EUR) est calculée.
- Les requêtes Resource Graph sont **multi-souscriptions par défaut** (toute la portée accessible).

---

## Crédits & inspirations

Beaucoup de ces requêtes s'inspirent de :
- [**dolevshor/azure-orphan-resources**](https://github.com/dolevshor/azure-orphan-resources) — repository communautaire de référence
- [**Azure Resource Graph samples**](https://learn.microsoft.com/azure/governance/resource-graph/samples/) — bibliothèque officielle
- [**FastTrack for Azure — Orphan Resources article**](https://techcommunity.microsoft.com/blog/fasttrackforazureblog/azure-orphan-resources/3492198)
