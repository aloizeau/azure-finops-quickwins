<#
.SYNOPSIS
    Identifie les Storage Accounts SANS Lifecycle Management policy.

.DESCRIPTION
    Pour chaque Storage Account StorageV2/BlobStorage, vérifie si une management
    policy existe. Exclut les SAs en Cool/Cold (déjà optimisés).

.EXAMPLE
    ./Get-StorageAccountsWithoutLifecycle.ps1 -ExportPath sa-without-lifecycle.csv
#>

[CmdletBinding()]
param(
    [string] $ExportPath = "storage-without-lifecycle-$(Get-Date -Format yyyyMMdd).csv"
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

$storageAccounts = Get-AzStorageAccount | Where-Object {
    $_.Kind -in 'StorageV2','BlobStorage' -and $_.AccessTier -eq 'Hot'
}

Write-Host "Auditing $($storageAccounts.Count) Hot-tier Storage Accounts..." -ForegroundColor Cyan

$results = foreach ($sa in $storageAccounts) {
    $policy = Get-AzStorageAccountManagementPolicy -ResourceGroupName $sa.ResourceGroupName `
        -StorageAccountName $sa.StorageAccountName -ErrorAction SilentlyContinue

    [pscustomobject]@{
        Name = $sa.StorageAccountName
        ResourceGroup = $sa.ResourceGroupName
        Location = $sa.Location
        Kind = $sa.Kind
        SkuName = $sa.Sku.Name
        AccessTier = $sa.AccessTier
        HasLifecyclePolicy = ($null -ne $policy)
        RuleCount = if ($policy) { $policy.Rules.Count } else { 0 }
        Subscription = (Get-AzContext).Subscription.Name
    }
}

$results | Where-Object { -not $_.HasLifecyclePolicy } |
    Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

$missing = ($results | Where-Object { -not $_.HasLifecyclePolicy }).Count
Write-Host ""
Write-Host "Storage accounts without lifecycle policy: $missing / $($results.Count)" -ForegroundColor Yellow
Write-Host "Exported: $ExportPath" -ForegroundColor Green
