import '../../../core/format/kwd_amount.dart';
import '../../../core/localization/l10n.dart';
import '../../categories/domain/ad_category.dart';
import '../domain/ad.dart';

/// Asking price, or على السوم plus the current offer. The offer is never
/// shown as if it were the asking price.
String listingPriceLabel(AppLocalizations l10n, Ad ad) {
  if (ad.onBid) {
    final offer = ad.currentOffer;
    if (offer == null) return l10n.listingOnBid;
    return '${l10n.listingOnBid} · ${l10n.listingCurrentOffer} ${formatKwdAmount(offer)} ${ad.currency}';
  }
  if (ad.price == null) {
    return ad.category == AdCategory.vehicles
        ? l10n.listingPriceNotSpecified
        : l10n.listingPriceOnRequest;
  }
  return '${formatKwdAmount(ad.price!)} ${ad.currency}';
}
