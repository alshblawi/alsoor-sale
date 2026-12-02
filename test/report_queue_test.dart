import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/data/admin_repository.dart';

void main() {
  test('a listing report shows the target, reason, and moderation case', () {
    final row = adminRecordFromReport({
      'id': 'report-1',
      'target_type': 'listing',
      'reason': 'fraud',
      'status': 'open',
      'listing_id': 'listing-9',
      'reported_user_id': null,
      'case_id': 'case-3',
    });
    expect(row.title, 'fraud');
    expect(row.detail, 'listing · listing-9 · case:case-3');
    expect(row.status, 'open');
  });

  test('a user report shows the reported person and moderation case', () {
    final row = adminRecordFromReport({
      'id': 'report-2',
      'target_type': 'user',
      'reason': 'harassment',
      'status': 'open',
      'listing_id': null,
      'reported_user_id': 'user-4',
      'case_id': 'case-8',
    });
    expect(row.title, 'harassment');
    expect(row.detail, 'user · user-4 · case:case-8');
  });
}
