# Quick Win #1 — Right-sizing des VMs

> **Économies typiques** : 20-40 % sur les VMs sur-dimensionnées
> **Effort** : Moyen à élevé (chantier de fond, 2-3 mois)
> **Risque** : Modéré (impact perf si décision basée sur trop peu de données)

## La vraie nature de ce "quick win"

Le right-sizing est présenté partout comme **LE** quick win #1, mais en pratique terrain c'est l'**action la plus complexe et chronophage** de la liste. Sur le papier oui, dans la réalité non.

Pourquoi ce n'est pas un vrai "quick" win :

1. **Les 14 jours d'Azure Advisor ne suffisent JAMAIS en production réelle**
   - 3 mois minimum pour capturer les cycles de clôture (mensuelle, trimestrielle)
   - Sur l'ERP, viser 6 mois pour capter la clôture annuelle

2. **Le vrai coût caché est dans les heures de discussion**
   - Validation avec l'équipe applicative (qui craint la dégradation)
   - Convaincre le métier qui se souvient de l'incident de 2022
   - Négocier une fenêtre de maintenance
   - Préparer un plan de rollback
   - **ROI effort/économie souvent défavorable VM par VM**

3. **La résistance organisationnelle est sous-estimée**
   - "Si on downsize, j'aurai un problème de perf et c'est ma faute"
   - "On a payé cher pour cette taille, ne touchez pas"
   - "Le serveur tient depuis 5 ans, ne changez rien"

