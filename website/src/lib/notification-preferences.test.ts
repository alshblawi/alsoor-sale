import assert from "node:assert/strict";
import test from "node:test";
import { notificationGroupEnabled } from "./notification-preferences.ts";

test("a missing notification preference stays enabled", () => {
  assert.equal(notificationGroupEnabled(["chat_message"], []), true);
});

test("a group is off only when every type is disabled", () => {
  assert.equal(
    notificationGroupEnabled(["chat_message"], [{ notification_type: "chat_message", in_app_enabled: false, push_enabled: false }]),
    false,
  );
  assert.equal(
    notificationGroupEnabled(
      ["system", "followed_seller_listing"],
      [
        { notification_type: "system", in_app_enabled: false, push_enabled: false },
        { notification_type: "followed_seller_listing", in_app_enabled: true, push_enabled: false },
      ],
    ),
    true,
  );
});
