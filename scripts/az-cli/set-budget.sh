#!/usr/bin/env bash
# =============================================================================
# set-budget.sh
# Crée un budget mensuel avec alertes 50/80/100/110 % sur une souscription.
#
# Quick Win #9 — Tags + Budgets
#
# Usage:
#   ./set-budget.sh --subscription <sub-id> --name "Monthly-Prod" \
#                   --amount 10000 --alert-emails finops@example.com
# =============================================================================

set -euo pipefail

SUB=""
NAME=""
AMOUNT=""
EMAILS=""
START_DATE=$(date -u +%Y-%m-01)
END_DATE="2030-12-31"

usage() {
  cat <<'EOF'
Usage: set-budget.sh --subscription <sub-id> --name <budget> --amount <EUR> --alert-emails <csv>

Options:
  --subscription ID      Subscription ID
  --name NAME            Budget name
  --amount N             Monthly amount in subscription currency
  --alert-emails CSV     Comma-separated list of notification emails
  --start-date DATE      ISO date (default: today's month start)
  --end-date DATE        ISO date (default: 2030-12-31)
  -h, --help

Le script crée 4 alertes : 50%, 80%, 100% (actual) et 110% (forecast).
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --subscription) SUB="$2"; shift 2 ;;
    --name)         NAME="$2"; shift 2 ;;
    --amount)       AMOUNT="$2"; shift 2 ;;
    --alert-emails) EMAILS="$2"; shift 2 ;;
    --start-date)   START_DATE="$2"; shift 2 ;;
    --end-date)     END_DATE="$2"; shift 2 ;;
    -h|--help)      usage; exit 0 ;;
    *) echo "Unknown: $1"; usage; exit 1 ;;
  esac
done

[[ -z "$SUB" || -z "$NAME" || -z "$AMOUNT" || -z "$EMAILS" ]] && { usage; exit 1; }

az account set --subscription "$SUB"

echo "Creating budget '$NAME' = $AMOUNT EUR/month on subscription $SUB"

# Build notification JSON (one block per threshold)
NOTIFICATIONS=$(cat <<EOF
{
  "Actual_50_Percent": {
    "enabled": true,
    "operator": "GreaterThan",
    "threshold": 50,
    "contactEmails": [ $(echo "$EMAILS" | sed 's/,/","/g; s/^/"/; s/$/"/') ],
    "thresholdType": "Actual"
  },
  "Actual_80_Percent": {
    "enabled": true,
    "operator": "GreaterThan",
    "threshold": 80,
    "contactEmails": [ $(echo "$EMAILS" | sed 's/,/","/g; s/^/"/; s/$/"/') ],
    "thresholdType": "Actual"
  },
  "Actual_100_Percent": {
    "enabled": true,
    "operator": "GreaterThanOrEqualTo",
    "threshold": 100,
    "contactEmails": [ $(echo "$EMAILS" | sed 's/,/","/g; s/^/"/; s/$/"/') ],
    "thresholdType": "Actual"
  },
  "Forecast_110_Percent": {
    "enabled": true,
    "operator": "GreaterThan",
    "threshold": 110,
    "contactEmails": [ $(echo "$EMAILS" | sed 's/,/","/g; s/^/"/; s/$/"/') ],
    "thresholdType": "Forecasted"
  }
}
EOF
)

az consumption budget create \
  --budget-name "$NAME" \
  --amount "$AMOUNT" \
  --category Cost \
  --time-grain Monthly \
  --start-date "$START_DATE" \
  --end-date "$END_DATE" \
  --notifications "$NOTIFICATIONS"

echo
echo "Done. Budget '$NAME' created."
echo "View in portal: Cost Management → Budgets"
