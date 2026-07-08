import {createHmac} from "node:crypto";
import {
  onNewFatalIssuePublished,
  onNewNonfatalIssuePublished,
  onRegressionAlertPublished,
  onStabilityDigestPublished,
  onVelocityAlertPublished,
} from "firebase-functions/v2/alerts/crashlytics";
import {defineSecret, defineString} from "firebase-functions/params";

const webhookSecret = defineSecret("CRASHLYTICS_WEBHOOK_SECRET");
const webhookUrl = defineString("FORWARD_WEBHOOK_URL");
const options = {secrets: [webhookSecret], retry: true};

type CrashlyticsEvent = {
  id: string;
  time?: string;
  appId?: string;
  data?: {
    payload?: unknown;
  };
};

async function forward(eventType: string, event: CrashlyticsEvent): Promise<void> {
  const body = JSON.stringify({
    platform: "crashlytics",
    event_id: event.id,
    event_type: eventType,
    occurred_at: event.time ?? new Date().toISOString(),
    data: {
      ...(asObject(event.data?.payload)),
      appId: event.appId,
      alertType: eventType,
    },
  });
  const timestamp = Math.floor(Date.now() / 1000).toString();
  const signature = createHmac("sha256", webhookSecret.value())
    .update(body)
    .digest("hex");
  const response = await fetch(webhookUrl.value(), {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "X-Webhook-Signature": signature,
      "X-Webhook-Timestamp": timestamp,
    },
    body,
  });
  if (!response.ok) {
    throw new Error(`Webhook endpoint returned HTTP ${response.status}`);
  }
}

function asObject(value: unknown): Record<string, unknown> {
  if (value !== null && typeof value === "object" && !Array.isArray(value)) {
    return value as Record<string, unknown>;
  }
  return {payload: value};
}

export const forwardNewFatalIssue = onNewFatalIssuePublished(
  options,
  (event) => forward("new_fatal", event),
);

export const forwardNewNonfatalIssue = onNewNonfatalIssuePublished(
  options,
  (event) => forward("new_nonfatal", event),
);

export const forwardRegression = onRegressionAlertPublished(
  options,
  (event) => forward("regressed", event),
);

export const forwardStabilityDigest = onStabilityDigestPublished(
  options,
  (event) => forward("trending", event),
);

export const forwardVelocity = onVelocityAlertPublished(
  options,
  (event) => forward("increasing_velocity", event),
);

