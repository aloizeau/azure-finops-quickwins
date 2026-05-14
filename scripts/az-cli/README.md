# Scripts Azure CLI

Scripts Bash + Azure CLI pour automatiser les quick wins.

## Pré-requis

```bash
az --version             # Azure CLI 2.50+
az login
az account set --subscription "<sub-id>"
```

## Conventions

- Tous les scripts supportent `--help` et `--dry-run` quand applicable.
- Compatible Linux / macOS / WSL.
- Encodage UTF-8, LF (pas CRLF).
- `set -euo pipefail` pour une exécution sécurisée.

## Scripts disponibles

| Script | Quick Win | Description |
|---|---|---|
| [enable-auto-shutdown-vms.sh](enable-auto-shutdown-vms.sh) | #2 | Active l'auto-shutdown sur les VMs taguées `Environment=dev` |
| [list-spot-eligible-vms.sh](list-spot-eligible-vms.sh) | #3 | Identifie les workloads candidats à Spot |
| [delete-unattached-disks.sh](delete-unattached-disks.sh) | #4 | Supprime les disques orphelins (snapshot avant) |
| [apply-lifecycle-policy.sh](apply-lifecycle-policy.sh) | #5 | Applique une lifecycle policy à un Storage Account |
| [enable-hybrid-benefit-windows.sh](enable-hybrid-benefit-windows.sh) | #8 | Active AHB sur les VMs Windows |
| [set-budget.sh](set-budget.sh) | #9 | Crée un budget mensuel avec alertes |
| [migrate-sql-to-serverless.sh](migrate-sql-to-serverless.sh) | #10 | Migre une SQL Database vers Serverless |
| [configure-basic-logs.sh](configure-basic-logs.sh) | #11 | Convertit des tables Log Analytics en Basic Logs |

## Exemple d'usage en pipeline CI/CD

```yaml
# .github/workflows/finops-audit.yml
- name: Login to Azure
  uses: azure/login@v2
  with:
    creds: ${{ secrets.AZURE_CREDENTIALS }}

- name: Find orphan disks
  run: |
    az graph query -q "$(cat kql/orphan-resources/unattached-disks.kql)" \
      --query "data" -o json > orphan-disks.json

- name: Open issue if drift
  if: ${{ steps.find.outputs.count > 0 }}
  uses: peter-evans/create-issue-from-file@v5
  with:
    title: "FinOps — orphan disks detected"
    content-filepath: orphan-disks.json
```
