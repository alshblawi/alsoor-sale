# ALSOOR

Every shared product change belongs in both the Flutter app and `website/`. The animated splash screen is the only Flutter-only exception. Both clients use the same Supabase project and the same business rules. Layouts stay responsive to each platform.

Category icon containers are transparent in both themes so the artwork sits on the page. A subcategory named exactly Other or أخرى uses the shared colorful `other-grid` artwork on both clients and in both themes, in the same compact centered frame. Do not add a gray plate behind category images. `--icon-plate` remains only for non-category surfaces such as store logos.

Brand and model choices come from the Flutter catalog in `lib/features/listings/domain/`. After changing a brand, model, or category filter key, refresh the website copy:

```sh
EXPORT_CATALOG=1 flutter test test/export_market_catalog_test.dart
```

That writes `website/src/lib/market-catalog.json`. Add listing, edit listing, and search filters read that file. Do not add a second catalog, a product browser, or a manufacturer dashboard. Do not deploy Supabase migrations unless asked.

## Homepage listings

The homepage shows only two sections, in this order: Pinned (every active pinned listing), then Vehicles (every vehicle type, excluding listings already shown in Pinned). Both clients show those sections as vertical two-column grids and use the same Supabase listing queries. Electronics, services, contracting, and every other category stay available through Categories and Search. Do not delete, hide, reset, or filter out an existing active listing while changing homepage code. Do not change those queries, the category mapping, or the keyset pagination unless the task is specifically about them.

A failed request, a refresh, or a loading state must never replace listings already on screen with an empty list. Show an empty state only when the first successful read returns no eligible rows. If the database returns rows and the client cannot map them, treat that as a failed read, not as an empty section. Keep cards that have already loaded, and add new cards beside them. Do not report the homepage as fixed until the live Supabase rows are still visible in the running app and website.
