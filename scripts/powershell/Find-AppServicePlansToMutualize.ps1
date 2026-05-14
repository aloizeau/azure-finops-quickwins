<#
.SYNOPSIS
    Identifie les App Service Plans à fort potentiel de mutualisation.

.DESCRIPTION
    Cherche les patterns :
    - Plans avec une seule app (sauf Free/Shared)
    - Plans dans le même RG/location avec le même OS et tier proche
    - Estimation d'économie en consolidant.

.EXAMPLE
    ./Find-AppServicePlansToMutualize.ps1
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "asp-mutualization-$(Get-Date -Format yyyyMMdd).csv"
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

$plans = Get-AzAppServicePlan

$lonelyPlans = $plans | Where-Object {
    $_.NumberOfSites -le 1 -and $_.Sku.Tier -notin 'Free','Shared'
}

Write-Host "$($lonelyPlans.Count) Plan(s) avec 1 ou 0 site (hors Free/Shared)" -ForegroundColor Yellow

# Group by (Location, IsLinux, Tier) — mutualization candidates
$groups = $plans | Group-Object {
    "$($_.Location)|$($_.Reserved)|$($_.Sku.Tier)"
}

$mutualizationOpps = foreach ($g in $groups | Where-Object { $_.Count -gt 1 }) {
    $key = $g.Name -split '\|'
    [pscustomobject]@{
        Location = $key[0]
        OS = if ([bool]::Parse($key[1])) { 'Linux' } else { 'Windows' }
        Tier = $key[2]
        PlanCount = $g.Count
        TotalApps = ($g.Group | Measure-Object -Property NumberOfSites -Sum).Sum
        AvgAppsPerPlan = [math]::Round(($g.Group | Measure-Object -Property NumberOfSites -Average).Average, 1)
        PlanNames = ($g.Group.Name) -join ', '
        Recommendation = if ($g.Count -gt 3) { 'High consolidation potential' } else { 'Consider merging' }
    }
}

$mutualizationOpps | Sort-Object PlanCount -Descending |
    Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Mutualization opportunities: $($mutualizationOpps.Count) cluster(s)" -ForegroundColor Green
Write-Host "Exported: $ExportPath" -ForegroundColor Green
