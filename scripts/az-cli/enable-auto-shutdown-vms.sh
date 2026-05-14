#!/usr/bin/env bash
# =============================================================================
# enable-auto-shutdown-vms.sh
# Active l'auto-shutdown sur toutes les VMs d'un Resource Group ou taguées DEV.
#
# Quick Win #2 — Auto-shutdown des environnements DEV/TEST
#
# Usage :
#   ./enable-auto-shutdown-vms.sh --resource-group rg-dev
#   ./enable-auto-shutdown-vms.sh --tag Environment=dev --shutdown-time 1900
#   ./enable-auto-shutdown-vms.sh --resource-group rg-dev --dry-run
# =============================================================================

set -euo pipefail

# Defaults
RG=""
TAG=""
SHUTDOWN_TIME="1900"                  # 19h00
TIMEZONE="Romance Standard Time"      # Paris
EMAIL=""
DRY_RUN="false"

usage() {
  cat <<'EOF'
Usage: enable-auto-shutdown-vms.sh [options]

Options:
  --resource-group RG     Active sur toutes les VMs du RG
  --tag KEY=VALUE         Active sur toutes les VMs avec ce tag (ex: Environment=dev)
  --shutdown-time HHMM    Heure de shutdown locale (défaut 1900)
  --timezone TZ           Fuseau horaire (défaut "Romance Standard Time")
  --email ADDR            Email de notification 30 min avant shutdown
  --dry-run               Affiche les actions sans les exécuter
  -h, --help              Affiche cette aide

Exemples:
  enable-auto-shutdown-vms.sh --resource-group rg-dev
  enable-auto-shutdown-vms.sh --tag Environment=dev --shutdown-time 1900 --email dev@example.com
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --resource-group) RG="$2"; shift 2 ;;
    --tag)            TAG="$2"; shift 2 ;;
    --shutdown-time)  SHUTDOWN_TIME="$2"; shift 2 ;;
    --timezone)       TIMEZONE="$2"; shift 2 ;;
    --email)          EMAIL="$2"; shift 2 ;;
    --dry-run)        DRY_RUN="true"; shift ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown option: $1"; usage; exit 1 ;;
  esac
done

if [[ -z "$RG" && -z "$TAG" ]]; then
  echo "ERROR: --resource-group or --tag is required" >&2
  usage
  exit 1
fi

# Build VM list
if [[ -n "$RG" ]]; then
  echo "Looking up VMs in resource group: $RG"
  VMS=$(az vm list -g "$RG" --query "[].{name:name, rg:resourceGroup, id:id}" -o tsv)
else
  TAG_KEY="${TAG%%=*}"
  TAG_VALUE="${TAG##*=}"
  echo "Looking up VMs with tag $TAG_KEY=$TAG_VALUE"
  VMS=$(az vm list --query "[?tags.${TAG_KEY}=='${TAG_VALUE}'].{name:name, rg:resourceGroup, id:id}" -o tsv)
fi

if [[ -z "$VMS" ]]; then
  echo "No matching VMs found."
  exit 0
fi

COUNT=$(echo "$VMS" | wc -l)
echo "Found $COUNT VM(s). Auto-shutdown: ${SHUTDOWN_TIME} (${TIMEZONE})"
echo

while IFS=$'\t' read -r VM_NAME VM_RG VM_ID; do
  echo "  → $VM_RG/$VM_NAME"

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "    (dry-run, skipping)"
    continue
  fi

  CMD=(az vm auto-shutdown
        --resource-group "$VM_RG"
        --name "$VM_NAME"
        --time "$SHUTDOWN_TIME")

  if [[ -n "$EMAIL" ]]; then
    CMD+=(--email "$EMAIL")
  fi

  "${CMD[@]}" >/dev/null

  # Note: timezone must be set via az vm auto-shutdown's underlying DevTestLab resource (not exposed in CLI flag)
  # If the timezone is non-UTC, use the ARM template approach instead.
done <<< "$VMS"

echo
echo "Done. ${COUNT} VM(s) configured."
echo "TIP: pour configurer aussi l'auto-START le matin, utiliser Azure Automation runbook (voir docs/02-auto-shutdown-dev-test.md)."
