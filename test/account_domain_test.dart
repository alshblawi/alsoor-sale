import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/data/account_rows.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/account/domain/notification_preferences.dart';

void main() {
  test('missing notification preferences stay enabled', () {
    expect(notificationsAreEnabled(const []), isTrue);
    expect(
      notificationsAreEnabled([
        for (final type in kNotificationTypes)
          {
            'notification_type': type,
            'in_app_enabled': false,
            'push_enabled': false,
          },
      ]),
      isFalse,
    );
    expect(
      notificationsAreEnabled([
        for (final type in kNotificationTypes)
          {
            'notification_type': type,
            'in_app_enabled': false,
            'push_enabled': type == 'chat_message',
          },
      ]),
      isTrue,
    );
    expect(
      const NotificationGroup('messages', [
        'chat_message',
      ]).isEnabled({'chat_message': (inApp: false, push: false)}),
      isFalse,
    );
    expect(
      const NotificationGroup('messages', [
        'chat_message',
      ]).isEnabled({'chat_message': (inApp: false, push: true)}),
      isTrue,
    );
  });

  test('support drafts match the database limits', () {
    expect(
      validateSupportDraft(subject: 'Hi', body: 'Hello'),
      SupportFieldError.subject,
    );
    expect(
      validateSupportDraft(subject: 'Help', body: '   '),
      SupportFieldError.message,
    );
    expect(validateSupportDraft(subject: 'Help', body: 'Hello'), isNull);
  });

  test('favorites and owned ads only open while they are live', () {
    final now = DateTime.utc(2026, 6, 1);
    final hidden = parseFavorite({'id': 'fav-1', 'listing_id': 'listing-1'});
    expect(hidden?.unavailable, isTrue);
    expect(hidden?.canOpenAt(now), isFalse);

    final live = parseFavorite({
      'id': 'fav-2',
      'listings': {
        'id': 'listing-2',
        'title': 'Blue Camry',
        'price_kwd': 10,
        'status': 'active',
        'expires_at': '2026-07-01T00:00:00Z',
      },
    });
    expect(live?.title, 'Blue Camry');
    expect(live?.canOpenAt(now), isTrue);

    final draft = parseOwnedListing({
      'id': 'listing-3',
      'title': 'Draft chair',
      'status': 'draft',
      'price_kwd': null,
      'created_at': '2026-05-01T00:00:00Z',
    });
    expect(draft?.canOpenAt(now), isFalse);
    expect(draft?.priceKwd, isNull);
    expect(draft?.canPublishDraft, isTrue);
    expect(draft?.canRepublishAt(now), isFalse);

    final expired = parseOwnedListing({
      'id': 'listing-4',
      'title': 'Old chair',
      'status': 'expired',
      'created_at': '2026-05-01T00:00:00Z',
      'expires_at': '2026-05-08T00:00:00Z',
    });
    expect(expired?.canRepublishAt(now), isTrue);
    expect(expired?.canEdit, isTrue);

    final liveListing = parseOwnedListing({
      'id': 'listing-5',
      'title': 'Live chair',
      'status': 'active',
      'created_at': '2026-06-01T00:00:00Z',
      'expires_at': '2026-06-08T00:00:00Z',
    });
    expect(liveListing?.canRepublishAt(now), isFalse);
    expect(liveListing?.expiredAt(now), isFalse);
  });
}
