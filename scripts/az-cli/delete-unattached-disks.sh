#!/usr/bin/env bash
# =============================================================================
# delete-unattached-disks.sh
# Détecte et supprime les disques managés non attachés.
# Snapshot AVANT suppression par sécurité (configurable).
#
# Quick Win #4 — Chasse aux ressources orphelines
#
# Usage:
#   ./delete-unattached-disks.sh --dry-run
#   ./delete-unattached-disks.sh --min-age-days 30 --confirm
#   ./delete-unattached-disks.sh --resource-group rg-legacy --no-snapshot --confirm
# =============================================================================

set -euo pipefail

DRY_RUN="true"
CONFIRMED="false"
MIN_AGE_DAYS=0
SNAPSHOT_RG="rg-snapshots-archive"
TAKE_SNAPSHOT="true"
TARGET_RG=""

usage() {
  cat <<'EOF'
Usage: delete-unattached-disks.sh [options]

Options:
  --resource-group RG    Limiter la suppression à ce RG (sinon tout le tenant)
  --min-age-days N       Minimum d'âge des disques en jours (défaut 0)
  --snapshot-rg RG       Resource Group pour archiver les snapshots (défaut rg-snapshots-archive)
  --no-snapshot          Ne PAS prendre de snapshot avant suppression (dangereux)
  --confirm              Confirme la suppression (sinon dry-run uniquement)
  --dry-run              Mode simulation (défaut)
  -h, --help

ATTENTION : sans --confirm, le script affiche uniquement ce qu'il ferait.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --resource-group) TARGET_RG="$2"; shift 2 ;;
    --min-age-days)   MIN_AGE_DAYS="$2"; shift 2 ;;
    --snapshot-rg)    SNAPSHOT_RG="$2"; shift 2 ;;
    --no-snapshot)    TAKE_SNAPSHOT="false"; shift ;;
    --confirm)        CONFIRMED="true"; DRY_RUN="false"; shift ;;
    --dry-run)        DRY_RUN="true"; CONFIRMED="false"; shift ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

echo "=== Detecting unattached managed disks ==="
echo "Min age (days): $MIN_AGE_DAYS"
echo "Take snapshot:  $TAKE_SNAPSHOT"
echo "Mode:           $(if [[ "$DRY_RUN" == "true" ]]; then echo "DRY-RUN"; else echo "REAL DELETE"; fi)"
echo

KQL_QUERY=$(cat <<EOF
Resources
| where type =~ 'microsoft.compute/disks'
| where managedBy == ''
| extend ageDays = datetime_diff('day', now(), todatetime(properties.timeCreated))
| where ageDays >= $MIN_AGE_DAYS
$(if [[ -n "$TARGET_RG" ]]; then echo "| where resourceGroup =~ '$TARGET_RG'"; fi)
| project id, name, resourceGroup, location, sizeGB = toint(properties.diskSizeGB), sku = tostring(sku.name), ageDays, subscriptionId
EOF
)

DISKS_JSON=$(az graph query -q "$KQL_QUERY" --query "data" -o json)
COUNT=$(echo "$DISKS_JSON" | jq 'length')

if [[ "$COUNT" -eq 0 ]]; then
  echo "No matching unattached disks. All clean."
  exit 0
fi

echo "Found $COUNT unattached disk(s)."
echo "$DISKS_JSON" | jq -r '.[] | "  → \(.resourceGroup)/\(.name) (\(.sizeGB) GB, \(.sku), \(.ageDays)d old)"'
echo

if [[ "$DRY_RUN" == "true" ]]; then
  echo "DRY RUN mode — no changes made. Use --confirm to actually delete."
  exit 0
fi

# Snapshot RG creation if needed
if [[ "$TAKE_SNAPSHOT" == "true" ]]; then
  if ! az group show -n "$SNAPSHOT_RG" &>/dev/null; then
    echo "Creating snapshot archive RG: $SNAPSHOT_RG"
    LOCATION=$(echo "$DISKS_JSON" | jq -r '.[0].location')
    az group create -n "$SNAPSHOT_RG" -l "$LOCATION" >/dev/null
  fi
fi

# Process each disk
echo "$DISKS_JSON" | jq -c '.[]' | while read -r disk; do
  DISK_ID=$(echo "$disk" | jq -r '.id')
  DISK_NAME=$(echo "$disk" | jq -r '.name')
  DISK_RG=$(echo "$disk" | jq -r '.resourceGroup')
  SUB=$(echo "$disk" | jq -r '.subscriptionId')

  az account set --subscription "$SUB"

  if [[ "$TAKE_SNAPSHOT" == "true" ]]; then
    SNAPSHOT_NAME="snap-pre-delete-${DISK_NAME}-$(date +%Y%m%d)"
    echo "  📸 Snapshot: $SNAPSHOT_NAME"
    az snapshot create -g "$SNAPSHOT_RG" --source "$DISK_ID" \
      --name "$SNAPSHOT_NAME" --sku Standard_LRS >/dev/null
  fi

  echo "  ❌ Deleting: $DISK_RG/$DISK_NAME"
  az disk delete --ids "$DISK_ID" --yes --no-wait
done

echo
echo "Done. ${COUNT} disk(s) deleted."
if [[ "$TAKE_SNAPSHOT" == "true" ]]; then
  echo "Snapshots stored in: $SNAPSHOT_RG"
fi
