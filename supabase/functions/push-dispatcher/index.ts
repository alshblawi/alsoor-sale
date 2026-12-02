// Sends pending inbox rows through FCM HTTP v1.
// FIREBASE_SERVICE_ACCOUNT and PUSH_DISPATCH_BEARER are Edge Function
// secrets. Neither is shipped in the Flutter app. A row stays pending
// until FCM accepts at least one device.
//
// private.dispatch_pending_pushes calls this after a notification insert
// and once a minute. It needs the vault secrets push_dispatcher_url and
// push_dispatcher_bearer. The bearer is PUSH_DISPATCH_BEARER, not the
// service-role key. The response returns before the send loop finishes.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1'
import {
  bearerToken,
  deepLinkFrom,
  mapPool,
  notificationOutcome,
  providerFailure,
  pushMessage,
  reserveAction,
  secretMatches,
} from './delivery.ts'

const fcmScope = 'https://www.googleapis.com/auth/firebase.messaging'
let cachedToken = ''
let cachedUntil = 0

Deno.serve(async (request) => {
  if (request.method !== 'POST') {
    return json({ error: 'method_not_allowed' }, 405)
  }
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
  const dispatchKey = Deno.env.get('PUSH_DISPATCH_BEARER') ?? ''
  const accountJson = Deno.env.get('FIREBASE_SERVICE_ACCOUNT') ?? ''
  const presented = bearerToken(request.headers.get('Authorization'))
  const allowed = await secretMatches(presented, dispatchKey) ||
    await secretMatches(presented, serviceKey)
  if (!allowed) return json({ error: 'forbidden' }, 403)
  if (!supabaseUrl || !serviceKey || !accountJson) {
    return json({ error: 'push_not_configured' }, 500)
  }
  let account: ServiceAccount
  try {
    account = JSON.parse(accountJson) as ServiceAccount
  } catch {
    return json({ error: 'push_not_configured' }, 500)
  }
  if (!account.client_email || !account.private_key || !account.project_id) {
    return json({ error: 'push_not_configured' }, 500)
  }

  const supabase = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const depth = Number(request.headers.get('x-dispatch-depth') ?? '0')
  const work = drain(supabase, account, {
    url: `${supabaseUrl}/functions/v1/push-dispatcher`,
    bearer: presented,
    depth: Number.isFinite(depth) ? depth : 0,
  })
  const runtime = (globalThis as {
    EdgeRuntime?: { waitUntil: (promise: Promise<unknown>) => void }
  }).EdgeRuntime
  if (runtime?.waitUntil) {
    runtime.waitUntil(work)
    return json({ accepted: true })
  }
  return json(await work)
})

type Claim = {
  id: string
  user_id: string
  type: string
  title_en: string
  title_ar: string
  body_en: string | null
  body_ar: string | null
  entity_type: string | null
  entity_id: string | null
  data: unknown
  claim_token: string
  attempt_count: number
}

type Totals = {
  claimed: number
  sent: number
  failed: number
  skipped: number
  deferred: number
}

type ServiceAccount = {
  client_email?: string
  private_key?: string
  project_id?: string
}

type Supabase = ReturnType<typeof createClient>

