#!/usr/bin/env bash
# =============================================================================
# apply-lifecycle-policy.sh
# Applique une lifecycle policy "logs" type Hot → Cool → Cold → Archive → Delete.
#
# Quick Win #5 — Tiering du stockage Blob
#
# Usage:
#   ./apply-lifecycle-policy.sh --account mystorageaccount --resource-group rg-storage
#   ./apply-lifecycle-policy.sh --account mystorageaccount --resource-group rg-storage \
#                               --policy ./lifecycle-policy-logs.json
# =============================================================================

set -euo pipefail

ACCOUNT=""
RG=""
POLICY_FILE="$(dirname "$0")/lifecycle-policy-logs.json"

usage() {
  cat <<EOF
Usage: apply-lifecycle-policy.sh --account NAME --resource-group RG [--policy FILE]

Options:
  --account NAME         Storage account name
  --resource-group RG    Resource group containing the storage account
  --policy FILE          Path to lifecycle policy JSON (default: lifecycle-policy-logs.json)
  -h, --help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --account)        ACCOUNT="$2"; shift 2 ;;
    --resource-group) RG="$2"; shift 2 ;;
    --policy)         POLICY_FILE="$2"; shift 2 ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown: $1"; usage; exit 1 ;;
  esac
done

[[ -z "$ACCOUNT" || -z "$RG" ]] && { usage; exit 1; }
[[ ! -f "$POLICY_FILE" ]] && { echo "Policy file not found: $POLICY_FILE"; exit 1; }

echo "Applying lifecycle policy to: $RG/$ACCOUNT"
echo "Policy source: $POLICY_FILE"

az storage account management-policy create \
  --account-name "$ACCOUNT" \
  --resource-group "$RG" \
  --policy "@$POLICY_FILE" \
  --output table

echo
echo "Done. Verify in portal → Storage account → Lifecycle management."
echo "TIP: pour basculer en Smart Tier, voir docs/05-storage-tiering.md"
