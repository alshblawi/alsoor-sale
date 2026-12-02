import 'package:flutter/foundation.dart';

import '../../../core/localization/l10n.dart';
import '../domain/pin_offer.dart';

/// Apple In-App Purchase is paused. The app does not contact the App Store,
/// so no App Store Connect product is required. A paid pin is applied only
/// after the server accepts a verified payment.
bool get pinPurchasesOnThisDevice =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

enum PinPurchaseOutcome { verified, cancelled, failed, unverified, unavailable }

class PinPurchaseException implements Exception {
  const PinPurchaseException(this.outcome);

  final PinPurchaseOutcome outcome;
}

String pinPurchaseMessage(AppLocalizations l10n, PinPurchaseOutcome outcome) {
  return switch (outcome) {
    PinPurchaseOutcome.verified => l10n.pinOfferPinned,
    PinPurchaseOutcome.unavailable => l10n.pinOfferUnavailable,
    _ => l10n.pinOfferDraftKept,
  };
}

/// Payment is paused. This does not contact Apple and does not pin a listing.
class PinPurchaseClient {
  const PinPurchaseClient();

  Future<PinPurchaseOutcome> buy({
    required String listingId,
    required PinPlan plan,
  }) async {
    if (listingId.isEmpty || plan.days <= 0) {
      return PinPurchaseOutcome.failed;
    }
    return PinPurchaseOutcome.unavailable;
  }
}
