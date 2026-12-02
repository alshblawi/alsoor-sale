/// Values of `public.notification_type` in
/// `20261101000400_notifications_core.sql`.
///
/// A missing preference row means both in-app and push are enabled.
/// There is no column or table for a per-category preference.
const List<String> kNotificationTypes = [
  'listing_published',
  'listing_expiring',
  'listing_expired',
  'listing_renewed',
  'listing_moderated',
  'chat_message',
  'favorite_price_drop',
  'saved_search_match',
  'followed_seller_listing',
  'review_received',
  'job_application_received',
  'job_application_status',
  'company_status',
  'company_invitation',
  'company_transfer',
  'license_expiring',
  'report_update',
  'appeal_update',
  'support_reply',
  'account_status',
  'campaign',
  'system',
  'listing_reaction',
  'buyer_request',
  'buyer_request_offer',
  'buyer_request_offer_status',
];

/// Real `notification_type` groups. A missing row stays enabled, matching
/// `private.notify`. Turning a group off writes every type in it.
const List<NotificationGroup> kNotificationGroups = [
  NotificationGroup('messages', ['chat_message']),
  NotificationGroup('reactions', ['listing_reaction']),
  NotificationGroup('support', ['support_reply']),
  NotificationGroup('follows', [
    'system',
    'followed_seller_listing',
    'review_received',
  ]),
  NotificationGroup('findIt', [
    'buyer_request',
    'buyer_request_offer',
    'buyer_request_offer_status',
  ]),
  NotificationGroup('listings', [
    'listing_published',
    'listing_expiring',
    'listing_expired',
    'listing_renewed',
    'listing_moderated',
    'favorite_price_drop',
    'saved_search_match',
  ]),
  NotificationGroup('account', [
    'job_application_received',
    'job_application_status',
    'company_status',
    'company_invitation',
    'company_transfer',
    'license_expiring',
    'report_update',
    'appeal_update',
    'account_status',
    'campaign',
  ]),
];

class NotificationGroup {
  const NotificationGroup(this.id, this.types);

  final String id;
  final List<String> types;

  /// Enabled when any type is missing or still delivers in-app or push.
  bool isEnabled(Map<String, ({bool inApp, bool push})> rows) {
    for (final type in types) {
      final preference = rows[type];
      if (preference == null || preference.inApp || preference.push) {
        return true;
      }
    }
    return false;
  }
}

/// True when any known type is missing or still allows in-app or push.
bool notificationsAreEnabled(Iterable<Map<String, dynamic>> rows) {
  final byType = <String, ({bool inApp, bool push})>{};
  for (final row in rows) {
    final type = row['notification_type']?.toString();
    if (type == null || type.isEmpty) continue;
    byType[type] = (
      inApp: row['in_app_enabled'] != false,
      push: row['push_enabled'] != false,
    );
  }
  for (final type in kNotificationTypes) {
    final preference = byType[type];
    if (preference == null || preference.inApp || preference.push) return true;
  }
  return false;
}
