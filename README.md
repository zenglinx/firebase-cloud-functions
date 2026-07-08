# Firebase Crashlytics Forwarder

This repository deploys Cloud Functions that forward Firebase Crashlytics alert events to an alert-agent webhook.

## Forwarded alert triggers

- `forwardNewFatalIssue`
- `forwardNewNonfatalIssue`
- `forwardRegression`
- `forwardStabilityDigest`
- `forwardVelocity`

## One-time setup per Firebase project

1. Make sure the target Firebase project has Crashlytics enabled.
2. Make sure Cloud Functions deployment is available (Blaze plan is usually required for 2nd gen).
3. Install and login Firebase CLI in Cloud Shell or local shell.

```bash
firebase login
```

## Deploy to any Firebase project

Run script from repository root:

```bash
./scripts/deploy-forwarder.sh <PROJECT_ID> <ALERT_AGENT_WEBHOOK_URL> <CRASHLYTICS_WEBHOOK_SECRET>
```

Example:

```bash
./scripts/deploy-forwarder.sh my-firebase-project https://agent.example.com/v1/crashlytics/alerts my-shared-secret
```

What the script does:

1. Uses command arguments for project ID, webhook URL, and shared secret.
2. Sets secret `CRASHLYTICS_WEBHOOK_SECRET` in target project.
3. Deploys all functions to the target project.

## Manual deployment flow

If you do not use the script:

1. Set `CRASHLYTICS_WEBHOOK_SECRET` in Firebase secrets for that project.
2. Run deploy with webhook URL:

```bash
ALERT_AGENT_WEBHOOK_URL=https://agent.example.com/v1/crashlytics/alerts firebase deploy --only functions --project <PROJECT_ID>
```

## Notes

- Use the same `CRASHLYTICS_WEBHOOK_SECRET` as alert-agent configuration.
- Crashlytics alert triggers are project-scoped, so each Firebase project must deploy this function set.
