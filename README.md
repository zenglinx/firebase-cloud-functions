# Firebase Crashlytics Forwarder

This repository deploys Cloud Functions that forward Firebase Crashlytics alert events to any webhook endpoint.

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
./scripts/deploy-forwarder.sh <PROJECT_ID> <FORWARD_WEBHOOK_URL> <CRASHLYTICS_WEBHOOK_SECRET>
```

Example:

```bash
./scripts/deploy-forwarder.sh my-firebase-project https://webhook.example.com/crashlytics my-shared-secret
```

What the script does:

1. Installs dependencies in `functions` automatically.
2. Creates `functions/.env.<PROJECT_ID>` with `FORWARD_WEBHOOK_URL`.
3. Uses command arguments for project ID and shared secret.
4. Sets secret `CRASHLYTICS_WEBHOOK_SECRET` in target project.
5. Deploys all functions to the target project.
6. If deploy fails with first-time Eventarc permission propagation errors, waits 3 minutes (with progress logs) and retries once.

## Why deploy asks for URL input

The function uses Firebase params (`defineString("FORWARD_WEBHOOK_URL")`), so Firebase CLI expects the value in a params env file such as `functions/.env.<PROJECT_ID>`.

Passing `FORWARD_WEBHOOK_URL=... firebase deploy ...` in front of the command may still trigger an interactive prompt in some environments.

The deploy script avoids this prompt by writing `functions/.env.<PROJECT_ID>` before deploy.

## Manual deployment flow

If you do not use the script:

1. Install dependencies:

```bash
npm --prefix functions ci
```

2. Create params file:

```bash
printf "FORWARD_WEBHOOK_URL=%s\n" "https://webhook.example.com/crashlytics" > "functions/.env.<PROJECT_ID>"
```

3. Set secret:

```bash
printf "%s" "my-shared-secret" | firebase functions:secrets:set CRASHLYTICS_WEBHOOK_SECRET --project <PROJECT_ID>
```

4. Deploy:

```bash
firebase deploy --only functions --project <PROJECT_ID>
```

## Notes

- Use the same `CRASHLYTICS_WEBHOOK_SECRET` as your receiver-side signature verification configuration.
- Crashlytics alert triggers are project-scoped, so each Firebase project must deploy this function set.
