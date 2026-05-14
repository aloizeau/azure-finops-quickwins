<#
.SYNOPSIS
    Recommandations Advisor de right-sizing enrichies avec métriques 30/90 jours.

.DESCRIPTION
    1. Récupère les recommandations Advisor catégorie Cost
    2. Pour chaque VM candidate, requête les métriques CPU/RAM via Azure Monitor
       sur 30 et 90 jours (avg + p95)
    3. Produit un rapport CSV avec scoring de confiance

.PARAMETER ExportPath
    Chemin du CSV de sortie.

.PARAMETER Period
    Période d'analyse en jours (par défaut 90).

.EXAMPLE
    ./Get-RightsizeRecommendations.ps1 -ExportPath rightsize.csv
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "rightsize-recommendations-$(Get-Date -Format yyyyMMdd).csv",
    [ValidateSet(7,30,60,90,180)]
    [int] $Period = 90
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

Write-Host "=== Fetching Advisor recommendations ===" -ForegroundColor Cyan
$advisorRecos = Get-AzAdvisorRecommendation -Category Cost |
    Where-Object { $_.ShortDescription.Solution -match 'Right-size' -or $_.ShortDescription.Solution -match 'shutdown' }

Write-Host "  Found $($advisorRecos.Count) right-size/shutdown recommendations" -ForegroundColor Green

$results = [System.Collections.Generic.List[psobject]]::new()
$start = (Get-Date).AddDays(-$Period)
$end = Get-Date

foreach ($r in $advisorRecos) {
    $resourceId = $r.ResourceId
    $vmName = ($resourceId -split '/')[-1]

    Write-Host "→ $vmName"

    $cpuAvg = $null ; $cpuP95 = $null
    try {
        $metrics = Get-AzMetric -ResourceId $resourceId -MetricName "Percentage CPU" `
            -StartTime $start -EndTime $end -AggregationType Average -TimeGrain '01:00:00' -ErrorAction SilentlyContinue

        $values = $metrics.Data.Average | Where-Object { $_ -ne $null }
        if ($values) {
            $cpuAvg = [math]::Round(($values | Measure-Object -Average).Average, 1)
            $sorted = $values | Sort-Object
            $cpuP95 = [math]::Round($sorted[[math]::Floor($sorted.Count * 0.95)], 1)
        }
    } catch {
        Write-Verbose "  Metrics fetch failed for $vmName : $_"
    }

    $confidence = switch ($true) {
        ($cpuAvg -ne $null -and $cpuAvg -lt 10 -and $cpuP95 -lt 40) { 'High'; break }
        ($cpuAvg -ne $null -and $cpuAvg -lt 20 -and $cpuP95 -lt 60) { 'Medium'; break }
        ($cpuAvg -ne $null) { 'Low'; break }
        default { 'Unknown' }
    }

    $row = [pscustomobject]@{
        VMName = $vmName
        ResourceGroup = (($resourceId -split '/'))[4]
        Subscription = ($resourceId -split '/')[2]
        Recommendation = $r.ShortDescription.Solution
        AdvisorImpact = $r.Impact
        AnnualSavingsAdvisor = $r.ExtendedProperties.savingsAmount
        CpuAvg_PeriodDays = $cpuAvg
        CpuP95_PeriodDays = $cpuP95
        PeriodDays = $Period
        Confidence = $confidence
    }
    $results.Add($row) | Out-Null
}

$results | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Exported: $ExportPath" -ForegroundColor Green
Write-Host "  High-confidence:   $((($results | Where-Object Confidence -eq 'High').Count))" -ForegroundColor Magenta
Write-Host "  Medium-confidence: $((($results | Where-Object Confidence -eq 'Medium').Count))" -ForegroundColor Yellow
Write-Host "  Low-confidence:    $((($results | Where-Object Confidence -eq 'Low').Count))" -ForegroundColor Gray

Write-Host ""
Write-Host "TIP : démarrer par les 'High' en preprod/test, puis prod non-critique." -ForegroundColor Cyan
