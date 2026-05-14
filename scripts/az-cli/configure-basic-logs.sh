#!/usr/bin/env bash
# =============================================================================
# configure-basic-logs.sh
# Convertit des tables Log Analytics en plan "Basic" (~-80% vs Analytics).
#
# Quick Win #11 — Coûts cachés Log Analytics
#
# Usage:
#   ./configure-basic-logs.sh --workspace law-prod --resource-group rg-monitor \
#                             --tables ContainerLogV2,AppTraces
# =============================================================================

set -euo pipefail

RG="" ; WORKSPACE="" ; TABLES="" ; DRY="false"

usage() {
  cat <<'EOF'
Usage: configure-basic-logs.sh --workspace NAME --resource-group RG --tables CSV

Options:
  --workspace NAME      Log Analytics workspace name
  --resource-group RG   Workspace RG
  --tables CSV          Comma-separated list of tables to convert to Basic logs
  --dry-run
  -h, --help

ATTENTION : Basic Logs réduisent l'ingestion mais facturent les requêtes (~0.005 EUR/Go scanné).
Idéal pour les tables consultées ponctuellement.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace)      WORKSPACE="$2"; shift 2 ;;
    --resource-group) RG="$2"; shift 2 ;;
    --tables)         TABLES="$2"; shift 2 ;;
    --dry-run)        DRY="true"; shift ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown: $1"; usage; exit 1 ;;
  esac
done

[[ -z "$RG" || -z "$WORKSPACE" || -z "$TABLES" ]] && { usage; exit 1; }

IFS=',' read -ra TABLE_ARR <<< "$TABLES"

for TBL in "${TABLE_ARR[@]}"; do
  echo "→ $TBL"
  if [[ "$DRY" == "true" ]]; then
    echo "  (dry-run)"
    continue
  fi
  az monitor log-analytics workspace table update \
    --resource-group "$RG" \
    --workspace-name "$WORKSPACE" \
    --name "$TBL" \
    --plan Basic
done

echo
echo "Done. ${#TABLE_ARR[@]} table(s) updated to Basic plan."
echo "TIP: pour les logs d'audit pure, considérer le plan 'Auxiliary' (-95% vs Analytics)."
