# Documentation — Azure FinOps Quick Wins

Documentation détaillée de chaque quick win, dans l'ordre recommandé du webinar.

## Sommaire

| # | Titre | Effort | Économie typique |
|---|---|:--:|:--:|
| [00](00-finops-tooling.md) | Outils natifs Azure (Cost Mgmt, Advisor, Budgets, Resource Graph) | — | Pré-requis |
| [01](01-rightsizing-vms.md) | Right-sizing des VMs | Moyen | 20-40 % |
| [02](02-auto-shutdown-dev-test.md) | Auto-shutdown DEV/TEST | Faible | ~67 % |
| [03](03-spot-vms.md) | Spot Virtual Machines | Moyen | jusqu'à -90 % |
| [04](04-orphan-resources.md) | Ressources orphelines (dont CRGs) | Faible | 5-15 % |
| [05](05-storage-tiering.md) | Tiering du stockage Blob | Faible | 30-50 % |
| [06](06-managed-disks.md) | Bon type de disque managé | Faible | 30-60 % |
| [07](07-reservations-savings-plans.md) | Réservations & Savings Plans | Réflexion | 15-72 % |
| [08](08-azure-hybrid-benefit.md) | Azure Hybrid Benefit (AHB) | 1 clic | jusqu'à -80 % |
| [09](09-tags-budgets.md) | Tags + Budgets | Faible | Gouvernance |
| [10](10-sql-serverless-app-service.md) | SQL Serverless + App Service partagés | Faible | 30-80 % |
| [11](11-hidden-costs-egress-logs.md) | Coûts cachés (egress + Log Analytics) | Audit | 30-50 % |
| [99](99-action-plan-7-days.md) | **Plan d'action 7 jours** | — | — |

## Convention de lecture

Chaque page est structurée comme suit :

1. **Résumé** : économie typique, effort, risque
2. **Le principe** : explication technique
3. **Méthodologie / activation** : étapes concrètes
4. **Cas particuliers et nuances** : pièges, exceptions
5. **Économies typiques** : chiffres réalistes
6. **Liens utiles** : docs officielles
7. **Artefacts du repo** : scripts / KQL / Bicep prêts à l'emploi
8. **Navigation** : précédent / suivant

## Pour démarrer

➡ Aller directement au **[Plan d'action 7 jours](99-action-plan-7-days.md)** pour un parcours guidé.
