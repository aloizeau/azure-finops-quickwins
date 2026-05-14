#!/usr/bin/env bash
# =============================================================================
# enable-hybrid-benefit-windows.sh
# Active Azure Hybrid Benefit sur toutes les VMs Windows éligibles.
#
# Quick Win #8 — Azure Hybrid Benefit
#
# Pré-requis : licences Software Assurance Windows Server valides.
#
# Usage:
#   ./enable-hybrid-benefit-windows.sh --dry-run
#   ./enable-hybrid-benefit-windows.sh --confirm
#   ./enable-hybrid-benefit-windows.sh --resource-group rg-prod --confirm
# =============================================================================

set -euo pipefail

DRY_RUN="true"
TARGET_RG=""

usage() {
  cat <<'EOF'
Usage: enable-hybrid-benefit-windows.sh [options]

Options:
  --resource-group RG    Limiter à ce RG
  --confirm              Active réellement (sinon dry-run)
  --dry-run              Simulation (défaut)
  -h, --help

ATTENTION : ne pas activer AHB sans valider l'éligibilité licence avec votre Licensing Manager !
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --resource-group) TARGET_RG="$2"; shift 2 ;;
    --confirm)        DRY_RUN="false"; shift ;;
    --dry-run)        DRY_RUN="true"; shift ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

QUERY_FILTER="?storageProfile.osDisk.osType=='Windows' && (licenseType==null || licenseType=='None')"
if [[ -n "$TARGET_RG" ]]; then
  VMS=$(az vm list -g "$TARGET_RG" --query "[$QUERY_FILTER].{name:name, rg:resourceGroup, id:id}" -o tsv)
else
  VMS=$(az vm list --query "[$QUERY_FILTER].{name:name, rg:resourceGroup, id:id}" -o tsv)
fi

if [[ -z "$VMS" ]]; then
  echo "No Windows VMs without AHB found."
  exit 0
fi

COUNT=$(echo "$VMS" | wc -l)
echo "Found ${COUNT} Windows VM(s) without AHB enabled."
echo

if [[ "$DRY_RUN" == "true" ]]; then
  echo "DRY RUN — VMs that would be updated:"
  echo "$VMS" | awk -F'\t' '{printf "  → %s/%s\n", $2, $1}'
  echo
  echo "Run with --confirm to apply."
  exit 0
fi

echo "Enabling Azure Hybrid Benefit (Windows_Server)..."
while IFS=$'\t' read -r VM_NAME VM_RG VM_ID; do
  echo "  → $VM_RG/$VM_NAME"
  az vm update -g "$VM_RG" -n "$VM_NAME" \
    --license-type Windows_Server >/dev/null
done <<< "$VMS"

echo
echo "Done. ${COUNT} VM(s) updated."
echo "TIP: verify in portal → VM → Configuration → Licensing"
