<#
.SYNOPSIS
    Inventaire complet des ressources orphelines Azure.

.DESCRIPTION
    Exécute toutes les requêtes KQL du dossier kql/orphan-resources/ via Azure
    Resource Graph et exporte les résultats consolidés en CSV/JSON.

    Couvre 12 types de ressources orphelines :
      - Disques managés non rattachés
      - Public IPs non utilisées
      - NICs orphelines
      - Snapshots > 90j
      - App Service Plans vides
      - Load Balancers sans backend
      - Capacity Reservation Groups inutilisés (LE PLUS COÛTEUX)
      - NSGs, Route Tables, Application Gateways, Private Endpoints

.PARAMETER ExportPath
    Chemin du fichier CSV de sortie. Si .json, export JSON.

.PARAMETER Subscriptions
    Liste de subscription IDs (par défaut : tout le tenant accessible).

.PARAMETER KqlFolder
    Chemin du dossier contenant les KQL (par défaut : ../kql/orphan-resources).

.EXAMPLE
    ./Get-OrphanResources.ps1 -ExportPath orphans.csv

.EXAMPLE
    ./Get-OrphanResources.ps1 -ExportPath orphans.json -Subscriptions "sub-1","sub-2"
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "orphan-resources-$(Get-Date -Format yyyyMMdd).csv",
    [string[]] $Subscriptions,
    [string] $KqlFolder = (Join-Path $PSScriptRoot "..\..\kql\orphan-resources")
)

# Pre-flight
if (-not (Get-Module -ListAvailable Az.ResourceGraph)) {
    throw "Module Az.ResourceGraph required. Install with: Install-Module Az.ResourceGraph"
}

if (-not (Test-Path $KqlFolder)) {
    throw "KQL folder not found: $KqlFolder"
}

$context = Get-AzContext
if (-not $context) {
    throw "Not connected. Run Connect-AzAccount first."
}

Write-Host "=== Azure Orphan Resources Audit ===" -ForegroundColor Cyan
Write-Host "Tenant: $($context.Tenant.Id)"
Write-Host "Output: $ExportPath"
Write-Host ""

$allResults = [System.Collections.Generic.List[psobject]]::new()

Get-ChildItem -Path $KqlFolder -Filter "*.kql" | ForEach-Object {
    $category = $_.BaseName
    $query = Get-Content -Raw $_.FullName

    Write-Host "→ Querying: $category" -ForegroundColor Yellow

    $params = @{ Query = $query; First = 1000 }
    if ($Subscriptions) { $params.Subscription = $Subscriptions }

    try {
        $results = Search-AzGraph @params

        if ($results.Count -gt 0) {
            Write-Host "  Found $($results.Count) resource(s)"
            $results | ForEach-Object {
                # Add a "category" column for the consolidated CSV
                $row = [ordered]@{ Category = $category }
                foreach ($prop in $_.PSObject.Properties) { $row[$prop.Name] = $prop.Value }
                $allResults.Add([pscustomobject]$row) | Out-Null
            }
        } else {
            Write-Host "  No matches"
        }
    } catch {
        Write-Warning "  Query failed: $_"
    }
}

Write-Host ""
Write-Host "Total: $($allResults.Count) orphan resources detected" -ForegroundColor Green

if ($ExportPath -match '\.json$') {
    $allResults | ConvertTo-Json -Depth 10 | Set-Content -Path $ExportPath -Encoding UTF8
} else {
    $allResults | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8
}

Write-Host "Exported: $ExportPath" -ForegroundColor Green

# Cost summary if available
$totalCost = ($allResults |
    Where-Object { $_.costEstimateMonthlyEUR -is [double] -or $_.costEstimateMonthlyEUR -is [int] } |
    Measure-Object -Property costEstimateMonthlyEUR -Sum).Sum

if ($totalCost) {
    Write-Host ""
    Write-Host "Estimated monthly waste: $([math]::Round($totalCost, 2)) EUR" -ForegroundColor Magenta
    Write-Host "  → Annual: $([math]::Round($totalCost * 12, 2)) EUR" -ForegroundColor Magenta
}
