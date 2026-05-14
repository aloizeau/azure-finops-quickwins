# Quick Win #5 — Tiering du stockage Blob

> **Économies typiques** : 30-50 % sur les comptes de stockage avec gros volumes
> **Effort** : Faible (Lifecycle Management = 1 règle JSON)
> **Risque** : Faible si respect des minimum retention

Le stockage Blob Azure a **4 tiers** (Hot / Cool / Cold / Archive). Par défaut, **tout est créé en Hot**. C'est le plus cher.

## Le tableau de décision

| Tier | Coût stockage | Coût accès | Cas d'usage | Min. retention |
|---|---|---|---|---|
| **Hot** | €€€€ | € | Données très accédées | — |
| **Cool** | €€ | €€ | Backups < 30 jours, archives récentes | 30 j |
| **Cold** | € | €€€ | Logs, données rarement consultées | 90 j |
| **Archive** | ≪ € | €€€€ | Compliance, données froides | 180 j |

### Différentiel de coût (France Central, indicatif)

| Tier | €/Go/mois | vs Hot |
|---|---|---|
| Hot | ~0,019 € | — |
| Cool | ~0,010 € | **-47 %** |
| Cold | ~0,0036 € | **-81 %** |
| Archive | ~0,00099 € | **-95 %** |

⚠ **Attention** : la mécanique s'inverse pour les **coûts d'accès** — plus vous descendez, plus accéder aux données coûte cher.

---

## Règles de décision

| Tier | Quand l'utiliser |
|---|---|
| **Hot** | Données chaudes, accès quotidien (logs J-7, fichiers utilisateurs, médias actifs) |
| **Cool** | Backups récents, données mensuelles |
| **Cold** | Logs trimestriels, archives techniques |
| **Archive** | Compliance (RGPD 7 ans, SOX, archives légales) |

### Piège — réhydratation Archive

