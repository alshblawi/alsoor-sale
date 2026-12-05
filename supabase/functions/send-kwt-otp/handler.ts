type Settings = {
  username: string;
  password: string;
  sender: string;
  live: boolean;
};

type HookPayload = {
  user?: { phone?: unknown };
  sms?: { phone?: unknown; otp?: unknown };
};

const sendUrl = "https://www.kwtsms.com/API/send/";

export async function handleSmsHook(
  request: Request,
  verify: (body: string, headers: Record<string, string>) => unknown,
  settings: Settings,
  send = fetch,
): Promise<Response> {
  if (request.method !== "POST") return new Response(null, { status: 405 });

  let payload: HookPayload | null;
  try {
    payload = verify(await request.text(), Object.fromEntries(request.headers)) as HookPayload | null;
  } catch {
    return new Response(null, { status: 401 });
  }

  // The SMS destination takes precedence when verifying a changed number.
  const phone = payload?.sms?.phone ?? payload?.user?.phone;
  const otp = payload?.sms?.otp;
  if (typeof phone !== "string" || !/^\+?965(?:41\d{6}|[569]\d{7})$/.test(phone) ||
      typeof otp !== "string" || !/^\d{6}$/.test(otp)) {
    return Response.json({ error: { http_code: 400, message: "Invalid Kuwait verification request" } });
  }
  if (!settings.username || !settings.password || !settings.sender ||
      (settings.live && settings.sender.toUpperCase() === "KWT-SMS")) {
    return Response.json({ error: { http_code: 503, message: "SMS delivery is unavailable" } });
  }

  try {
    const response = await send(sendUrl, {
      method: "POST",
      headers: { "Content-Type": "application/json", Accept: "application/json" },
      body: JSON.stringify({
        username: settings.username,
        password: settings.password,
        sender: settings.sender,
        mobile: phone.replace(/^\+/, ""),
        message: `رمز التحقق للسور سيل: ${otp}`,
        test: settings.live ? "0" : "1",
      }),
      signal: AbortSignal.timeout(3500),
    });
    if (response.ok && (await response.json())?.result === "OK") return Response.json({});
  } catch {
    // Keep the OTP, recipient and provider credentials out of responses and logs.
  }
  return Response.json({ error: { http_code: 503, message: "SMS delivery is unavailable" } });
}
