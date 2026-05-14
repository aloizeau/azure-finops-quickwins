#!/usr/bin/env bash
# =============================================================================
# migrate-sql-to-serverless.sh
# Migre une SQL Database Provisioned vers Serverless (auto-pause).
#
# Quick Win #10 — SQL Serverless
#
# Usage:
#   ./migrate-sql-to-serverless.sh --resource-group rg-sql --server sqlsrv-dev \
#                                  --database mydb --min-vcore 0.5 --max-vcore 2 \
#                                  --auto-pause-min 60
# =============================================================================

set -euo pipefail

RG="" ; SERVER="" ; DB="" ; MIN_VC="0.5" ; MAX_VC="2" ; PAUSE_MIN="60" ; DRY="false"

usage() {
  cat <<'EOF'
Usage: migrate-sql-to-serverless.sh [options]

Options:
  --resource-group RG    SQL Server RG
  --server NAME          Logical SQL Server name (without .database.windows.net)
  --database NAME        Database name
  --min-vcore N          Minimum vCore (default 0.5)
  --max-vcore N          Max vCore (default 2)
  --auto-pause-min N     Minutes of inactivity before pause (default 60, -1 to disable)
  --dry-run
  -h, --help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --resource-group) RG="$2"; shift 2 ;;
    --server)         SERVER="$2"; shift 2 ;;
    --database)       DB="$2"; shift 2 ;;
    --min-vcore)      MIN_VC="$2"; shift 2 ;;
    --max-vcore)      MAX_VC="$2"; shift 2 ;;
    --auto-pause-min) PAUSE_MIN="$2"; shift 2 ;;
    --dry-run)        DRY="true"; shift ;;
    -h|--help)        usage; exit 0 ;;
    *) echo "Unknown: $1"; usage; exit 1 ;;
  esac
done

[[ -z "$RG" || -z "$SERVER" || -z "$DB" ]] && { usage; exit 1; }

echo "Migration plan:"
echo "  - $RG / $SERVER / $DB"
echo "  - Tier: General Purpose Serverless (Gen5)"
echo "  - vCore: $MIN_VC → $MAX_VC"
echo "  - Auto-pause delay: $PAUSE_MIN min"

if [[ "$DRY" == "true" ]]; then
  echo "DRY RUN — no changes."
  exit 0
fi

az sql db update \
  --resource-group "$RG" \
  --server "$SERVER" \
  --name "$DB" \
  --edition GeneralPurpose \
  --family Gen5 \
  --compute-model Serverless \
  --min-capacity "$MIN_VC" \
  --capacity "$MAX_VC" \
  --auto-pause-delay "$PAUSE_MIN" \
  -o table

echo
echo "Done."
