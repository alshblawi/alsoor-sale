export type PushMessageInput = {
  token: string
  title: string
  body: string
  notificationId: string
  entityType: string
  entityId: string
  deepLink?: string
}

export type ReserveAction =
  | { kind: "send"; claim: string }
  | { kind: "sent" }
  | { kind: "busy" }
  | { kind: "dropped" }

export function reserveAction(value: unknown): ReserveAction {
  if (value === "sent" || value === "busy" || value === "dropped") {
    return { kind: value }
  }
  if (typeof value === "string" && value.startsWith("send:")) {
    const claim = value.slice(5)
    if (claim.length > 0) return { kind: "send", claim }
  }
  return { kind: "busy" }
}

/// One FCM message for one device. The collapse id is the inbox row, so a
/// later retry replaces that same alert instead of stacking another copy.
export function pushMessage(input: PushMessageInput) {
  const data: Record<string, string> = {
    notification_id: input.notificationId,
    entity_type: input.entityType,
    entity_id: input.entityId,
  }
  if (input.deepLink) data.deep_link = input.deepLink
  return {
    message: {
      token: input.token,
      notification: { title: input.title, body: input.body },
      data,
      android: {
        priority: "HIGH",
        notification: { tag: input.notificationId, sound: "default" },
      },
      apns: {
        headers: {
          "apns-priority": "10",
          "apns-collapse-id": input.notificationId,
        },
        payload: { aps: { sound: "default" } },
      },
    },
  }
}

export function deepLinkFrom(data: unknown): string {
  if (!data || typeof data !== "object") return ""
  const value = (data as { deep_link?: unknown }).deep_link
  return typeof value === "string" ? value : ""
}

/// UNREGISTERED and NOT_FOUND mean this device token is dead. Other FCM
/// errors, including an APNs configuration failure, stay retryable.
export function providerFailure(
  status: number,
  payload: { error?: { status?: string; details?: Array<{ errorCode?: string }> } },
): { permanent: boolean; message: string } {
  const errorStatus = payload?.error?.status ?? ""
  const errorCode = (payload?.error?.details ?? []).find((detail) => detail.errorCode)
    ?.errorCode ?? ""
  const permanent = errorStatus === "NOT_FOUND" ||
    errorCode === "UNREGISTERED" ||
    status === 404
  const message = (errorCode || errorStatus || `http_${status}`).slice(0, 200)
  return { permanent, message }
}

export async function secretMatches(provided: string, expected: string): Promise<boolean> {
  if (expected.length < 20 || provided.length < 20) return false
  const encoded = new TextEncoder()
  const [left, right] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoded.encode(provided)),
    crypto.subtle.digest("SHA-256", encoded.encode(expected)),
  ])
  const a = new Uint8Array(left)
  const b = new Uint8Array(right)
  let diff = 0
  for (let index = 0; index < a.length; index++) diff |= a[index] ^ b[index]
  return diff === 0
}

export function bearerToken(header: string | null): string {
  return (header ?? "").replace(/^Bearer\s+/i, "").trim()
}

export async function mapPool<T>(
  items: T[],
  limit: number,
  worker: (item: T) => Promise<void>,
): Promise<void> {
  const size = Math.max(1, Math.min(limit, items.length || 1))
  let cursor = 0
  await Promise.all(Array.from({ length: Math.min(size, items.length) }, async () => {
    while (cursor < items.length) {
      const index = cursor
      cursor += 1
      await worker(items[index])
    }
  }))
}

export function notificationOutcome(input: {
  devices: number
  sentNow: number
  sentBefore: number
  transient: boolean
  busy: number
}): "sent" | "retry" | "skipped" {
  if (input.devices === 0) return "skipped"
  if (input.transient || input.busy > 0) return "retry"
  if (input.sentNow > 0 || input.sentBefore > 0) return "sent"
  return "skipped"
}