**Positionnement** : à planifier en J7+ du [plan d'action 7 jours](99-action-plan-7-days.md), pas en J1. Démarrez par les low-hanging fruits (auto-shutdown, ressources orphelines) pour gagner en crédibilité.

---

## Méthodologie réaliste

### Étape 1 — Identifier les candidats (1/2 j)

Lister toutes les recommandations Azure Advisor de catégorie *Cost*, type *Right-size* :

```bash
az advisor recommendation list --category Cost \
  --query "[?contains(shortDescription.solution, 'Right-size')]" \
  --output table
```

Voir aussi : [scripts/powershell/Get-RightsizeRecommendations.ps1](../scripts/powershell/Get-RightsizeRecommendations.ps1).

### Étape 2 — Vérifier sur 3 mois MINIMUM de métriques (2-3 sem)

Pour chaque VM candidate, requêter dans Azure Monitor :

```kql
// À exécuter sur le workspace Log Analytics lié à la VM (AzureMonitor agent)
Perf
| where TimeGenerated > ago(90d)
| where Computer == "vm-prod-app-01"
| where ObjectName == "Processor" and CounterName == "% Processor Time"
| summarize avg_cpu = avg(CounterValue),
            p95_cpu = percentile(CounterValue, 95),
            max_cpu = max(CounterValue)
            by bin(TimeGenerated, 1d)
| order by TimeGenerated desc
```

Critères à mesurer :

| Métrique | Seuil suggéré pour downsizing |
|---|---|
| **CPU avg** | < 20 % sur 90j |
| **CPU p95** | < 60 % (les pics comptent !) |
| **RAM avg** | < 50 % |
| **Pression mémoire / swap** | Négligeable |
| **Disk IOPS p95** | < 50 % de la limite SKU |
| **Network bursts cross-region** | Stable |

### Étape 3 — Aligner avec le métier (1-2 sem)

- Présenter **les courbes** (pas juste un chiffre)
- Proposer un downsizing **progressif** (D8 → D4 plutôt que D8 → B2)
- Garantir le retour arrière en 5 min via le portail
- Démarrer par **preprod / test**, puis prod non-critique
- Réserver la **prod critique** pour la fin de la roadmap

### Étape 4 — Resize en heures creuses

Le resize nécessite un **reboot** sur Windows et certaines distributions Linux. Planifier en fenêtre de maintenance.

```bash
# Stopper la VM avant resize (recommandé pour passer entre familles)
az vm deallocate -g rg-prod -n vm-prod-app-01
az vm resize -g rg-prod -n vm-prod-app-01 --size Standard_D4s_v5
az vm start -g rg-prod -n vm-prod-app-01
```

---

## Cas particuliers et nuances

### Familles burstable (B-series)

Pour les VMs avec **CPU avg < 10 %** mais **pics réguliers**, les B-series (B2s, B4ms...) sont souvent un meilleur compromis que de descendre d'une taille D :

- Tarif horaire bien inférieur
- "Banque de crédits CPU" qui se constitue durant les périodes creuses
- **Risque** : si pic prolongé > crédits disponibles, throttling

```bash
az vm list --query "[?hardwareProfile.vmSize=='Standard_D2s_v3']" -o table
# → candidats à passer en B2ms, surtout sur du dev/preprod
```

### VMs Standard SQL / DB managées

Le right-sizing d'une VM SQL Server hébergeant un moteur on-prem-style est **plus risqué** : la cache mémoire SQL Server s'adapte à la RAM disponible, descendre peut dégrader les performances de requêtes complexes.

➡ Pour les DB, considérer plutôt une **migration vers SQL Database (PaaS) en mode Serverless** : voir [Quick Win #10](10-sql-serverless-app-service.md).

### Disques attachés à la VM

Attention aux **limites IOPS différentes selon le SKU** :

- D2s_v3 : 3 200 IOPS max
- D4s_v3 : 6 400 IOPS max
- D8s_v3 : 12 800 IOPS max

Si vous downsize une VM avec un disque Premium P30 (5 000 IOPS) sur D2s_v3, vous **plafonnerez à 3 200 IOPS** au niveau VM.

---

## Économies typiques

| Scénario | Économie / VM / an |
|---|---|
| D8s_v3 → D4s_v3 (CPU avg 12 %) | ~1 840 € |
| E16s_v3 → E8s_v3 (CPU avg 18 %) | ~2 950 € |
| Shutdown VM inactive depuis 14j | ~720 € |
| Reservation 1 an (D-series, 47 VMs) | ~8 400 € |

Sur un parc de 100 VMs, on identifie facilement **50 k€/an** de gains potentiels. Mais comptez aussi **10-15 jours·homme de coordination** pour un parc de 50 VMs.

---

## Pièges à éviter

| Piège | Conséquence |
|---|---|
| Faire confiance aveugle à Advisor (14j) | Dégradation perf en clôture mensuelle |
| Descendre brutalement (D8 → B2) | Throttling CPU continu, incident |
| Ignorer les limites IOPS du nouveau SKU | Disques plafonnés au niveau VM |
| Right-sizing en pleine clôture trimestrielle | Le pic exact qu'il fallait capter |
| Ne pas documenter le rollback | Stress et perte de confiance |

---

## Liens utiles

- [Azure Advisor — Cost recommendations](https://learn.microsoft.com/azure/advisor/advisor-reference-cost-recommendations)
- [VM resizing — Documentation](https://learn.microsoft.com/azure/virtual-machines/resize-vm)
- [VM size families](https://learn.microsoft.com/azure/virtual-machines/sizes)
- [B-series burstable VMs](https://learn.microsoft.com/azure/virtual-machines/sizes-b-series-burstable)

---

## Artefacts du repo

- [scripts/powershell/Get-RightsizeRecommendations.ps1](../scripts/powershell/Get-RightsizeRecommendations.ps1) — extraction Advisor + métriques 90j
- [kql/inventory/vms-by-sku.kql](../kql/inventory/vms-by-sku.kql) — inventaire des SKUs déployés
- [kql/inventory/vms-with-low-cpu.kql](../kql/inventory/vms-with-low-cpu.kql) — VMs avec CPU avg < 20 %

---

**Précédent** : [00 — Outils natifs](00-finops-tooling.md) · **Suivant** : [02 — Auto-shutdown DEV/TEST](02-auto-shutdown-dev-test.md)
