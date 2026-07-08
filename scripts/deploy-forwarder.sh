#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FUNCTIONS_DIR="$ROOT_DIR/functions"

if ! command -v firebase >/dev/null 2>&1; then
  echo "firebase CLI is required. Install it first: npm install -g firebase-tools"
  exit 1
fi

if [ "${1:-}" = "" ] || [ "${2:-}" = "" ] || [ "${3:-}" = "" ]; then
  echo "Usage:"
  echo "  $0 <firebase-project-id> <alert-agent-webhook-url> <crashlytics-webhook-secret>"
  echo
  echo "Example:"
  echo "  $0 my-firebase-project https://agent.example.com/v1/crashlytics/alerts my-shared-secret"
  exit 1
fi

PROJECT_ID="$1"
WEBHOOK_URL="$2"
WEBHOOK_SECRET="$3"
PARAM_ENV_FILE="$FUNCTIONS_DIR/.env.$PROJECT_ID"

echo "Installing dependencies for functions"
if [ -f "$FUNCTIONS_DIR/package-lock.json" ]; then
  npm --prefix "$FUNCTIONS_DIR" ci
else
  npm --prefix "$FUNCTIONS_DIR" install
fi

printf "ALERT_AGENT_WEBHOOK_URL=%s\n" "$WEBHOOK_URL" > "$PARAM_ENV_FILE"
echo "Wrote Firebase params file: $PARAM_ENV_FILE"

echo "Setting CRASHLYTICS_WEBHOOK_SECRET for project: $PROJECT_ID"
printf "%s" "$WEBHOOK_SECRET" | firebase functions:secrets:set CRASHLYTICS_WEBHOOK_SECRET --project "$PROJECT_ID"

echo "Deploying functions for project: $PROJECT_ID"
firebase deploy --only functions --project "$PROJECT_ID"

echo
echo "Done. Deployed Crashlytics forwarder functions to $PROJECT_ID."
