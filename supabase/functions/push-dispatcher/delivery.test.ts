import assert from "node:assert/strict"
import test from "node:test"
import {
  deepLinkFrom,
  notificationOutcome,
  providerFailure,
  pushMessage,
  reserveAction,
  secretMatches,
} from "./delivery.ts"

const message = {
  token: "device-token",
  title: "نشاط يحتاج إلى مراجعة",
  body: "creation_burst",
  notificationId: "11111111-1111-1111-1111-111111111111",
  entityType: "listing",
  entityId: "22222222-2222-2222-2222-222222222222",
}

test("one inbox row builds one message for one device token", () => {
  const payload = pushMessage(message)
  assert.equal(payload.message.token, message.token)
  assert.equal(payload.message.apns.headers["apns-collapse-id"], message.notificationId)
  assert.equal(payload.message.android.notification.tag, message.notificationId)
  assert.equal(Object.keys(payload).length, 1)
})

test("a retry of the same event keeps the same collapse id", () => {
  const first = pushMessage(message)
  const retry = pushMessage({ ...message, token: "replacement-token" })
  assert.equal(
    first.message.apns.headers["apns-collapse-id"],
    retry.message.apns.headers["apns-collapse-id"],
  )
  assert.notEqual(first.message.token, retry.message.token)
})

test("a different event gets a different collapse id", () => {
  const other = pushMessage({
    ...message,
    notificationId: "33333333-3333-3333-3333-333333333333",
  })
  assert.notEqual(
    other.message.apns.headers["apns-collapse-id"],
    message.notificationId,
  )
})

test("reserve results decide whether this attempt may send", () => {
  assert.deepEqual(reserveAction("send:abc"), { kind: "send", claim: "abc" })
  assert.deepEqual(reserveAction("sent"), { kind: "sent" })
  assert.deepEqual(reserveAction("dropped"), { kind: "dropped" })
  assert.deepEqual(reserveAction("busy"), { kind: "busy" })
  assert.deepEqual(reserveAction(null), { kind: "busy" })
  assert.deepEqual(reserveAction("send:"), { kind: "busy" })
})

test("a deep link is added beside the fields the published app already reads", () => {
  const linked = pushMessage({ ...message, deepLink: "forsale://listing/1" })
  assert.equal(linked.message.data.entity_type, "listing")
  assert.equal(linked.message.data.deep_link, "forsale://listing/1")
  const plain = pushMessage(message)
  assert.equal("deep_link" in plain.message.data, false)
  assert.equal(deepLinkFrom({ deep_link: "forsale://x" }), "forsale://x")
  assert.equal(deepLinkFrom({}), "")
})

test("only a provider-unregistered token is permanent", () => {
  assert.equal(
    providerFailure(404, { error: { status: "NOT_FOUND", details: [{ errorCode: "UNREGISTERED" }] } })
      .permanent,
    true,
  )
  const transient = providerFailure(401, { error: { status: "THIRD_PARTY_AUTH_ERROR" } })
  assert.equal(transient.permanent, false)
  assert.equal(transient.message, "THIRD_PARTY_AUTH_ERROR")
})

test("dispatch authorization compares the full secret", async () => {
  const secret = "dispatch-secret-value-0123456789"
  assert.equal(await secretMatches(secret, secret), true)
  assert.equal(await secretMatches(`${secret}x`, secret), false)
  assert.equal(await secretMatches("short", secret), false)
  assert.equal(await secretMatches(secret, ""), false)
})

test("a successful delivery is not sent again, and a failure can retry", () => {
  assert.equal(
    notificationOutcome({
      devices: 4,
      sentNow: 0,
      sentBefore: 1,
      transient: false,
      busy: 0,
    }),
    "sent",
  )
  assert.equal(
    notificationOutcome({
      devices: 1,
      sentNow: 0,
      sentBefore: 0,
      transient: true,
      busy: 0,
    }),
    "retry",
  )
  assert.equal(
    notificationOutcome({
      devices: 2,
      sentNow: 1,
      sentBefore: 0,
      transient: true,
      busy: 0,
    }),
    "retry",
  )
  assert.equal(
    notificationOutcome({
      devices: 0,
      sentNow: 0,
      sentBefore: 0,
      transient: false,
      busy: 0,
    }),
    "skipped",
  )
})
