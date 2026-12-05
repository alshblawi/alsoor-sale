import { Webhook } from "https://esm.sh/standardwebhooks@1.0.0";
import { handleSmsHook } from "./handler.ts";

const secret = Deno.env.get("SMS_HOOK_SECRET")?.replace(/^v1,whsec_/, "");
const webhook = secret ? new Webhook(secret) : null;
const live = Deno.env.get("KWTSMS_LIVE") === "true";
const settings = {
  username: Deno.env.get("KWTSMS_USERNAME") ?? "",
  password: Deno.env.get("KWTSMS_PASSWORD") ?? "",
  sender: Deno.env.get("KWTSMS_SENDER") ?? (live ? "" : "KWT-SMS"),
  live,
};

Deno.serve((request) => {
  if (!webhook) return new Response(null, { status: 503 });
  return handleSmsHook(request, (body, headers) => webhook.verify(body, headers), settings);
});
