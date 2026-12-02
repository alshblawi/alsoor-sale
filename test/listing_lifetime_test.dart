import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/listings/domain/listing_lifetime.dart';

void main() {
  final published = DateTime.utc(2026, 1, 1, 12);

  test('an advertisement stays active after 30 days and after one year', () {
    expect(listingExpiryIsPermanent(null), isTrue);
    expect(listingExpiryIsPermanent(DateTime.utc(9999, 12, 31)), isTrue);
    expect(listingActiveAt(expiresAt: null, now: published), isTrue);
    expect(
      listingActiveAt(
        expiresAt: DateTime.utc(9999, 12, 31),
        now: published.add(const Duration(days: 400)),
      ),
      isTrue,
    );
    expect(
      listingActiveAt(
        expiresAt: published.add(const Duration(days: 30)),
        now: published.add(const Duration(days: 30, minutes: 1)),
      ),
      isFalse,
    );
  });

  test(
    'the permanence migration removes age expiry without a new duration',
    () {
      final sql = File(
        'supabase/migrations/20261120181000_permanent_listings.sql',
      ).readAsStringSync();
      expect(sql, contains("timestamptz '9999-12-31 00:00:00+00'"));
      expect(sql, contains('return 0;'));
      expect(sql, contains('foursale-expire-listings'));
      expect(sql, contains('foursale-delete-old-listings'));
      expect(sql, isNot(contains("expires_at = now() + interval '30 days'")));
      expect(sql, isNot(contains("interval '365 days'")));
      expect(sql, isNot(contains('published_at = now()')));
    },
  );
}
