<#
.SYNOPSIS
    Export des recommandations Azure Reservations pour analyse FinOps.

.DESCRIPTION
    Récupère les recommandations Reservations via l'API Consumption :
      - Sur 7, 30, 60 jours
      - Pour terms 1Y et 3Y
      - Par scope (Single / Shared)
    Produit un rapport CSV pour aider à choisir un mix RI + Savings Plans.

.EXAMPLE
    ./Get-ReservationRecommendations.ps1 -ExportPath reservations.csv
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "reservation-recommendations-$(Get-Date -Format yyyyMMdd).csv",
    [ValidateSet('1Y','3Y','Both')]
    [string] $Term = 'Both',
    [ValidateSet('Single','Shared','Both')]
    [string] $Scope = 'Both'
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

Write-Host "=== Reservation recommendations ===" -ForegroundColor Cyan

$terms = if ($Term -eq 'Both') { @('P1Y','P3Y') } else { @("P$Term") }
$scopes = if ($Scope -eq 'Both') { @('Single','Shared') } else { @($Scope) }

$results = [System.Collections.Generic.List[psobject]]::new()

foreach ($t in $terms) {
    foreach ($s in $scopes) {
        Write-Host "→ Term=$t Scope=$s"
        try {
            $recos = Get-AzConsumptionReservationRecommendation -Scope $s -Term $t -ErrorAction SilentlyContinue
            foreach ($r in $recos) {
                $results.Add([pscustomobject]@{
                    Term = $t
                    Scope = $s
                    SkuName = $r.SkuName
                    Location = $r.Location
                    LookbackPeriod = $r.LookBackPeriod
                    Quantity = $r.RecommendedQuantity
                    NetSavingsCurrent = $r.NetSavings
                    CostWithNoReservedInstances = $r.CostWithNoReservedInstances
                    TotalCostWithReservedInstances = $r.TotalCostWithReservedInstances
                    SavingsPct = if ($r.CostWithNoReservedInstances -gt 0) {
                        [math]::Round(100 * $r.NetSavings / $r.CostWithNoReservedInstances, 1)
                    } else { 0 }
                }) | Out-Null
            }
        } catch {
            Write-Warning "  Failed: $_"
        }
    }
}

$results | Sort-Object NetSavingsCurrent -Descending |
    Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Total: $($results.Count) recommendations" -ForegroundColor Green
$totalSavings = ($results | Measure-Object -Property NetSavingsCurrent -Sum).Sum
Write-Host "Potential aggregated savings: $([math]::Round($totalSavings, 2))" -ForegroundColor Magenta
Write-Host "Exported: $ExportPath" -ForegroundColor Green
