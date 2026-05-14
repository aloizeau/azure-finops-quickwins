# Scripts PowerShell

Scripts PowerShell 7+ utilisant le module `Az` pour les audits et automatisations FinOps.

## Pré-requis

```powershell
# PowerShell 7+
$PSVersionTable.PSVersion

# Module Az
Install-Module Az -Scope CurrentUser
Connect-AzAccount
Set-AzContext -Subscription "<sub-id>"
```

## Conventions

- Compatible **PowerShell 7+** (cross-platform).
- Module **`Az`** officiel (pas AzureRM legacy).
- Tous les scripts supportent `-WhatIf` et `-Verbose`.
- Fonctions advanced (`[CmdletBinding(SupportsShouldProcess)]`).
- Aide via `Get-Help <script> -Full`.

## Scripts disponibles

| Script | Quick Win | Description |
|---|---|---|
| [Get-OrphanResources.ps1](Get-OrphanResources.ps1) | #4 | Inventaire complet des ressources orphelines (12 types) |
| [Set-AutoShutdownAll.ps1](Set-AutoShutdownAll.ps1) | #2 | Active auto-shutdown sur VMs DEV/TEST en masse |
| [Get-RightsizeRecommendations.ps1](Get-RightsizeRecommendations.ps1) | #1 | Recos Advisor enrichies avec métriques 30/90j |
| [Enable-AzureHybridBenefit.ps1](Enable-AzureHybridBenefit.ps1) | #8 | Active AHB en masse sur Windows + SQL |
| [Get-ReservationRecommendations.ps1](Get-ReservationRecommendations.ps1) | #7 | Export recommandations Reservations |
| [Get-CostAnomalies.ps1](Get-CostAnomalies.ps1) | All | Détecte les pics de coût > 50 % vs moyenne 30j |
| [Convert-PremiumToStandardSSD.ps1](Convert-PremiumToStandardSSD.ps1) | #6 | Migration disques Premium → Standard SSD |
| [Audit-DiagnosticSettings.ps1](Audit-DiagnosticSettings.ps1) | #11 | Audit des Diagnostic Settings (verbose à filtrer) |
| [Get-StorageAccountsWithoutLifecycle.ps1](Get-StorageAccountsWithoutLifecycle.ps1) | #5 | Storage Accounts sans Lifecycle Management policy |
| [Find-AppServicePlansToMutualize.ps1](Find-AppServicePlansToMutualize.ps1) | #10 | App Service Plans à fort potentiel de mutualisation |

## Exemple d'usage en pipeline

```yaml
# .github/workflows/monthly-finops-audit.yml
- name: Connect Az
  uses: azure/login@v2
  with:
    creds: ${{ secrets.AZURE_CREDENTIALS }}
    enable-AzPSSession: true

- name: Run orphan audit
  shell: pwsh
  run: |
    ./scripts/powershell/Get-OrphanResources.ps1 -ExportPath ./out/orphans.csv

- uses: actions/upload-artifact@v4
  with:
    name: finops-audit
    path: ./out/
```
