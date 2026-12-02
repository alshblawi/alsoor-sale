import assert from "node:assert/strict";
import test from "node:test";
import { browserRedirect, postLoginPath, safeInternalPath } from "./site.ts";

test("internal paths reject localhost and app links", () => {
  assert.equal(safeInternalPath("/account/listings/new"), "/account/listings/new");
  assert.equal(safeInternalPath("http://127.0.0.1:3010/account/listings/new"), "/");
  assert.equal(safeInternalPath("http://localhost:3000/account"), "/");
  assert.equal(safeInternalPath("forsale://listings/new"), "/");
  assert.equal(safeInternalPath("//alsoor.shop"), "/");
});

test("redirects stay on the public site outside local preview", () => {
  assert.equal(browserRedirect("/account/listings/new", "127.0.0.1:3010"), "https://alsoor.shop/account/listings/new");
  assert.equal(
    browserRedirect("/auth/sign-in?next=/account/listings/new", "alsoor.shop"),
    "https://alsoor.shop/auth/sign-in?next=/account/listings/new",
  );
  assert.equal(browserRedirect("/account", "localhost:3456"), "/account");
  assert.equal(browserRedirect("/account", "localhost:3000"), "/account");
});

test("login returns home unless a deeper page was requested", () => {
  assert.equal(postLoginPath(null), "/");
  assert.equal(postLoginPath("/account"), "/");
  assert.equal(postLoginPath("/account/listings/new"), "/account/listings/new");
  assert.equal(postLoginPath("/account/messages?notice=1"), "/account/messages?notice=1");
});
