#!/usr/bin/env bash
# =============================================================================
# list-spot-eligible-vms.sh
# Identifie les VMs candidates au mode Spot.
#
# Quick Win #3 — Spot Virtual Machines
#
# Heuristique : VMs taguées Environment=dev/test/preprod ou workload=batch/ci.
# =============================================================================

set -euo pipefail

az graph query -q "
Resources
| where type =~ 'microsoft.compute/virtualmachines'
| extend env = tolower(tostring(tags.Environment))
| extend wl = tolower(tostring(tags.Workload))
| extend powerState = tostring(properties.extended.instanceView.powerState.displayStatus)
| extend priority = tostring(properties.priority)
| where priority != 'Spot'
| where env in ('dev','test','preprod','sandbox') or wl in ('batch','ci','etl','rendering','hpc')
| project name, resourceGroup, location, vmSize=tostring(properties.hardwareProfile.vmSize), env, wl, powerState, subscriptionId
" -o table
