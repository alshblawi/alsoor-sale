import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/data/listing_quota.dart';

void main() {
  test(
    'a cached egress refusal is recognized and pauses live sockets once',
    () {
      ListingRealtime.paused = false;
      var pauses = 0;
      ListingRealtime.pauseSockets = () => pauses++;
      ListingRealtime.pauseIfQuota(
        'PostgrestException(message: exceed_cached_egress_quota, code: 402)',
      );
      ListingRealtime.pauseIfQuota('status code: 402');
      expect(pauses, 1);
      expect(ListingRealtime.paused, isTrue);
      expect(isListingQuotaError('Check your connection'), isFalse);
      ListingRealtime.resume();
      expect(ListingRealtime.paused, isFalse);
      ListingRealtime.pauseSockets = null;
      ListingRealtime.resumeSockets = null;
    },
  );
}
