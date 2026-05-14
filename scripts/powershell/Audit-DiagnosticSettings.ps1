<#
.SYNOPSIS
    Audit des Diagnostic Settings du tenant — identifie les configurations verbose à filtrer.

.DESCRIPTION
    Pour chaque ressource avec Diagnostic Settings, liste les categories activées
    et flag celles connues pour être verbeuses (AzureDiagnostics * général,
    Activity logs sur Storage, AllMetrics sur tout).

.EXAMPLE
    ./Audit-DiagnosticSettings.ps1 -ExportPath diag-audit.csv
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "diagnostic-settings-audit-$(Get-Date -Format yyyyMMdd).csv"
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

# Tables connues comme verbeuses
$verboseCategories = @('AllMetrics','AzureDiagnostics','AppTraces','ContainerLog','PerfCounter','Heartbeat')

$results = [System.Collections.Generic.List[psobject]]::new()

Write-Host "Enumerating resources with diagnostic settings..." -ForegroundColor Cyan

# Resource Graph query to get all resources that have diagnostic settings
$query = @"
resources
| where type in~ (
    'microsoft.compute/virtualmachines',
    'microsoft.network/networksecuritygroups',
    'microsoft.network/applicationgateways',
    'microsoft.storage/storageaccounts',
    'microsoft.sql/servers/databases',
    'microsoft.keyvault/vaults',
    'microsoft.web/sites',
    'microsoft.containerservice/managedclusters'
)
| project id, name, type, resourceGroup, subscriptionId
"@

$resources = Search-AzGraph -Query $query -First 1000

Write-Host "Found $($resources.Count) resource(s) to inspect" -ForegroundColor Green

foreach ($r in $resources) {
    try {
        $settings = Get-AzDiagnosticSetting -ResourceId $r.id -ErrorAction SilentlyContinue
        if (-not $settings) { continue }

        foreach ($s in $settings) {
            $enabledCats = @()
            foreach ($log in ($s.Log | Where-Object { $_.Enabled })) {
                $enabledCats += $log.Category
            }
            foreach ($m in ($s.Metric | Where-Object { $_.Enabled })) {
                $enabledCats += "Metric:$($m.Category)"
            }

            $isVerbose = $enabledCats | Where-Object { $verboseCategories -contains $_ }

            $results.Add([pscustomobject]@{
                ResourceName = $r.name
                ResourceType = $r.type
                ResourceGroup = $r.resourceGroup
                SettingName = $s.Name
                Categories = ($enabledCats -join ', ')
                VerboseCategories = ($isVerbose -join ', ')
                IsVerbose = ($isVerbose.Count -gt 0)
                SubscriptionId = $r.subscriptionId
            }) | Out-Null
        }
    } catch {
        Write-Verbose "Failed for $($r.id): $_"
    }
}

$results | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

Write-Host ""
Write-Host "Total diagnostic settings: $($results.Count)" -ForegroundColor Green
Write-Host "Verbose settings (review!): $(($results | Where-Object IsVerbose).Count)" -ForegroundColor Yellow
Write-Host "Exported: $ExportPath" -ForegroundColor Green
