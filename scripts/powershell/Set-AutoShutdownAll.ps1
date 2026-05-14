<#
.SYNOPSIS
    Active l'auto-shutdown sur toutes les VMs DEV/TEST en masse.

.DESCRIPTION
    Filtre les VMs par tag Environment (dev/test/preprod) ou par RG, puis crée
    une schedule d'auto-shutdown via le provider Microsoft.DevTestLab/schedules.

.PARAMETER ShutdownTime
    Heure de shutdown au format HHMM (par défaut 1900 = 19h).

.PARAMETER TimeZone
    Fuseau horaire .NET (par défaut "Romance Standard Time" = Paris).

.PARAMETER NotificationEmail
    Email de notification 30 min avant shutdown.

.PARAMETER TagKey / TagValue
    Filtre par tag (par défaut Environment=dev).

.EXAMPLE
    ./Set-AutoShutdownAll.ps1 -WhatIf
    ./Set-AutoShutdownAll.ps1 -NotificationEmail "dev@example.com"
    ./Set-AutoShutdownAll.ps1 -TagKey Environment -TagValue test -ShutdownTime 2000
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string] $TagKey = 'Environment',
    [string[]] $TagValue = @('dev','test','preprod','qa','staging'),
    [string] $ShutdownTime = '1900',
    [string] $TimeZone = 'Romance Standard Time',
    [string] $NotificationEmail
)

$context = Get-AzContext
if (-not $context) { throw "Run Connect-AzAccount first." }

Write-Host "Searching VMs with tag $TagKey in ($($TagValue -join ', '))" -ForegroundColor Cyan

$allVMs = Get-AzVM -Status | Where-Object {
    $env = $_.Tags[$TagKey]
    $env -and ($TagValue -contains $env.ToLower())
}

if (-not $allVMs) {
    Write-Host "No matching VMs." -ForegroundColor Yellow
    return
}

Write-Host "Found $($allVMs.Count) VM(s)" -ForegroundColor Green

foreach ($vm in $allVMs) {
    $rgName = $vm.ResourceGroupName
    $vmName = $vm.Name
    $scheduleName = "shutdown-computevm-$vmName"
    $resourceId = $vm.Id

    Write-Host "→ $rgName/$vmName"

    $scheduleProperties = @{
        status = "Enabled"
        taskType = "ComputeVmShutdownTask"
        dailyRecurrence = @{ time = $ShutdownTime }
        timeZoneId = $TimeZone
        targetResourceId = $resourceId
    }

    if ($NotificationEmail) {
        $scheduleProperties.notificationSettings = @{
            status = "Enabled"
            timeInMinutes = 30
            emailRecipient = $NotificationEmail
        }
    }

    if ($PSCmdlet.ShouldProcess("$rgName/$vmName", "Set auto-shutdown $ShutdownTime $TimeZone")) {
        try {
            New-AzResource `
                -Location $vm.Location `
                -ResourceId "/subscriptions/$($context.Subscription.Id)/resourceGroups/$rgName/providers/Microsoft.DevTestLab/schedules/$scheduleName" `
                -Properties $scheduleProperties `
                -ApiVersion "2018-09-15" `
                -Force | Out-Null
            Write-Host "  Configured" -ForegroundColor Green
        } catch {
            Write-Warning "  Failed: $_"
        }
    }
}

Write-Host ""
Write-Host "Done." -ForegroundColor Cyan
