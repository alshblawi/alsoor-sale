import assert from "node:assert/strict";
import test from "node:test";
import {
  chooseRecommendations,
  parseRecommendationCookie,
  recommendationCookieValue,
  rememberSeenIds,
} from "./recommendations.ts";

type Item = { id: string; ownerId?: string | null; categorySlug?: string };

function item(id: string, ownerId?: string, categorySlug?: string): Item {
  return { id, ownerId, categorySlug };
}

test("exactly five newest listings are chosen when more are eligible", () => {
  const pool = [1, 2, 3, 4, 5, 6, 7].map((id) => item(String(id)));
  const chosen = chooseRecommendations(pool, []);
  assert.deepEqual(chosen.map((row) => row.id), ["1", "2", "3", "4", "5"]);
});

test("fewer than five listings are returned without padding", () => {
  const chosen = chooseRecommendations([item("1"), item("1"), item("2")], ["9"]);
  assert.deepEqual(chosen.map((row) => row.id), ["1", "2"]);
});

test("no eligible listings produce an empty selection", () => {
  assert.deepEqual(chooseRecommendations([], ["1"]), []);
});

test("a later visit skips the previous five and then reuses older listings", () => {
  const pool = [1, 2, 3, 4, 5, 6, 7, 8].map((id) => item(String(id)));
  const first = chooseRecommendations(pool, []);
  const seen = rememberSeenIds([], first.map((row) => row.id));
  const second = chooseRecommendations(pool, seen);
  assert.deepEqual(second.map((row) => row.id), ["6", "7", "8", "1", "2"]);
  const third = chooseRecommendations(pool.slice(0, 5), rememberSeenIds(seen, second.map((row) => row.id)));
  assert.deepEqual(third.map((row) => row.id), ["1", "2", "3", "4", "5"]);
});

test("the same seller is not repeated while other sellers are available", () => {
  const pool = [
    item("a1", "seller-a", "phones"),
    item("a2", "seller-a", "phones"),
    item("b1", "seller-b", "cars"),
    item("c1", "seller-c", "homes"),
    item("d1", "seller-d", "jobs"),
    item("a3", "seller-a", "phones"),
  ];
  const chosen = chooseRecommendations(pool, []);
  assert.deepEqual(chosen.map((row) => row.id), ["a1", "b1", "c1", "d1", "a2"]);
});

test("the saved visit stays readable for six hours", () => {
  const value = recommendationCookieValue(["a", "b"], 100, "visit-1");
  assert.deepEqual(parseRecommendationCookie(value), {
    ids: ["a", "b"],
    at: 100,
    session: "visit-1",
  });
});
