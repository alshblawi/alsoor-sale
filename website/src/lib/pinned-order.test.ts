import assert from "node:assert/strict";
import test from "node:test";
import type { ListingCard } from "./listings.ts";
import { orderPinnedFirst } from "./pinned-order.ts";

function card(id: string, pinned: boolean, createdAt: string, price: number | null): ListingCard {
  return {
    id,
    title: id,
    price,
    cityEn: "",
    cityAr: "",
    categorySlug: "vehicles",
    ownerId: null,
    imageUrl: null,
    sold: false,
    status: "active",
    createdAt,
    simulated: false,
    inAppChat: true,
    pinned,
  };
}

test("pinned listings stay first and each group keeps price order", () => {
  const ordered = orderPinnedFirst(
    [
      card("regular-cheap", false, "2026-01-02T00:00:00Z", 10),
      card("pinned-dear", true, "2026-01-01T00:00:00Z", 90),
      card("regular-dear", false, "2026-01-03T00:00:00Z", 80),
      card("pinned-cheap", true, "2026-01-04T00:00:00Z", 20),
      card("pinned-cheap", true, "2026-01-04T00:00:00Z", 20),
    ],
    "price_asc",
  );
  assert.deepEqual(
    ordered.map((listing) => listing.id),
    ["pinned-cheap", "pinned-dear", "regular-cheap", "regular-dear"],
  );
});