Archive a un **délai de réhydratation de plusieurs heures** (jusqu'à 15h en standard, 1h en High priority). **Pas pour des données qu'on peut redemander en urgence.**

---

## Méthode 1 — Lifecycle Management (le classique)

Règles JSON gérées par Azure, **gratuites**, idéales si vos modèles d'accès sont prévisibles.

### Exemple de policy

```json
{
  "rules": [
    {
      "enabled": true,
      "name": "MoveToCoolThenColdThenArchive",
      "type": "Lifecycle",
      "definition": {
        "filters": {
          "blobTypes": ["blockBlob"],
          "prefixMatch": ["logs/"]
        },
        "actions": {
          "baseBlob": {
            "tierToCool":   { "daysAfterModificationGreaterThan": 30 },
            "tierToCold":   { "daysAfterModificationGreaterThan": 90 },
            "tierToArchive":{ "daysAfterModificationGreaterThan": 365 },
            "delete":       { "daysAfterModificationGreaterThan": 2555 }
          },
          "snapshot": {
            "delete": { "daysAfterCreationGreaterThan": 30 }
          }
        }
      }
    }
  ]
}
```

### Appliquer la policy

```bash
az storage account management-policy create \
  --account-name myStorageAccount \
  --resource-group myRG \
  --policy @lifecycle-policy.json
```

Voir [scripts/az-cli/apply-lifecycle-policy.sh](../scripts/az-cli/apply-lifecycle-policy.sh).

### Filtre intelligent — basé sur l'accès réel

Plutôt que `daysAfterModificationGreaterThan`, vous pouvez utiliser `daysAfterLastAccessTimeGreaterThan` (nécessite **Last Access Tracking** activé, ~0,12 €/10 000 obj/mois).

```bash
az storage account blob-service-properties update \
  --account-name myStorageAccount \
  --resource-group myRG \
  --enable-last-access-tracking true
```

---

## Méthode 2 — Smart Tier (nouveauté 2026)

FinOps en pilote automatique : **Hot → Cool (30j) → Cold (90j)**. Zéro config, idéal pour modèles d'accès erratiques.

### Principe

- Toutes les nouvelles données arrivent en Hot par défaut
- Si **pas d'accès pendant 30 jours** → glissement automatique vers Cool
- Si **pas d'accès pendant 90 jours** → glissement automatique vers Cold
- **Tout accès (Get Blob) ramène immédiatement le fichier en Hot**, sans pénalité
- Les fichiers < 128 KiB restent perpétuellement en Hot (économie marginale non rentable sinon)

### Pour vs Contre

| Pour | Contre |
|---|---|
| Zéro configuration | Prérequis stricts : Standard GPv2 + ZRS/GZRS |
| Aucune pénalité sur transitions ou suppressions anticipées | Frais de monitoring mensuel par tranche de 10 000 objets > 128 KiB |
| Petits fichiers (< 128 KiB) non facturés en monitoring | Coût d'accès toujours facturé au tarif Hot |
| Performances et SLA identiques | **Ne descend PAS jusqu'au tier Archive** |

### Quand basculer en Smart Tier vs rester en Lifecycle Management

| Smart Tier si... | Lifecycle Management si... |
|---|---|
| Modèles d'accès erratiques (médias, documents collaboratifs) | Cycle de vie parfaitement prédictible |
| Équipe IT manque de bande passante pour auditer | Compliance réglementaire nécessitant Archive |
| Architecture Block Blobs + ZRS/GZRS | Données en pure lecture chaude (assets web) |
| Pénalisé par les frais de récupération actuels | Page Blobs (non supportés) |

### Lien

📝 Mon analyse détaillée : [blog.smartcloudarchitect.fr — Smart Tier](https://blog.smartcloudarchitect.fr/azure-storage-account-smart-tier) — matrice de décision exhaustive.

---

## Auditer les Storage Accounts mal tiérés

### Identifier les comptes en Hot uniquement

```kql
Resources
| where type =~ 'microsoft.storage/storageaccounts'
| extend accessTier = tostring(properties.accessTier)
| extend kind = tostring(kind)
| where accessTier == 'Hot' and kind in~ ('StorageV2', 'BlobStorage')
| project name, resourceGroup, location, accessTier, kind,
          replication = tostring(sku.name)
| order by resourceGroup
```

### Identifier ceux sans Lifecycle policy

Combiner avec une requête sur les management policies (nécessite l'API ARM, pas directement dans Resource Graph).

Voir [scripts/powershell/Get-StorageAccountsWithoutLifecycle.ps1](../scripts/powershell/Get-StorageAccountsWithoutLifecycle.ps1).

---

## Économies typiques

| Profil | Économie |
|---|---|
| Logs archivés 30j → Cool, 90j → Cold | -50 % sur les comptes log-only |
| Backups quotidiens 30j → Cool, 1y → Archive | -70 % sur les comptes backup |
| Archives compliance 1y → Archive | -90 % sur le tier |
| Médias actifs + Smart Tier | -25 à -40 % selon usage |

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Descendre en Cool avant 30 jours | Pénalité = paiement du reste du minimum retention |
| Archive sur données accédées en urgence | Réhydratation = plusieurs heures d'attente |
| Lifecycle policy sans filtre `prefixMatch` | Application à tout le compte, y compris assets web actifs |
| Ne pas surveiller les coûts d'accès | "Optimisation" plus chère que le tier d'origine |
| Smart Tier sur Page Blobs | Non supporté — erreur silencieuse |

---

## Liens utiles

- [Lifecycle Management — Documentation](https://learn.microsoft.com/azure/storage/blobs/lifecycle-management-overview)
- [Blob access tiers](https://learn.microsoft.com/azure/storage/blobs/access-tiers-overview)
- [Last access time tracking](https://learn.microsoft.com/azure/storage/blobs/lifecycle-management-overview#move-data-based-on-last-accessed-time)
- [Pricing — Block Blob](https://azure.microsoft.com/pricing/details/storage/blobs/)
- [Smart Tier announcement](https://techcommunity.microsoft.com/category/azure/azure-storage)

---

## Artefacts du repo

- [scripts/az-cli/apply-lifecycle-policy.sh](../scripts/az-cli/apply-lifecycle-policy.sh)
- [scripts/az-cli/lifecycle-policy-logs.json](../scripts/az-cli/lifecycle-policy-logs.json) — policy type "logs"
- [scripts/powershell/Get-StorageAccountsWithoutLifecycle.ps1](../scripts/powershell/Get-StorageAccountsWithoutLifecycle.ps1)
- [kql/inventory/storage-accounts-hot-tier.kql](../kql/inventory/storage-accounts-hot-tier.kql)

---

**Précédent** : [04 — Ressources orphelines](04-orphan-resources.md) · **Suivant** : [06 — Disques managés](06-managed-disks.md)
