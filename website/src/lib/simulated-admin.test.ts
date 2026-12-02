import assert from "node:assert/strict";
import test from "node:test";
import {
  RegistrationLedger,
  administrativeBaseline,
  flutterSignupChannel,
  idsForSimulatedDeletion,
  selectAllSimulated,
  simulatedSampleCount,
  websiteSignupChannel,
} from "./simulated-admin.ts";

test("website registrations stay out of the Flutter counter", () => {
  assert.equal(websiteSignupChannel, "website");
  assert.notEqual(websiteSignupChannel, flutterSignupChannel);
  const ledger = new RegistrationLedger();
  assert.equal(ledger.displayed, administrativeBaseline);
  assert.equal(
    ledger.record({
      userId: "web-user",
      channel: websiteSignupChannel,
      confirmed: true,
      existedBefore: false,
    }),
    null,
  );
  assert.equal(ledger.flutterVerified, 0);
});

test("a Flutter verification counts once", () => {
  const ledger = new RegistrationLedger();
  assert.equal(
    ledger.record({
      userId: "app-user",
      channel: flutterSignupChannel,
      confirmed: true,
      existedBefore: false,
    }),
    administrativeBaseline + 1,
  );
  assert.equal(
    ledger.record({
      userId: "app-user",
      channel: flutterSignupChannel,
      confirmed: true,
      existedBefore: false,
    }),
    null,
  );
  assert.equal(ledger.displayed, administrativeBaseline + 1);
});

test("existing, unconfirmed, and empty accounts do not count", () => {
  const ledger = new RegistrationLedger();
  assert.equal(
    ledger.record({
      userId: "old",
      channel: flutterSignupChannel,
      confirmed: true,
      existedBefore: true,
    }),
    null,
  );
  assert.equal(
    ledger.record({
      userId: "pending",
      channel: flutterSignupChannel,
      confirmed: false,
      existedBefore: false,
    }),
    null,
  );
  assert.equal(
    ledger.record({
      userId: "",
      channel: flutterSignupChannel,
      confirmed: true,
      existedBefore: false,
    }),
    null,
  );
  assert.equal(ledger.displayed, administrativeBaseline);
});

test("select all and bulk deletion stay inside generated records", () => {
  const rows = [
    { id: "sample-1", simulated: true },
    { id: "genuine-1", simulated: false },
    { id: "sample-2", simulated: true },
  ];
  assert.deepEqual(selectAllSimulated(rows), ["sample-1", "sample-2"]);
  assert.deepEqual(idsForSimulatedDeletion(rows, ["sample-1"]), ["sample-1"]);
  assert.throws(() => idsForSimulatedDeletion(rows, ["genuine-1"]), /not_simulated_listing/);
  assert.throws(() => idsForSimulatedDeletion(rows, ["sample-1", "genuine-1"]), /not_simulated_listing/);
  assert.equal(simulatedSampleCount, 600);
});
