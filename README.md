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

1. Create `functions/.env` from `functions/.env.example`.
2. Fill values:

```bash
PROJECT_ID=my-firebase-project
ALERT_AGENT_WEBHOOK_URL=https://agent.example.com/v1/crashlytics/alerts
CRASHLYTICS_WEBHOOK_SECRET=your-shared-secret
```

3. Optional project-specific overrides:

- Create `functions/.env.<PROJECT_ID>` if you want to override values for one project.

4. Run script from repository root:

```bash
./scripts/deploy-forwarder.sh
```

What the script does:

1. Reads `functions/.env` and optional `functions/.env.<PROJECT_ID>`.
2. Sets secret `CRASHLYTICS_WEBHOOK_SECRET` in target project.
3. Deploys all functions to the target project.

## Manual deployment flow

If you do not use the script:

1. Prepare env file with `PROJECT_ID` and `ALERT_AGENT_WEBHOOK_URL`.
2. Set `CRASHLYTICS_WEBHOOK_SECRET` in Firebase secrets for that project.
3. Run:

```bash
firebase deploy --only functions --project <PROJECT_ID>
```

## Notes

- `functions/.env.example` includes all required variables.
- Use the same `CRASHLYTICS_WEBHOOK_SECRET` as alert-agent configuration.
- Crashlytics alert triggers are project-scoped, so each Firebase project must deploy this function set.
