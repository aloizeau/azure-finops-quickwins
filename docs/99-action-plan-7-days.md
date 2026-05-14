# Plan d'action 7 jours

> Résultat typique : **15 à 30 % d'économies** sur la facture mensuelle pour **5 à 10 jours·homme** d'effort.

## Vue d'ensemble

| Jour | Thème | Effort | Quick wins concernés |
|:--:|---|:--:|---|
| **J1** | Audit Cost Management | 1/2 j | [#0](00-finops-tooling.md) |
| **J2** | Outils & gouvernance | 1/2 j | [#9](09-tags-budgets.md) |
| **J3** | Compute facile | 1 j | [#2](02-auto-shutdown-dev-test.md), [#3](03-spot-vms.md) |
| **J4** | Storage | 1 j | [#4](04-orphan-resources.md), [#5](05-storage-tiering.md), [#6](06-managed-disks.md) |
| **J5** | Engagements | 1 j | [#7](07-reservations-savings-plans.md), [#8](08-azure-hybrid-benefit.md) |
| **J6** | Logs & egress | 1 j | [#11](11-hidden-costs-egress-logs.md) |
| **J7+** | Right-sizing (chantier) | 2-3 mois | [#1](01-rightsizing-vms.md) |

---

## J1 — Audit Cost Management (1/2 journée)

### Checklist

- [ ] Cost Management → Cost analysis → Group by **Service** sur 30 derniers jours → top 10 services en coût
- [ ] Group by **Resource group** → top 10 RG
- [ ] Vue **Daily** → identifier les pics
- [ ] Vue **Forecast** → cible fin de mois et fin d'année
- [ ] Sauvegarder en CSV pour partager avec la direction
- [ ] Identifier les services suspects (Bandwidth, Compute non-prod, Log Analytics si > compute)

### Livrable

Un PPT/PDF de 3 slides : top 10 services, top 10 RG, top 3 risques identifiés.

---

## J2 — Outils & gouvernance (1/2 journée)

### Checklist

- [ ] Vérifier qu'Azure Advisor est consulté → noter les top recommandations chiffrées (export CSV)
- [ ] Créer **1 budget par souscription** avec alertes à 50/80/100/110 %
- [ ] Activer **tag inheritance** dans Cost Management settings
- [ ] Définir vos **5 tags obligatoires** (Environment, Owner, CostCenter, Application, Project)
- [ ] Préparer Azure Policy `require-tags.json` à appliquer

### Scripts associés

- [scripts/az-cli/set-budget.sh](../scripts/az-cli/set-budget.sh)
- [scripts/bicep/budget-with-alerts.bicep](../scripts/bicep/budget-with-alerts.bicep)
- [policies/require-tags.json](../policies/require-tags.json)

---

## J3 — Quick wins compute faciles (1 jour)

### Checklist

- [ ] **Auto-shutdown** sur 100 % des VMs DEV/TEST (par tag ou par RG)
- [ ] Identifier les **workloads candidats Spot** (batch, runners CI/CD, AKS pools)
- [ ] Pour AKS : créer un node pool Spot avec autoscaler 0-N
- [ ] Implémenter les top 10 recommandations Advisor **shutdown VM** (gain immédiat)

### Scripts associés

- [scripts/az-cli/enable-auto-shutdown-vms.sh](../scripts/az-cli/enable-auto-shutdown-vms.sh)
- [scripts/powershell/Set-AutoShutdownAll.ps1](../scripts/powershell/Set-AutoShutdownAll.ps1)
- [scripts/bicep/vmss-spot.bicep](../scripts/bicep/vmss-spot.bicep)

---

## J4 — Quick wins storage (1 jour)

### Checklist

- [ ] **Lifecycle Management** sur les Storage Accounts > 100 Go (règles JSON Hot → Cool → Cold → Archive)
- [ ] Pour Storage Accounts modernes : envisager **Smart Tier**
- [ ] Requête KQL **disques non-attachés** → nettoyage (snapshot avant suppression)
- [ ] Vérifier les **snapshots > 90 jours** → suppression
- [ ] Auditer les **disques Premium injustifiés** → migration Standard SSD
- [ ] Détecter les **Capacity Reservation Groups** orphelins ⚠️

### Scripts associés

- [scripts/az-cli/apply-lifecycle-policy.sh](../scripts/az-cli/apply-lifecycle-policy.sh)
- [scripts/az-cli/delete-unattached-disks.sh](../scripts/az-cli/delete-unattached-disks.sh)
- [scripts/powershell/Get-OrphanResources.ps1](../scripts/powershell/Get-OrphanResources.ps1)
- [kql/orphan-resources/](../kql/orphan-resources/)

---

## J5 — Engagements (1 jour)

### Checklist

- [ ] **Reservations recommendations** dans Cost Management → décider d'un mix RI / Savings Plan
- [ ] Activer **Hybrid Benefit** sur les VMs Windows et SQL éligibles (1 clic chacun)
- [ ] Si gros volume : commencer par **70 % de la baseline**, **1 an**, paiement mensuel
- [ ] Documenter la décision (échangeable, frais 12 % max)

### Scripts associés

- [scripts/az-cli/enable-hybrid-benefit-windows.sh](../scripts/az-cli/enable-hybrid-benefit-windows.sh)
- [scripts/powershell/Enable-AzureHybridBenefit.ps1](../scripts/powershell/Enable-AzureHybridBenefit.ps1)
- [scripts/powershell/Get-ReservationRecommendations.ps1](../scripts/powershell/Get-ReservationRecommendations.ps1)

---

## J6 — Logs & egress (1 jour)

### Checklist

- [ ] **Log Analytics → Usage and estimated costs** : identifier les 3 tables les plus volumineuses
- [ ] **Basic Logs** ou **Auxiliary** sur les tables peu requêtées
- [ ] **Filtrer à la source** via Diagnostic Settings (supprimer les categories inutiles)
- [ ] Réduire **rétention** si > 90j sans usage régulier
- [ ] Considérer **Commitment Tier** si > 100 GB/jour
- [ ] **Audit egress** : Cost Management → Group by Meter → Bandwidth
- [ ] Identifier les flux inter-régions à co-localiser
- [ ] Vérifier les Private Link manquants sur les PaaS critiques

### Scripts associés

- [scripts/az-cli/configure-basic-logs.sh](../scripts/az-cli/configure-basic-logs.sh)
- [scripts/powershell/Audit-DiagnosticSettings.ps1](../scripts/powershell/Audit-DiagnosticSettings.ps1)
- [kql/cost-anomalies/log-analytics-top-tables.kql](../kql/cost-anomalies/log-analytics-top-tables.kql)

---

## J7+ — Chantier de fond : right-sizing

> ⚠️ **Ce n'est PAS un quick win**, c'est un chantier qui s'étale sur 2-3 mois.

### Roadmap

- **J7** : démarrer la **collecte de 3 mois** de métriques (Azure Monitor + Log Analytics)
- **Pendant la collecte** : préparer le pitch métier (courbes, scénarios de rollback)
- **En J+90** : discussions avec équipes applicatives, fenêtres de maintenance
- À traiter **VM par VM**, en commençant par DEV/preprod puis prod non-critique
- Réserver la **prod critique** pour la fin (besoin de crédibilité acquise)

Détails : [01-rightsizing-vms.md](01-rightsizing-vms.md).

---

## En parallèle — Industrialiser (à initier dès J7)

| Action | Pourquoi |
|---|---|
| **Azure Policy** : `Require tag : Environment` en Audit puis Deny | Empêche les futures dérives |
| **Azure Policy** : `Allowed VM SKUs` pour bloquer les exotiques | Évite les surprises |
| **Action Group** sur les budgets pour notifier les owners | Boucle d'alerte automatique |
| **Mettre en place une revue trimestrielle FinOps** | Le cloud bouge, suivi régulier |
| **Déployer Microsoft FinOps Hub** (si > 50 k€/mois) | Industrialisation des reports |

---

## Stratégie de communication management

| Phase | Message |
|---|---|
| **J1-J6** | "Voici les économies immédiates : X k€/mois sans risque" |
| **J7+** | "Maintenant on attaque le chantier right-sizing avec les équipes apps" |

Cette séquence permet de **gagner en crédibilité** avant de demander des fenêtres de maintenance.

> Les 6 premiers jours donnent **70-80 % des économies** pour **10 % de l'effort**. Le right-sizing apporte les 20-30 % restants mais coûte **5x plus en jours·homme** de coordination.

---

## Récapitulatif des économies attendues

| Quick win | Économie typique | Effort | Délai d'effet |
|---|:---:|:---:|:---:|
| Auto-shutdown DEV/TEST | -67 % sur compute DEV | Faible | Immédiat |
| Ressources orphelines | -5 à -15 % | Faible | Immédiat |
| Hybrid Benefit Windows/SQL | -36 à -56 % | Faible | Mensuel suivant |
| Reservations 1 an | -25 à -40 % | Moyen | Mensuel suivant |
| Lifecycle storage | -30 à -50 % | Faible | 30-90 jours |
| Spot VMs (workloads éligibles) | -60 à -90 % | Moyen | Immédiat |
| Logs Analytics audit | -30 à -50 % | Audit moyen | Mensuel suivant |
| Right-sizing | -20 à -40 % | Élevé | 3-6 mois |

---

**Précédent** : [11 — Coûts cachés](11-hidden-costs-egress-logs.md)
