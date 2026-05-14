<#
.SYNOPSIS
    Migre des disques Premium vers Standard SSD pour les workloads non-critiques.

.DESCRIPTION
    Identifie les disques Premium taggés Environment=dev/test/preprod
    et propose leur migration vers StandardSSD_LRS.
    NÉCESSITE arrêt VM pour les disques OS, optionnel pour les disques data.

.PARAMETER TagKey / TagValues
    Filtre les VMs cibles.

.PARAMETER IncludeDataDisks / IncludeOsDisks
    Activer le scope.

.PARAMETER DryRun
    Mode simulation (par défaut).

.EXAMPLE
    ./Convert-PremiumToStandardSSD.ps1 -TagValues dev,test
    ./Convert-PremiumToStandardSSD.ps1 -Confirm
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
    [string] $TagKey = 'Environment',
    [string[]] $TagValues = @('dev','test','preprod'),
    [switch] $IncludeOsDisks,
    [switch] $IncludeDataDisks = $true,
    [string] $TargetSku = 'StandardSSD_LRS'
)

if (-not (Get-AzContext)) { throw "Run Connect-AzAccount first." }

$disks = Get-AzDisk | Where-Object {
    $_.Sku.Tier -eq 'Premium' -and
    ($null -ne $_.ManagedBy)
}

$candidates = foreach ($disk in $disks) {
    $vm = Get-AzVM -ResourceId $disk.ManagedBy -ErrorAction SilentlyContinue
    if (-not $vm) { continue }

    $env = $vm.Tags[$TagKey]
    if (-not $env -or $TagValues -notcontains $env.ToLower()) { continue }

    $isOsDisk = ($vm.StorageProfile.OsDisk.ManagedDisk.Id -eq $disk.Id)
    if ($isOsDisk -and -not $IncludeOsDisks) { continue }
    if (-not $isOsDisk -and -not $IncludeDataDisks) { continue }

    [pscustomobject]@{
        VMName = $vm.Name
        DiskName = $disk.Name
        ResourceGroup = $disk.ResourceGroupName
        CurrentSku = $disk.Sku.Name
        TargetSku = $TargetSku
        SizeGB = $disk.DiskSizeGB
        IsOsDisk = $isOsDisk
        Environment = $env
        Disk = $disk
        VM = $vm
    }
}

Write-Host "Found $($candidates.Count) candidate disk(s)" -ForegroundColor Green
$candidates | Format-Table VMName, DiskName, CurrentSku, SizeGB, IsOsDisk, Environment | Out-Host

foreach ($c in $candidates) {
    $msg = "$($c.ResourceGroup)/$($c.DiskName) ($($c.CurrentSku) → $($c.TargetSku))"

    if ($PSCmdlet.ShouldProcess($msg, "Convert disk SKU")) {

        if ($c.IsOsDisk) {
            Write-Host "  Stopping VM (OS disk migration requires deallocation)" -ForegroundColor Yellow
            Stop-AzVM -Name $c.VM.Name -ResourceGroupName $c.VM.ResourceGroupName -Force | Out-Null
        }

        $diskUpdate = New-AzDiskUpdateConfig -SkuName $c.TargetSku
        Update-AzDisk -ResourceGroupName $c.ResourceGroup -DiskName $c.DiskName -DiskUpdate $diskUpdate | Out-Null
        Write-Host "  ✓ Converted" -ForegroundColor Green

        if ($c.IsOsDisk) {
            Write-Host "  Starting VM" -ForegroundColor Yellow
            Start-AzVM -Name $c.VM.Name -ResourceGroupName $c.VM.ResourceGroupName | Out-Null
        }
    }
}
