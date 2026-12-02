import '../../../core/localization/generated/app_localizations.dart';

/// Shown on listing surfaces. A quota refusal keeps the Retry action and
/// names the free-plan limit instead of blaming the connection.
String listingFailureMessage(AppLocalizations l10n, Object? error) {
  if (isListingQuotaError(error)) return l10n.adsLoadQuotaMessage;
  return l10n.adsLoadFailedMessage;
}

/// True when Supabase refused the call because the free-plan cached egress
/// limit is already spent. The rows are still stored; the API will not
/// return them until that limit resets.
bool isListingQuotaError(Object? error) {
  final text = error?.toString().toLowerCase() ?? '';
  return text.contains('exceed_cached_egress_quota') ||
      text.contains('cached egress') ||
      text.contains('status code: 402');
}

/// Stops live sockets after one quota refusal so they do not reconnect in a
/// loop. [pauseSockets] and [resumeSockets] are wired at startup.
class ListingRealtime {
  static void Function()? pauseSockets;
  static void Function()? resumeSockets;
  static var paused = false;

  static void pauseIfQuota(Object? error) {
    if (!isListingQuotaError(error) || paused) return;
    paused = true;
    pauseSockets?.call();
  }

  static void resume() {
    if (!paused) return;
    paused = false;
    resumeSockets?.call();
  }
}
