# Quick Win #6 — Choisir le bon type de disque managé

> **Économies typiques** : 30-60 % sur les disques en passant Premium → Standard SSD/HDD pour les workloads non-critiques
> **Effort** : Faible
> **Risque** : Faible si décision basée sur métriques

Le choix du type de disque est l'une des décisions les plus impactantes financièrement, **et souvent prise par défaut**.

## Les 5 types disponibles

| Type | Coût relatif (P30 - 1 To) | IOPS | Latence | Cas d'usage |
|---|---|---|---|---|
| **Ultra SSD** | ~280 €/mo | Configurables | Sub-ms | SAP HANA, gros SQL OLTP |
| **Premium SSD v2** | ~165 €/mo | Modulables | Sub-ms | Production avec besoin flexible |
| **Premium SSD** | ~135 €/mo | Fixes (P30 = 5 000) | < 10 ms | Production "classique" |
| **Standard SSD** | ~70 €/mo | < 6 000 | < 10 ms (variable) | Test, preprod |
| **Standard HDD** | ~40 €/mo | < 2 000 | < 20 ms | Backup, archives, dev |

> **Règle** : pas de Premium par défaut. Démarrer en Standard SSD, monter si latence prouvée par les métriques.

---

## Erreurs classiques

| Erreur | Correction |
|---|---|
| Premium SSD pour une VM dev | **Standard SSD ou HDD** font le travail à -50 à -80 % |
| Ultra SSD "au cas où" | **Premium SSD v2** suffit dans 90 % des cas |
| Disque jamais redescendu après archivage | **Tiering applicatif** ou downgrade |
| Disque OS en Premium pour un site web statique | **Standard SSD** est largement suffisant |
| Une VM SQL avec disques data Premium + disque OS Premium | **Disque OS en Standard SSD**, data en Premium |

---

## Comment décider (méthodologie)

### Étape 1 — Mesurer

Mesurer les IOPS actuels via Azure Monitor (Disk Read/Write IOPS sur 30 jours).

```kql
// Métriques disque sur 30 jours
AzureMetrics
| where ResourceProvider == "MICROSOFT.COMPUTE"
| where MetricName in ("Disk Read Operations/Sec", "Disk Write Operations/Sec")
| where TimeGenerated > ago(30d)
| extend vmName = tostring(split(Resource, '/')[-1])
| summarize avgIOPS = avg(Average), p95IOPS = percentile(Maximum, 95) by vmName, MetricName, bin(TimeGenerated, 1d)
| order by p95IOPS desc
```

### Étape 2 — Comparer

| Métrique | Si... | Action |
|---|---|---|
| IOPS p95 < 50 % de la limite SKU | Sur-dimensionné | Descendre d'un tier |
| Latence > 20 ms en pic + impact applicatif | Sous-dimensionné | Monter |
| IOPS variables (bursts ponctuels) | Workload incertain | **Premium SSD v2** (modulable) |
| Latence stable < 10 ms | OK | Conserver |

### Étape 3 — Migrer

Pour un disque OS, **arrêt VM requis** :

```bash
# Stopper la VM
az vm deallocate -g rg-prod -n vm-prod-01

# Changer le SKU du disque OS
az disk update -g rg-prod -n vm-prod-01-osdisk --sku Standard_LRS

# Redémarrer
az vm start -g rg-prod -n vm-prod-01
```

Pour un disque de **data** : possible **à chaud** (live SKU change) sur les disques managés. Limité aux changements Standard ↔ Premium SSD ↔ Premium SSD v2 sous certaines conditions.

---

## Bonus — Premium SSD v2

Disque GA depuis 2023, sous-utilisé. C'est **souvent un meilleur compromis** que Premium SSD classique :

| Aspect | Premium SSD | Premium SSD v2 |
|---|---|---|
| IOPS | Couplés à la taille (P30 = 5 000) | Configurables 3 000 → 80 000 |
| Throughput | Couplé à la taille | Configurable 125 → 1 200 MB/s |
| Tailles | Discrétisées (P10, P20, P30...) | Continues (1 GiB → 64 TiB) |
| Réservations | Oui | Non |
| Disque OS | Oui | **Non** (data uniquement) |

**Cas d'usage idéal Premium SSD v2** : workloads avec IOPS variables. Vous payez juste ce dont vous avez besoin.

---

## Audit — disques Premium sous-utilisés

```kql
// Disques Premium SSD (P30 ou plus) attachés à des VMs
Resources
| where type =~ 'microsoft.compute/disks'
| where sku.tier =~ 'Premium' and toint(properties.diskSizeGB) >= 1024
| extend vmId = tolower(tostring(managedBy))
| project diskName = name, sizeGB = properties.diskSizeGB, sku = sku.name, vmId, resourceGroup
| order by sizeGB desc
```

Puis croiser avec les métriques IOPS sur 30 jours (cf. requête KQL plus haut).

---

## Économies typiques

| Migration | Économie / disque / mois |
|---|---|
| Premium P30 (1 To) → Standard SSD E30 (1 To) | -48 % (~65 €) |
| Premium P30 → Standard HDD S30 | -70 % (~95 €) |
| Premium P30 fixed IOPS → Premium SSD v2 (3 000 IOPS) | -20 à -40 % |
| OS disk Premium → Standard SSD | -50 % (~10-20 €) |

Sur un parc de 200 disques dont 60 % en Premium injustifié : **2-4 k€/mois d'économies** facilement.

---

## Liens utiles

- [Azure managed disk types](https://learn.microsoft.com/azure/virtual-machines/disks-types)
- [Premium SSD v2 — Documentation](https://learn.microsoft.com/azure/virtual-machines/disks-types#premium-ssd-v2)
- [Managed disk pricing](https://azure.microsoft.com/pricing/details/managed-disks/)
- [Live disk SKU changes](https://learn.microsoft.com/azure/virtual-machines/disks-convert-types)

---

## Artefacts du repo

- [kql/inventory/premium-disks.kql](../kql/inventory/premium-disks.kql) — inventaire des disques Premium déployés
- [scripts/powershell/Convert-PremiumToStandardSSD.ps1](../scripts/powershell/Convert-PremiumToStandardSSD.ps1) — migration en masse (avec dry-run)

---

**Précédent** : [05 — Storage tiering](05-storage-tiering.md) · **Suivant** : [07 — Réservations & Savings Plans](07-reservations-savings-plans.md)
