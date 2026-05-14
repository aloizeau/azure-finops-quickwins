# Quick Win #2 — Auto-shutdown des environnements DEV/TEST

> **Économies typiques** : ~67 % sur le compute DEV
> **Effort** : Très faible (5 min par VM ou batch)
> **Risque** : Quasi nul (VMs DEV/TEST uniquement)

C'est probablement le quick win avec le **meilleur ROI/effort** de toute la liste.

## Le calcul

| Configuration | Heures / semaine | Heures / an |
|---|---|---|
| 24/7 (par défaut) | 168 h | **8 736 h** |
| Auto-shutdown 19h-7h + week-end | 55 h | **2 860 h** |
| **Économie** | -67 % | -67 % |

### Exemple concret

Une VM dev `Standard_D2s_v3` coûte ~70 €/mois en 24/7 → ~23 €/mois avec auto-shutdown 19h-7h + WE.

Sur un parc de 50 VMs DEV : **~28 k€/an d'économies**.

---

## 3 méthodes pour l'implémenter

### Méthode 1 — Auto-shutdown natif (le plus simple)

Disponible directement sur chaque VM, **gratuit**, configurable en 30 secondes.

#### Via le portail
1. VM → **Operations** → **Auto-shutdown**
2. Activer, choisir l'heure (par défaut UTC, attention au fuseau)
3. Optionnel : email de notification 30 min avant

#### Via Azure CLI

```bash
# Activer l'auto-shutdown sur une VM (19h Paris)
az vm auto-shutdown -g rg-dev -n vm-dev-app-01 --time 1900 \
  --email "dev-team@company.com"
```

**Limitation** : il n'y a **pas d'auto-start natif**. Pour un démarrage automatique le matin, il faut Azure Automation (méthode 2) ou DevTest Labs (méthode 3).

### Méthode 2 — Azure Automation + Runbook

Pour démarrer **ET** arrêter selon planning. Idéal pour des fenêtres complexes (lun-ven 7h-19h).

1. Créer un **Automation Account**
2. Importer le Runbook officiel **Start/Stop VMs during off-hours** depuis la galerie Microsoft, ou un runbook PowerShell custom
3. Programmer via **Schedules**
4. Tagger les VMs avec `Schedule:WorkHours` pour appliquer la politique

**Runbook officiel** : [Microsoft Start/Stop VMs v2](https://learn.microsoft.com/azure/azure-functions/start-stop-vms/overview) (déploiement via une solution Azure Function).

### Méthode 3 — Azure DevTest Labs

Service spécifique pour les environnements de dev/test structurés.

- Politiques globales (taille max VM, nombre max par utilisateur)
- Formules réutilisables
- **Auto-shutdown ET auto-start intégrés**
- Claims (un dev "claim" une VM dispo dans un pool)

➡ Recommandé si vous avez **> 20 développeurs** sur Azure.

[Documentation DevTest Labs](https://learn.microsoft.com/azure/devtest-labs/devtest-lab-overview)

---

## Script — Activer en masse via tags

Voir [scripts/az-cli/enable-auto-shutdown-vms.sh](../scripts/az-cli/enable-auto-shutdown-vms.sh) pour activer l'auto-shutdown sur toutes les VMs avec le tag `Environment=dev`.

Voir [scripts/powershell/Set-AutoShutdownAll.ps1](../scripts/powershell/Set-AutoShutdownAll.ps1) pour la version PowerShell.

---

## Identifier les VMs candidates

```kql
// Lister toutes les VMs sans auto-shutdown configuré
Resources
| where type =~ 'microsoft.compute/virtualmachines'
| extend tags = tostring(tags)
| project id, vmName=name, resourceGroup, location, sku=tostring(properties.hardwareProfile.vmSize),
          environment=tostring(tags.Environment), powerState=tostring(properties.extended.instanceView.powerState.displayStatus)
| join kind=leftouter (
    Resources
    | where type =~ 'microsoft.devtestlab/schedules'
    | project scheduleVmId=tostring(properties.targetResourceId), scheduleStatus=properties.status
) on $left.id == $right.scheduleVmId
| where isempty(scheduleVmId) or scheduleStatus != "Enabled"
| where environment in~ ('dev', 'test', 'preprod') or resourceGroup contains 'dev'
| project vmName, resourceGroup, location, sku, environment, powerState
| order by environment, vmName
```

Voir [kql/governance/vms-without-autoshutdown.kql](../kql/governance/vms-without-autoshutdown.kql).

---

## Question fréquente : et pour les bases SQL ?

Pour les SQL Database (PaaS), il faut passer en **mode Serverless** (auto-pause). Voir [Quick Win #10](10-sql-serverless-app-service.md).

Pour SQL Server sur VM IaaS, l'auto-shutdown VM s'applique mais nécessite que le service SQL gère le shutdown propre (ce qui est standard).

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Fuseau horaire mal réglé (UTC vs local) | VMs arrêtées en pleine journée |
| Pas de notification email | Surprise pour les développeurs en heures sup. |
| Auto-shutdown sur VMs PROD par erreur | Incident |
| Pas d'auto-start configuré | Devs perdent 15 min/matin à démarrer |

**Bonne pratique** : tagger explicitement `Environment=prod` les VMs critiques et utiliser une **Azure Policy** pour interdire l'extension `dailyShutdown` dessus.

---

## Liens utiles

- [Auto-shutdown on VMs — Documentation](https://learn.microsoft.com/azure/virtual-machines/auto-shutdown-vm)
- [Start/Stop VMs v2 (Function-based)](https://learn.microsoft.com/azure/azure-functions/start-stop-vms/overview)
- [Azure DevTest Labs](https://learn.microsoft.com/azure/devtest-labs/devtest-lab-overview)
- [Azure Automation — Runbooks](https://learn.microsoft.com/azure/automation/automation-runbook-types)

---

## Artefacts du repo

- [scripts/az-cli/enable-auto-shutdown-vms.sh](../scripts/az-cli/enable-auto-shutdown-vms.sh)
- [scripts/powershell/Set-AutoShutdownAll.ps1](../scripts/powershell/Set-AutoShutdownAll.ps1)
- [kql/governance/vms-without-autoshutdown.kql](../kql/governance/vms-without-autoshutdown.kql)

---

**Précédent** : [01 — Right-sizing](01-rightsizing-vms.md) · **Suivant** : [03 — Spot VMs](03-spot-vms.md)
