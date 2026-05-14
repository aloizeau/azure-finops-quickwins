# Azure Policy definitions

Policies JSON prêtes à déployer pour industrialiser la gouvernance FinOps.

## Policies disponibles

| Fichier | Effect | Description |
|---|---|---|
| [require-tags.json](require-tags.json) | Deny | Refuser la création de RGs sans tags Environment, Owner, CostCenter |
| [allowed-vm-skus.json](allowed-vm-skus.json) | Deny | Limiter les SKUs VM autorisés (évite les exotiques chers) |
| [allowed-locations.json](allowed-locations.json) | Deny | Limiter les régions autorisées (évite egress inter-régions) |
| [require-ahb-on-windows-vms.json](require-ahb-on-windows-vms.json) | Audit | Audit des VMs Windows sans AHB |
| [audit-public-ips.json](audit-public-ips.json) | Audit | Audit des Public IPs orphelines |
| [audit-managed-disks-tier.json](audit-managed-disks-tier.json) | Audit | Audit des disques Premium sur VMs DEV/TEST |

## Déploiement

### Via Azure CLI

```bash
# Création d'une définition de policy
az policy definition create \
  --name "require-finops-tags" \
  --display-name "Require FinOps tags on resource groups" \
  --description "Require Environment, Owner, CostCenter tags" \
  --rules @policies/require-tags.json \
  --mode Indexed

# Assignation à une souscription
az policy assignment create \
  --name "require-finops-tags-assignment" \
  --policy "require-finops-tags" \
  --scope "/subscriptions/<sub-id>"
```

### Via Bicep (recommandé pour les initiatives)

Voir [scripts/bicep/tag-policy.bicep](../scripts/bicep/tag-policy.bicep) qui groupe plusieurs policies dans une initiative.

## Bonnes pratiques

1. **Démarrer en mode Audit** pour mesurer la non-conformité avant de bloquer.
2. Après 30j d'audit, mettre les nouvelles ressources en **Deny**.
3. Pour les ressources existantes non-conformes : créer une remediation task ou un workflow PR Bicep/Terraform.
4. Assigner les policies au niveau **Management Group** pour bénéficier de l'héritage.

## Liens utiles

- [Azure Policy — Overview](https://learn.microsoft.com/azure/governance/policy/overview)
- [Built-in policies samples](https://learn.microsoft.com/azure/governance/policy/samples/)
- [Policy definition structure](https://learn.microsoft.com/azure/governance/policy/concepts/definition-structure)
