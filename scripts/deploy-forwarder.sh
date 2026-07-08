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
  echo "  $0 <firebase-project-id> <forward-webhook-url> <crashlytics-webhook-secret>"
  echo
  echo "Example:"
  echo "  $0 my-firebase-project https://webhook.example.com/crashlytics my-shared-secret"
  exit 1
fi

PROJECT_ID="$1"
WEBHOOK_URL="$2"
WEBHOOK_SECRET="$3"
PARAM_ENV_FILE="$FUNCTIONS_DIR/.env.$PROJECT_ID"
DEPLOY_LOG_FILE="$(mktemp)"

cleanup() {
  rm -f "$DEPLOY_LOG_FILE"
}
trap cleanup EXIT

echo "Installing dependencies for functions"
if [ -f "$FUNCTIONS_DIR/package-lock.json" ]; then
  npm --prefix "$FUNCTIONS_DIR" ci
else
  npm --prefix "$FUNCTIONS_DIR" install
fi

printf "FORWARD_WEBHOOK_URL=%s\n" "$WEBHOOK_URL" > "$PARAM_ENV_FILE"
echo "Wrote Firebase params file: $PARAM_ENV_FILE"

echo "Setting CRASHLYTICS_WEBHOOK_SECRET for project: $PROJECT_ID"
printf "%s" "$WEBHOOK_SECRET" | firebase functions:secrets:set CRASHLYTICS_WEBHOOK_SECRET --project "$PROJECT_ID"

deploy_once() {
  firebase deploy --only functions --project "$PROJECT_ID" 2>&1 | tee "$DEPLOY_LOG_FILE"
}

wait_for_eventarc_permissions() {
  local total_seconds=180
  local step_seconds=15
  local elapsed=0
  while [ "$elapsed" -lt "$total_seconds" ]; do
    local remaining=$((total_seconds - elapsed))
    echo "Waiting for Eventarc service agent permissions to propagate (${remaining}s remaining)..."
    sleep "$step_seconds"
    elapsed=$((elapsed + step_seconds))
  done
}

echo "Deploying functions for project: $PROJECT_ID"
set +e
deploy_once
DEPLOY_EXIT_CODE=$?
set -e

if [ "$DEPLOY_EXIT_CODE" -ne 0 ]; then
  if grep -Eq "Permission denied while using the Eventarc Service Agent|first time using 2nd gen functions|Invalid resource state" "$DEPLOY_LOG_FILE"; then
    echo "Detected Eventarc permission propagation delay on first 2nd gen deployment."
    echo "Will wait 3 minutes and retry once."
    wait_for_eventarc_permissions
    echo "Retrying deploy now..."
    deploy_once
  else
    echo "Deploy failed with a non-retriable error."
    exit "$DEPLOY_EXIT_CODE"
  fi
fi

echo
echo "Done. Deployed Crashlytics forwarder functions to $PROJECT_ID."
