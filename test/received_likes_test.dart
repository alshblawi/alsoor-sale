import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/account/domain/account_models.dart';
import 'package:foursale_pro/features/account/domain/received_likes.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_account_repository.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  test('received likes add each stored thumbs-up once', () {
    expect(
      sumReceivedListingLikes(const [
        {
          'listing_stats': {'reaction_up_count': 3, 'reaction_down_count': 9},
        },
        {
          'listing_stats': {'reaction_up_count': 2},
        },
        {'listing_stats': null},
      ]),
      5,
    );
    expect(sumReceivedListingLikes(const []), 0);
    expect(
      sumReceivedListingLikes(const [
        {
          'listing_stats': {'reaction_up_count': -1},
        },
      ]),
      0,
    );
  });

  testWidgets('profile likes count only the signed-in seller', (tester) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'فريد',
        username: 'fareed',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
        followerCount: 2,
      ),
    );
    addTearDown(auth.dispose);
    final likes = {'user-1': 4, 'user-2': 9};
    final account = ScriptedAccountRepository(
      receivedLikesByProfile: likes,
      userProfiles: const {
        'user-2': PublicProfile(
          id: 'user-2',
          name: 'بائع آخر',
          alternateName: null,
          bio: '',
          followerCount: 1,
          isCompany: false,
          isFollowing: false,
        ),
      },
    );
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      accountRepository: account,
      initialLocation: AppRoutes.profile,
    );
    await tester.pumpAndSettle();

    expect(find.text('الإعجابات'), findsNothing);
    expect(find.byKey(const Key('profile-stat-likes')), findsNothing);
    expect(find.byKey(const Key('profile-stat-listings')), findsOneWidget);
    expect(find.byKey(const Key('profile-stat-followers')), findsOneWidget);
    expect(find.text('لا توجد تقييمات بعد'), findsNothing);
  });

  testWidgets('a public seller shows only that seller received likes', (
    tester,
  ) async {
    final account = ScriptedAccountRepository(
      receivedLikesByProfile: const {'user-2': 9, 'user-1': 4},
      userProfiles: const {
        'user-2': PublicProfile(
          id: 'user-2',
          name: 'بائع آخر',
          alternateName: null,
          bio: '',
          followerCount: 1,
          isCompany: false,
          isFollowing: false,
        ),
      },
    );
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      accountRepository: account,
      initialLocation: AppRoutes.sellerPath('user-2'),
    );
    await tester.pumpAndSettle();
    expect(find.text('بائع آخر'), findsOneWidget);
    expect(find.text('الإعجابات 9'), findsOneWidget);
    expect(find.text('الإعجابات 4'), findsNothing);
  });
}
