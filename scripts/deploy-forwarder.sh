#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FUNCTIONS_DIR="$ROOT_DIR/functions"
BASE_ENV_FILE="$FUNCTIONS_DIR/.env"

if ! command -v firebase >/dev/null 2>&1; then
  echo "firebase CLI is required. Install it first: npm install -g firebase-tools"
  exit 1
fi

if [ ! -f "$BASE_ENV_FILE" ]; then
  echo "Missing $BASE_ENV_FILE"
  echo "Create it from functions/.env.example first."
  exit 1
fi

set -a
. "$BASE_ENV_FILE"
set +a

PROJECT_ID="${PROJECT_ID:-}"
if [ "$PROJECT_ID" = "" ]; then
  echo "Missing PROJECT_ID in $BASE_ENV_FILE"
  exit 1
fi

PROJECT_ENV_FILE="$FUNCTIONS_DIR/.env.$PROJECT_ID"
if [ -f "$PROJECT_ENV_FILE" ]; then
  set -a
  . "$PROJECT_ENV_FILE"
  set +a
fi

WEBHOOK_URL="${ALERT_AGENT_WEBHOOK_URL:-}"
WEBHOOK_SECRET="${CRASHLYTICS_WEBHOOK_SECRET:-}"

if [ "$WEBHOOK_URL" = "" ]; then
  echo "Missing ALERT_AGENT_WEBHOOK_URL in env files."
  exit 1
fi

if [ "$WEBHOOK_SECRET" = "" ]; then
  echo "Missing CRASHLYTICS_WEBHOOK_SECRET in env files."
  exit 1
fi

echo "Setting CRASHLYTICS_WEBHOOK_SECRET for project: $PROJECT_ID"
printf "%s" "$WEBHOOK_SECRET" | firebase functions:secrets:set CRASHLYTICS_WEBHOOK_SECRET --project "$PROJECT_ID"

echo "Deploying functions to project: $PROJECT_ID"
firebase deploy --only functions --project "$PROJECT_ID"

echo
echo "Done. Deployed Crashlytics forwarder functions to $PROJECT_ID."
