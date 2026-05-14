# Références prix Azure (indicatifs France Central)

> ⚠️ Ces prix sont des **ordres de grandeur** publiés à titre indicatif. **Toujours valider** sur [le Pricing Calculator officiel](https://azure.microsoft.com/pricing/calculator/) avant décision.
> Date de référence : **2026**. Tarifs en EUR HT.

## VMs (compute)

### Familles principales (Linux PAYG, France Central)

| SKU | vCPU | RAM | Tarif horaire | Tarif mensuel |
|---|:--:|:--:|---:|---:|
| Standard_B2s | 2 | 4 GB | ~0,043 € | ~31 € |
| Standard_B2ms | 2 | 8 GB | ~0,084 € | ~61 € |
| Standard_B4ms | 4 | 16 GB | ~0,170 € | ~124 € |
| Standard_D2s_v5 | 2 | 8 GB | ~0,113 € | ~82 € |
| Standard_D4s_v5 | 4 | 16 GB | ~0,226 € | ~165 € |
| Standard_D8s_v5 | 8 | 32 GB | ~0,452 € | ~330 € |
| Standard_D16s_v5 | 16 | 64 GB | ~0,904 € | ~660 € |
| Standard_E4s_v5 | 4 | 32 GB | ~0,253 € | ~185 € |
| Standard_E8s_v5 | 8 | 64 GB | ~0,506 € | ~370 € |
| Standard_F4s_v2 | 4 | 8 GB | ~0,201 € | ~147 € |

### Windows = Linux + ~30 % (sans AHB)

### Spot (estimation, varie selon eviction rate)

| SKU | Spot ratio typique | Tarif mensuel approx |
|---|:--:|---:|
| Standard_D4s_v5 | -85 % | ~25 € |
| Standard_D8s_v5 | -85 % | ~50 € |
| Standard_E16s_v5 | -80 % | ~150 € |

---

## Stockage Blob

### Tiers (par Go/mois, LRS)

| Tier | Prix stockage | Prix lectures (par 10 000) | Prix écritures (par 10 000) |
|---|---|---|---|
| Hot | ~0,019 € | ~0,005 € | ~0,055 € |
| Cool | ~0,010 € | ~0,011 € | ~0,110 € |
| Cold | ~0,0036 € | ~0,055 € | ~0,165 € |
| Archive | ~0,00099 € | ~5,50 € | ~0,165 € |

### Redondance (multiplicateur sur tier)

| Redondance | Multiplicateur |
|---|---|
| LRS | ×1 |
| ZRS | ×1,25 |
| GRS | ×2 |
| GZRS | ×2,5 |
| RA-GRS | ×2,5 |

---

## Disques managés (France Central)

| Type | Taille | IOPS | Throughput | Tarif mensuel |
|---|---|---|---|---|
| Standard HDD (S30 - 1 TB) | 1024 GB | 500 | 60 MB/s | ~40 € |
| Standard SSD (E30 - 1 TB) | 1024 GB | 500 | 60 MB/s | ~70 € |
| Premium SSD (P30 - 1 TB) | 1024 GB | 5 000 | 200 MB/s | ~135 € |
| Premium SSD v2 (1 TB, 3 000 IOPS) | 1024 GB | 3 000 | 125 MB/s | ~165 € |
| Ultra SSD (1 TB, 5 000 IOPS) | 1024 GB | 5 000 | 200 MB/s | ~280 € |

---

## SQL Database (vCore-based, GP General Purpose)

| Configuration | Tarif mensuel |
|---|---:|
| GP_Gen5_2 (provisioned, 2 vCore) | ~360 € |
| GP_Gen5_4 (provisioned, 4 vCore) | ~720 € |
| GP_S_Gen5 (serverless, 0,5-2 vCore, 4h/jour) | ~80 € |
| GP_S_Gen5 (serverless, 0,5-2 vCore, 1h/jour) | ~25 € |
| Hyperscale 2 vCore | ~395 € |

**AHB sur SQL : -30 à -55 %**

---

## App Service Plans (Linux, hosting + 1 app moyenne)

| SKU | Tarif mensuel |
|---|---:|
| F1 (Free) | 0 € |
| B1 | ~13 € |
| B2 | ~26 € |
| S1 | ~70 € |
| **P0v3** | ~60 € |
| **P1v3** | ~125 € |
| **P2v3** | ~250 € |

---

## Bandwidth (egress)

| Direction | Tarif |
|---|---|
| 5 premiers Go/mois sortie Internet | Gratuit |
| Suite (jusqu'à 10 TB) | ~0,08 €/Go |
| Inter-régions (Europe) | ~0,02 €/Go |
| Intra-région, inter-AZ | ~0,01 €/Go (selon service) |

---

## Public IPs

| SKU | Tarif mensuel |
|---|---:|
| Basic Static IPv4 | ~3 € |
| Standard Static IPv4 | ~3,30 € |
| Public IP Prefix /29 (8 IPs) | ~24 € |

---

## Log Analytics

| Tier | Ingestion | Recherche | Cas d'usage |
|---|---|---|---|
| Analytics | ~2,80 €/Go | gratuite (90j) | Sécurité, troubleshooting actif |
| **Basic Logs** | ~0,50 €/Go | ~0,005 €/Go scanné | Logs ponctuellement consultés |
| **Auxiliary** | ~0,15 €/Go | ~0,005 €/Go scanné | Audit pure, rare consultation |
| Archive | ~0,02 €/Go/mois | réhydratation requise | Compliance long terme |

**Commitment Tier 100 GB/jour** : -15 %, **500 GB/jour** : -20 %, **1 TB/jour** : -25 %.

---

## Microsoft Sentinel

Add-on sur Log Analytics : **~2,30 €/Go ingéré** en plus du tarif LA.
Commitment Tier disponible : -15 à -50 %.

---

## Réductions cumulables

| Cumul | Économie totale typique |
|---|---|
| RI 3 ans | -50 à -72 % |
| Savings Plans 3 ans | -40 à -65 % |
| AHB seul | -36 à -56 % |
| **RI 3 ans + AHB Windows** | **-78 à -80 %** |
| **RI 3 ans + AHB + ESU** (cas legacy) | jusqu'à -85 % |

---

## Sources

- [Pricing calculator Azure](https://azure.microsoft.com/pricing/calculator/)
- [Retail Prices API](https://learn.microsoft.com/rest/api/cost-management/retail-prices/azure-retail-prices)
- [AHB pricing page](https://azure.microsoft.com/pricing/offers/hybrid-benefit/)
- [Spot pricing page](https://azure.microsoft.com/pricing/spot/)
- [Log Analytics pricing](https://azure.microsoft.com/pricing/details/monitor/)

**Toujours valider sur le pricing calculator officiel avant décision.**
