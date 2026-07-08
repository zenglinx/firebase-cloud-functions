#!/usr/bin/env bash

set -euo pipefail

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

echo "Setting CRASHLYTICS_WEBHOOK_SECRET for project: $PROJECT_ID"
printf "%s" "$WEBHOOK_SECRET" | firebase functions:secrets:set CRASHLYTICS_WEBHOOK_SECRET --project "$PROJECT_ID"

echo "Deploying with ALERT_AGENT_WEBHOOK_URL for project: $PROJECT_ID"
ALERT_AGENT_WEBHOOK_URL="$WEBHOOK_URL" firebase deploy --only functions --project "$PROJECT_ID"

echo
echo "Done. Deployed Crashlytics forwarder functions to $PROJECT_ID."
