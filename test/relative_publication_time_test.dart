import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/ads/domain/relative_time.dart';

void main() {
  final published = DateTime.utc(2026, 12, 1, 12);

  group('English', () {
    test('minutes hours days weeks months', () {
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(minutes: 5)),
          languageCode: 'en',
        ),
        '5 minutes ago',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(hours: 2)),
          languageCode: 'en',
        ),
        '2 hours ago',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 3)),
          languageCode: 'en',
        ),
        '3 days ago',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 14)),
          languageCode: 'en',
        ),
        '2 weeks ago',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 45)),
          languageCode: 'en',
        ),
        '1 month ago',
      );
    });
  });

  group('Arabic dual and plural', () {
    test('singular dual few and many', () {
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(minutes: 1)),
          languageCode: 'ar',
        ),
        'قبل دقيقة',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(minutes: 2)),
          languageCode: 'ar',
        ),
        'قبل دقيقتين',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(hours: 2)),
          languageCode: 'ar',
        ),
        'قبل ساعتين',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 2)),
          languageCode: 'ar',
        ),
        'قبل يومين',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 14)),
          languageCode: 'ar',
        ),
        'قبل أسبوعين',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 60)),
          languageCode: 'ar',
        ),
        'قبل شهرين',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 5)),
          languageCode: 'ar',
        ),
        'قبل 5 أيام',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(days: 11)),
          languageCode: 'ar',
        ),
        'قبل أسبوع',
      );
      expect(
        relativePublicationTime(
          publishedAt: published,
          now: published.add(const Duration(hours: 11)),
          languageCode: 'ar',
        ),
        'قبل 11 ساعة',
      );
    });
  });
}
