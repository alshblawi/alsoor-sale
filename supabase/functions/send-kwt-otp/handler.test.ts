import test from "node:test";
import assert from "node:assert/strict";
import { handleSmsHook } from "./handler.ts";

const request = () => new Request("https://example.test/hook", { method: "POST", body: "{}" });
const settings = { username: "mock", password: "mock", sender: "KWT-SMS", live: false };

test("phone changes use the new Kuwait number and default to queued test mode", async () => {
  const response = await handleSmsHook(
    request(),
    () => ({ user: { phone: "+96550000000" }, sms: { phone: "+96541000000", otp: "012345" } }),
    settings,
    async (_, init) => {
      const body = JSON.parse(String(init?.body));
      assert.equal(body.mobile, "96541000000");
      assert.equal(body.test, "1");
      assert.match(body.message, /012345$/);
      return Response.json({ result: "OK" });
    },
  );
  assert.deepEqual(await response.json(), {});
});

test("unverified requests and non-Kuwait numbers never reach the provider", async () => {
  let calls = 0;
  const send = async () => { calls++; return Response.json({ result: "OK" }); };
  const unsigned = await handleSmsHook(request(), () => { throw Error(); }, settings, send);
  assert.equal(unsigned.status, 401);
  const foreign = await handleSmsHook(request(), () => ({
    sms: { phone: "+15555550100", otp: "123456" },
  }), settings, send);
  assert.equal((await foreign.json()).error.http_code, 400);
  assert.equal(calls, 0);
});

test("provider rejects are reported to Supabase without exposing the response", async () => {
  const response = await handleSmsHook(
    request(),
    () => ({ user: { phone: "96590000000" }, sms: { otp: "123456" } }),
    settings,
    async () => Response.json({ result: "ERROR", description: "private details" }),
  );
  assert.deepEqual(await response.json(), {
    error: { http_code: 503, message: "SMS delivery is unavailable" },
  });
});
