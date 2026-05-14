<#
.SYNOPSIS
    Détecte les anomalies de coût (pics > 50 % vs moyenne 30j).

.DESCRIPTION
    Utilise la Cost Management API pour récupérer les coûts par ressource sur 60 jours,
    calcule la moyenne mobile 30j et identifie les jours où le coût quotidien dépasse 1.5x.
    Idéal pour détecter une fuite avant la facture mensuelle.

.EXAMPLE
    ./Get-CostAnomalies.ps1 -SubscriptionId <sub> -ThresholdRatio 1.5
#>

[CmdletBinding()]
param(
    [string] $SubscriptionId = (Get-AzContext).Subscription.Id,
    [int] $LookbackDays = 60,
    [double] $ThresholdRatio = 1.5,
    [string] $ExportPath = "cost-anomalies-$(Get-Date -Format yyyyMMdd).csv"
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

Set-AzContext -Subscription $SubscriptionId | Out-Null

$end = Get-Date
$start = $end.AddDays(-$LookbackDays)

Write-Host "Querying Cost Management ($LookbackDays days)..." -ForegroundColor Cyan

# Use Cost Management REST API for daily granularity
$body = @{
    type = "ActualCost"
    timeframe = "Custom"
    timePeriod = @{
        from = $start.ToString("yyyy-MM-dd")
        to = $end.ToString("yyyy-MM-dd")
    }
    dataset = @{
        granularity = "Daily"
        aggregation = @{
            totalCost = @{ name = "Cost"; function = "Sum" }
        }
        grouping = @(
            @{ type = "Dimension"; name = "ResourceId" }
        )
    }
} | ConvertTo-Json -Depth 10

$uri = "https://management.azure.com/subscriptions/$SubscriptionId/providers/Microsoft.CostManagement/query?api-version=2023-08-01"
$response = Invoke-AzRestMethod -Uri $uri -Method Post -Payload $body
$data = ($response.Content | ConvertFrom-Json).properties

if (-not $data.rows) { Write-Host "No data."; return }

# Pivot to per-resource time series
$series = @{}
foreach ($row in $data.rows) {
    $cost = [double]$row[0]
    $date = [datetime]::ParseExact($row[1].ToString(), 'yyyyMMdd', $null)
    $resourceId = $row[2]
    if (-not $series.ContainsKey($resourceId)) { $series[$resourceId] = @{} }
    $series[$resourceId][$date] = $cost
}

$anomalies = [System.Collections.Generic.List[psobject]]::new()
$cutoff = $end.AddDays(-30)

foreach ($resourceId in $series.Keys) {
    $points = $series[$resourceId].GetEnumerator() | Sort-Object Key

    $window30 = $points | Where-Object { $_.Key -lt $cutoff -and $_.Key -gt $cutoff.AddDays(-30) }
    if ($window30.Count -lt 7) { continue }    # not enough history
    $avg = ($window30 | Measure-Object -Property Value -Average).Average

    $recent = $points | Where-Object { $_.Key -ge $cutoff }
    foreach ($p in $recent) {
        if ($avg -gt 0 -and ($p.Value / $avg) -gt $ThresholdRatio -and $p.Value -gt 1) {
            $anomalies.Add([pscustomobject]@{
                Date = $p.Key.ToString('yyyy-MM-dd')
                ResourceId = $resourceId
                DailyCost = [math]::Round($p.Value, 2)
                Avg30dPrior = [math]::Round($avg, 2)
                Ratio = [math]::Round($p.Value / $avg, 2)
            }) | Out-Null
        }
    }
}

$anomalies | Sort-Object Ratio -Descending | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Detected $($anomalies.Count) cost anomalies" -ForegroundColor Green
Write-Host "Exported: $ExportPath" -ForegroundColor Green
