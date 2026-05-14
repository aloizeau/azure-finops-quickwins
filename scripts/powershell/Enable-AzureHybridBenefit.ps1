<#
.SYNOPSIS
    Active Azure Hybrid Benefit en masse sur les VMs Windows et SQL.

.DESCRIPTION
    1. Identifie les VMs Windows sans AHB
    2. Identifie les SQL Databases / Managed Instances sans AHB
    3. Active l'option en masse (avec -WhatIf disponible)

    Pré-requis : licences Software Assurance Windows Server / SQL Server valides.
    ⚠ Validation licensing OBLIGATOIRE avant exécution réelle.

.PARAMETER Scope
    'VM' | 'SQL' | 'All' (par défaut)

.PARAMETER ResourceGroupName
    Limiter à un RG spécifique.

.EXAMPLE
    ./Enable-AzureHybridBenefit.ps1 -WhatIf
    ./Enable-AzureHybridBenefit.ps1 -Scope VM -Confirm
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [ValidateSet('VM','SQL','All')]
    [string] $Scope = 'All',
    [string] $ResourceGroupName
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

if ($Scope -in 'VM','All') {
    Write-Host "=== Windows VMs without AHB ===" -ForegroundColor Cyan

    $vms = if ($ResourceGroupName) {
        Get-AzVM -ResourceGroupName $ResourceGroupName
    } else { Get-AzVM }

    $candidates = $vms | Where-Object {
        $_.StorageProfile.OsDisk.OsType -eq 'Windows' -and
        ($null -eq $_.LicenseType -or $_.LicenseType -eq '' -or $_.LicenseType -eq 'None')
    }

    Write-Host "  Found $($candidates.Count) candidate VM(s)" -ForegroundColor Green

    foreach ($vm in $candidates) {
        $msg = "$($vm.ResourceGroupName)/$($vm.Name)"
        if ($PSCmdlet.ShouldProcess($msg, "Set LicenseType=Windows_Server (AHB)")) {
            $vm.LicenseType = 'Windows_Server'
            Update-AzVM -VM $vm -ResourceGroupName $vm.ResourceGroupName | Out-Null
            Write-Host "  ✓ $msg" -ForegroundColor Green
        }
    }
}

if ($Scope -in 'SQL','All') {
    Write-Host ""
    Write-Host "=== SQL Databases without AHB ===" -ForegroundColor Cyan

    $servers = if ($ResourceGroupName) {
        Get-AzSqlServer -ResourceGroupName $ResourceGroupName
    } else { Get-AzSqlServer }

    foreach ($server in $servers) {
        $dbs = Get-AzSqlDatabase -ServerName $server.ServerName -ResourceGroupName $server.ResourceGroupName -ErrorAction SilentlyContinue
        $candidates = $dbs | Where-Object {
            $_.DatabaseName -ne 'master' -and $_.LicenseType -ne 'BasePrice'
        }

        foreach ($db in $candidates) {
            $msg = "$($db.ResourceGroupName)/$($db.ServerName)/$($db.DatabaseName)"
            if ($PSCmdlet.ShouldProcess($msg, "Set LicenseType=BasePrice (AHB)")) {
                Set-AzSqlDatabase -ResourceGroupName $db.ResourceGroupName `
                    -ServerName $db.ServerName -DatabaseName $db.DatabaseName `
                    -LicenseType BasePrice | Out-Null
                Write-Host "  ✓ $msg" -ForegroundColor Green
            }
        }
    }
}

Write-Host ""
Write-Host "Done. Verify changes via Azure Portal." -ForegroundColor Cyan