async function drain(
  supabase: Supabase,
  account: ServiceAccount,
  chain: { url: string; bearer: string; depth: number },
): Promise<Totals> {
  const started = Date.now()
  const totals: Totals = { claimed: 0, sent: 0, failed: 0, skipped: 0, deferred: 0 }
  let note = 'ok'
  try {
    const access = { current: '' }
    while (Date.now() - started < 25_000) {
      const { data: claimed, error } = await supabase.rpc('claim_push_notifications', {
        p_limit: 40,
      })
      if (error) {
        note = 'claim_failed'
        break
      }
      const rows = (claimed ?? []) as Claim[]
      if (rows.length === 0) break
      totals.claimed += rows.length
      if (!access.current) access.current = await firebaseAccessToken(account)
      await mapPool(rows, 8, async (row) => {
        const outcome = await deliver(supabase, account, row, access)
        totals[outcome] += 1
      })
      if (rows.length < 40) break
    }
    if (totals.claimed > 0 && totals.claimed % 40 === 0 && chain.depth < 30) {
      await fetch(chain.url, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${chain.bearer}`,
          'Content-Type': 'application/json',
          'x-dispatch-depth': String(chain.depth + 1),
        },
        body: '{}',
      })
    }
  } catch (error) {
    note = error instanceof Error ? error.message.slice(0, 200) : 'dispatch_failed'
  }
  await supabase.rpc('record_push_dispatch_run', {
    p_claimed: totals.claimed,
    p_sent: totals.sent,
    p_failed: totals.failed,
    p_skipped: totals.skipped,
    p_deferred: totals.deferred,
    p_note: note,
  })
  console.log(JSON.stringify({ event: 'push_dispatch', ...totals, note }))
  return totals
}

async function deliver(
  supabase: Supabase,
  account: ServiceAccount,
  row: Claim,
  access: { current: string },
): Promise<'sent' | 'failed' | 'skipped' | 'deferred'> {
  const owned = await settle(supabase, row, 'renew')
  if (owned !== 'renewed') return 'skipped'

  const { data: preference, error: preferenceError } = await supabase
    .from('notification_preferences')
    .select('push_enabled')
    .eq('user_id', row.user_id)
    .eq('notification_type', row.type)
    .maybeSingle()
  if (preferenceError) {
    const outcome = await settle(supabase, row, 'retry')
    return outcome === 'failed' ? 'failed' : 'deferred'
  }
  if (preference && preference.push_enabled === false) {
    await settle(supabase, row, 'skipped')
    return 'skipped'
  }

  const { data: profile } = await supabase
    .from('profiles')
    .select('preferred_language')
    .eq('id', row.user_id)
    .maybeSingle()
  const { data: tokens, error: tokenError } = await supabase.rpc('list_push_targets', {
    p_user_id: row.user_id,
  })
  if (tokenError) {
    const outcome = await settle(supabase, row, 'retry')
    return outcome === 'failed' ? 'failed' : 'deferred'
  }
  const devices = (tokens ?? []) as Device[]
  if (devices.length === 0) {
    await settle(supabase, row, 'skipped')
    return 'skipped'
  }

  let sentNow = 0
  let sentBefore = 0
  let busy = 0
  let transient = false
  for (const device of devices) {
    const { data: reserved, error: reserveError } = await supabase.rpc(
      'reserve_push_delivery',
      {
        p_notification_id: row.id,
        p_push_token_id: device.id,
      },
    )
    if (reserveError) {
      transient = true
      continue
    }
    const action = reserveAction(reserved)
    if (action.kind === 'sent') {
      sentBefore += 1
      continue
    }
    if (action.kind === 'dropped') continue
    if (action.kind === 'busy') {
      busy += 1
      continue
    }

    const language =
      device.locale === 'en' || device.locale === 'ar'
        ? device.locale
        : profile?.preferred_language === 'en'
          ? 'en'
          : 'ar'
    const title = language === 'en' ? row.title_en : row.title_ar
    const body = language === 'en' ? row.body_en ?? '' : row.body_ar ?? ''
    let response: Response
    try {
      response = await fetch(
        `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
        {
          method: 'POST',
          headers: {
            Authorization: `Bearer ${access.current}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(
            pushMessage({
              token: device.token,
              title,
              body,
              notificationId: row.id,
              entityType: row.entity_type ?? '',
              entityId: row.entity_id ?? '',
              deepLink: deepLinkFrom(row.data),
            }),
          ),
        },
      )
    } catch {
      transient = true
      await finishDelivery(supabase, row.id, device.id, action.claim, 'failed')
      await recordDelivery(supabase, row.id, device.id, 'failed', null, 'fcm_transient')
      continue
    }
    const payload = await response.json().catch(() => ({}))
    const providerId =
      typeof payload?.name === 'string' ? payload.name.slice(0, 300) : null
    if (response.ok) {
      sentNow += 1
      await finishDelivery(supabase, row.id, device.id, action.claim, 'sent')
      await recordDelivery(supabase, row.id, device.id, 'sent', providerId, null)
      continue
    }
    if (response.status === 401 || response.status === 403) {
      cachedToken = ''
      cachedUntil = 0
      try {
        access.current = await firebaseAccessToken(account)
      } catch {
        transient = true
      }
    }
    const failure = providerFailure(response.status, payload)
    if (!failure.permanent) transient = true
    await finishDelivery(
      supabase,
      row.id,
      device.id,
      action.claim,
      failure.permanent ? 'dropped' : 'failed',
    )
    await recordDelivery(
      supabase,
      row.id,
      device.id,
      'failed',
      null,
      failure.message,
    )
    if (permanent) {
      await supabase
        .from('push_tokens')
        .update({ revoked_at: new Date().toISOString() })
        .eq('id', device.id)
    }
  }

  const outcome = notificationOutcome({
    devices: devices.length,
    sentNow,
    sentBefore,
    transient,
    busy,
  })
  if (outcome === 'sent') {
    const settled = await settle(supabase, row, 'sent')
    return settled === 'sent' ? 'sent' : 'skipped'
  }
  if (outcome === 'retry') {
    const settled = await settle(supabase, row, 'retry')
    return settled === 'failed' ? 'failed' : 'deferred'
  }
  await settle(supabase, row, 'skipped')
  return 'skipped'
}

type Device = {
  id: string
  token: string
  locale: string | null
}

async function finishDelivery(
  supabase: Supabase,
  notificationId: string,
  pushTokenId: string,
  claim: string,
  result: 'sent' | 'failed' | 'dropped',
) {
  await supabase.rpc('finish_push_delivery', {
    p_notification_id: notificationId,
    p_push_token_id: pushTokenId,
    p_claim_token: claim,
    p_result: result,
  })
}

async function settle(
  supabase: Supabase,
  row: Claim,
  result: 'renew' | 'sent' | 'skipped' | 'retry',
): Promise<string> {
  const { data, error } = await supabase.rpc('complete_push_notification', {
    p_id: row.id,
    p_claim_token: row.claim_token,
    p_result: result,
  })
  if (error || typeof data !== 'string') return 'lost'
  return data
}

async function recordDelivery(
  supabase: Supabase,
  notificationId: string,
  pushTokenId: string,
  status: 'sent' | 'failed',
  providerMessageId: string | null,
  errorMessage: string | null,
) {
  await supabase.from('notification_deliveries').insert({
    notification_id: notificationId,
    push_token_id: pushTokenId,
    channel: 'push',
    status,
    provider: 'fcm',
    provider_message_id: providerMessageId,
    error_message: errorMessage,
  })
}

async function firebaseAccessToken(account: ServiceAccount): Promise<string> {
  const now = Date.now()
  if (cachedToken && cachedUntil > now + 60_000) return cachedToken
  const issued = Math.floor(now / 1000)
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  const claim = base64Url(
    JSON.stringify({
      iss: account.client_email,
      scope: fcmScope,
      aud: 'https://oauth2.googleapis.com/token',
      iat: issued,
      exp: issued + 3600,
    }),
  )
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemBytes(account.private_key ?? ''),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  )
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(`${header}.${claim}`),
  )
  const assertion = `${header}.${claim}.${base64Url(new Uint8Array(signature))}`
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  })
  const body = await response.json()
  if (!response.ok || typeof body.access_token !== 'string') {
    throw new Error('fcm_auth_failed')
  }
  cachedToken = body.access_token
  cachedUntil = now + 50 * 60 * 1000
  return cachedToken
}

function pemBytes(pem: string): ArrayBuffer {
  const cleaned = pem.replace(/-----[^-]+-----/g, '').replace(/\s/g, '')
  const binary = atob(cleaned)
  const bytes = new Uint8Array(binary.length)
  for (let index = 0; index < binary.length; index++) {
    bytes[index] = binary.charCodeAt(index)
  }
  return bytes.buffer
}

function base64Url(value: string | Uint8Array): string {
  const bytes = typeof value === 'string' ? new TextEncoder().encode(value) : value
  let text = ''
  for (const byte of bytes) text += String.fromCharCode(byte)
  return btoa(text).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/g, '')
}

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  })
}
