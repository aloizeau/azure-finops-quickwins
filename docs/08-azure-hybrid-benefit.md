# Quick Win #8 — Azure Hybrid Benefit (AHB)

> **Économies typiques** : jusqu'à **-80 %** sur les VMs Windows + SQL (en cumul avec RI 3 ans)
> **Effort** : 1 clic par VM
> **Risque** : Nul si éligibilité confirmée

L'Azure Hybrid Benefit, c'est l'optimisation que **beaucoup d'entreprises ratent** parce qu'elles ne savent pas qu'elles y ont droit.

## Le principe

Si vous avez déjà des licences **Windows Server** ou **SQL Server** avec **Software Assurance** (ou en abonnement), vous pouvez les *amener* sur Azure. Microsoft vous facture alors **uniquement le compute, pas la licence**.

---

## Les chiffres officiels Microsoft

Source : [azure.microsoft.com/pricing/offers/hybrid-benefit](https://azure.microsoft.com/pricing/offers/hybrid-benefit)

| Configuration | Économie |
|---|---|
| AHB seul sur Windows Server | **-36 %** en moyenne vs leading cloud provider |
| **AHB + Reserved VM Instance** | **jusqu'à -80 %** vs pay-as-you-go (plafond officiel) |
| AHB sur SQL Database PaaS | **jusqu'à -30 %** ou plus |
| **AHB + RI + ESU** (Extended Security Updates pour versions legacy) | jusqu'à -85 % (cas spécifique, hors support standard) |

➡ En communication, **annoncer -80 %** (défendable face à toute question).

---

## Différentiel concret (France Central, indicatif)

Une VM Windows `Standard_D4s_v3` :

| Configuration | Coût mensuel | Économie |
|---|---|---|
| Pay-as-you-go | ~330 € | — |
| **Avec AHB activé seul** | ~145 € | **-56 %** |
| **Avec AHB + RI 3 ans** | ~65-70 € | **-78 à -80 %** |

Pour **SQL Server**, c'est encore plus impactant : la licence SQL coûte plus cher que le compute. Activer AHB sur une SQL Database Hyperscale, c'est facilement **-55 %**.

---

## Conditions d'éligibilité

| Produit | Éligibilité |
|---|---|
| **Windows Server** | Software Assurance **OU** abonnement actif (CSP, Open Value, EA) |
| **SQL Server** | Software Assurance Standard/Enterprise edition |
| **Linux RHEL** | Subscription RHEL active |
| **Linux SUSE** | Subscription SUSE active |

➡ Vérifier avec votre **Licensing Manager interne** avant d'activer.

### License Mobility (point clé)

AHB inclut le **License Mobility** : la licence est utilisable **simultanément 180 jours** en cloud + on-prem, ce qui couvre les phases de migration.

---

## Activer en pratique

### Sur une VM existante

#### Via le portail
1. VM → **Configuration**
2. Section **Licensing**
3. Cocher **Azure Hybrid Benefit**
4. Confirmer l'éligibilité (case à cocher)

#### Via Azure CLI

```bash
# VM Windows Server
az vm update -g rg-prod -n vm-win-01 \
  --license-type Windows_Server

# VM Windows Client (Win 10/11 Multi-session — VDI)
az vm update -g rg-prod -n vm-win-01 \
  --license-type Windows_Client

# Désactiver AHB
az vm update -g rg-prod -n vm-win-01 --license-type None
```

Voir [scripts/az-cli/enable-hybrid-benefit-windows.sh](../scripts/az-cli/enable-hybrid-benefit-windows.sh) pour activation en masse.

### En masse via PowerShell

```powershell
# Toutes les VMs Windows Server du tenant
Get-AzVM | Where-Object { $_.StorageProfile.OsDisk.OsType -eq 'Windows' } |
  ForEach-Object {
    Update-AzVM -ResourceGroupName $_.ResourceGroupName `
                -VM $_ `
                -LicenseType 'Windows_Server'
  }
```

Voir [scripts/powershell/Enable-AzureHybridBenefit.ps1](../scripts/powershell/Enable-AzureHybridBenefit.ps1).

### SQL Server (PaaS)

```bash
# SQL Managed Instance
az sql mi update -g rg-sql -n sql-mi-prod-01 --license-type BasePrice

# SQL Database (Hyperscale, Business Critical, General Purpose)
az sql db update -g rg-sql -s sqlsrv-prod -n mydb --license-type BasePrice
```

### Avec Azure Policy — appliquer automatiquement

Voir [policies/require-ahb-on-windows-vms.json](../policies/require-ahb-on-windows-vms.json).

---

## Audit — VMs Windows sans AHB

```kql
Resources
| where type =~ 'microsoft.compute/virtualmachines'
| extend osType = tostring(properties.storageProfile.osDisk.osType)
| extend licenseType = tostring(properties.licenseType)
| where osType == 'Windows'
| where licenseType == '' or licenseType !in ('Windows_Server', 'Windows_Client')
| project name, resourceGroup, location,
          vmSize = tostring(properties.hardwareProfile.vmSize),
          osType, licenseType
| order by resourceGroup, name
```

Voir [kql/governance/windows-vms-without-ahb.kql](../kql/governance/windows-vms-without-ahb.kql).

---

## Questions fréquentes

### "Et si je n'ai pas de Software Assurance ?"

Vérifiez : la plupart des contrats **Enterprise Agreement** incluent la SA par défaut. Demander au Licensing Manager ou au revendeur.

### "On peut perdre les licences en local en activant AHB ?"

**Non.** AHB inclut le License Mobility : la licence est utilisable simultanément 180 jours en cloud + on-prem (pour migration).

### "Et pour les VMs Linux RHEL / SUSE ?"

Oui, AHB s'applique aussi via **Azure Hybrid Benefit for Red Hat** et **Azure Hybrid Benefit for SUSE**. Vérification de l'éligibilité au moment de la création de la VM.

### "Et pour Windows Client (Win 10/11) ?"

Oui pour les VMs **multi-session** type VDI (`Windows_Client`). Nécessite Windows Enterprise E3/E5 ou A3/A5.

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Activer AHB sans valider l'éligibilité licence | Risque de non-conformité Microsoft Audit |
| Oublier de réviser après cession d'une licence | Dépassement du nombre de cores autorisés |
| AHB sur VM Linux par défaut (RHEL/SUSE) | OK si subscription active, sinon non |
| Confondre **Hybrid Benefit** et **Reserved Instance** | Cumulables — il faut les **deux** pour -80 % |

---

## Économies typiques

| Profil | Économie / VM / an |
|---|---|
| VM Windows D4s_v3 + AHB | -56 % vs PAYG (~2 200 €/an) |
| VM Windows D4s_v3 + AHB + RI 3 ans | -78 à -80 % (~3 100 €/an) |
| SQL DB GP_Gen5_4 + AHB | -55 % (~1 500 €/an) |

Sur un parc de 100 VMs Windows + SQL : **40 à 200 k€/an d'économies**.

---

## Liens utiles

- [Azure Hybrid Benefit — Overview](https://learn.microsoft.com/azure/virtual-machines/windows/hybrid-use-benefit-licensing)
- [Hybrid Benefit pricing](https://azure.microsoft.com/pricing/offers/hybrid-benefit/)
- [Hybrid Benefit for SQL Server](https://learn.microsoft.com/azure/azure-sql/database/cost-management?view=azuresql#azure-hybrid-benefit)
- [Hybrid Benefit for Linux](https://learn.microsoft.com/azure/virtual-machines/linux/azure-hybrid-benefit-linux)
- [Hybrid Benefit Calculator](https://azure.microsoft.com/pricing/hybrid-benefit/)

---

## Artefacts du repo

- [scripts/az-cli/enable-hybrid-benefit-windows.sh](../scripts/az-cli/enable-hybrid-benefit-windows.sh)
- [scripts/powershell/Enable-AzureHybridBenefit.ps1](../scripts/powershell/Enable-AzureHybridBenefit.ps1)
- [kql/governance/windows-vms-without-ahb.kql](../kql/governance/windows-vms-without-ahb.kql)
- [policies/require-ahb-on-windows-vms.json](../policies/require-ahb-on-windows-vms.json)

---

**Précédent** : [07 — Réservations & Savings Plans](07-reservations-savings-plans.md) · **Suivant** : [09 — Tags + Budgets](09-tags-budgets.md)
