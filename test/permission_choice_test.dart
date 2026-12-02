import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/notifications/permission_choice.dart';
import 'package:foursale_pro/features/admin/domain/announcement_audience.dart';

void main() {
  test('notification permission follows the iOS authorization', () {
    expect(
      notificationPermissionStep('notDetermined'),
      NotificationPermissionStep.requestSystemDialog,
    );
    expect(
      notificationPermissionStep('authorized'),
      NotificationPermissionStep.registerToken,
    );
    expect(
      notificationPermissionStep('provisional'),
      NotificationPermissionStep.registerToken,
    );
    expect(
      notificationPermissionStep('denied'),
      NotificationPermissionStep.leaveDenied,
    );
    expect(
      notificationPermissionStep('restricted'),
      NotificationPermissionStep.leaveDenied,
    );
  });

  test('country selection is separate from a permission decision', () {
    expect(
      shouldAskBrowseCountry(countryId: null, alreadyAsked: false),
      isTrue,
    );
    expect(
      shouldAskBrowseCountry(countryId: 'kw', alreadyAsked: false),
      isFalse,
    );
    expect(
      shouldAskBrowseCountry(countryId: null, alreadyAsked: true),
      isFalse,
    );
  });

  test(
    'announcement filters combine and blank values stay off the request',
    () {
      expect(announcementRpcParams(titleEn: 'Hello', titleAr: 'مرحبا'), {
        'p_title_en': 'Hello',
        'p_title_ar': 'مرحبا',
        'p_body_en': null,
        'p_body_ar': null,
        'p_language': null,
      });
      expect(
        announcementRpcParams(
          titleEn: 'Hello',
          titleAr: 'مرحبا',
          accountType: 'company',
          countryId: 'country-1',
          userId: 'user-1',
          companyId: 'company-1',
        ),
        containsPair('p_account_types', ['company']),
      );
      expect(isAnnouncementId(''), isTrue);
      expect(isAnnouncementId('not-an-id'), isFalse);
      expect(
        announcementRecord({
          'id': 'c-1',
          'title_en': 'Hello',
          'status': 'sent',
          'recipient_count': 2,
          'push_pending': 1,
          'push_sent': 1,
          'push_failed': 0,
          'push_skipped': 0,
        }).detail,
        '2 · pending 1 · sent 1 · failed 0 · skipped 0',
      );
    },
  );
}
