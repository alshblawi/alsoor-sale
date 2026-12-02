import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/theme/app_colors.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';
import 'package:foursale_pro/features/categories/domain/ad_subcategory.dart';
import 'package:foursale_pro/features/chats/domain/chat_models.dart';
import 'package:foursale_pro/features/listings/domain/listing_input.dart';
import 'package:foursale_pro/features/listings/domain/listing_models.dart';
import 'package:foursale_pro/features/listings/presentation/listing_phone_field.dart';
import 'package:foursale_pro/routing/app_routes.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';
import 'helpers/scripted_chat_repository.dart';

void main() {
  test('every main category has unique bilingual subcategories', () {
    final slugs = <String>{};
    for (final category in AdCategory.values) {
      final children = AdSubcategory.forParent(category);
      expect(children, isNotEmpty, reason: category.slug);
      for (final child in children) {
        expect(slugs.add(child.slug), isTrue, reason: child.slug);
        expect(child.nameEn, isNotEmpty);
        expect(child.nameAr, isNotEmpty);
        expect(AdSubcategory.parentOf(child.slug), category);
      }
    }
    expect(slugs.length, greaterThanOrEqualTo(AdCategory.values.length * 4));
  });

  test('optional attributes can be left empty and required ones cannot', () {
    const optional = ListingAttribute(
      key: 'mileage_km',
      labelEn: 'Mileage',
      labelAr: 'المسافة',
      type: ListingAttributeType.integer,
      isRequired: false,
    );
    const requiredYear = ListingAttribute(
      key: 'year',
      labelEn: 'Year',
      labelAr: 'السنة',
      type: ListingAttributeType.integer,
    );

    expect(ListingInput.attributeIssue(optional, ''), isNull);
    expect(ListingInput.encodeAttribute(optional, '12000'), 12000);
    expect(
      ListingInput.attributeIssue(requiredYear, ''),
      ListingFieldIssue.attributeRequired,
    );
    expect(ListingInput.encodeAttribute(requiredYear, ''), isNull);
  });

  test('the consent switch is gray when off and green when on', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final thumb = theme.switchTheme.thumbColor;
      final track = theme.switchTheme.trackColor;
      expect(thumb, isNotNull);
      expect(track, isNotNull);
      expect(thumb!.resolve({WidgetState.selected}), AppColors.controlThumb);
      expect(thumb.resolve(const <WidgetState>{}), AppColors.controlThumb);
      expect(track!.resolve({WidgetState.selected}), AppColors.controlActive);
      expect(track.resolve(const <WidgetState>{}), AppColors.controlInactive);
    }
  });

  test('blocking and unblocking a person is recorded for the caller', () async {
    final chat = ScriptedChatRepository(selfId: 'user-1');
    expect(await chat.isBlocked('user-2'), isFalse);
    await chat.blockUser('user-2');
    expect(await chat.isBlocked('user-2'), isTrue);
    expect(
      chat.startDirectChat(userId: 'user-2'),
      throwsA(
        isA<ChatFailure>().having(
          (error) => error.message,
          'message',
          'user_blocked',
        ),
      ),
    );
    await chat.unblockUser('user-2');
    expect(await chat.isBlocked('user-2'), isFalse);
  });

  testWidgets('a guest does not see delete account', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menu-delete-account')), findsNothing);
    expect(find.text('Account Settings'), findsNothing);
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menu-delete-account')), findsNothing);
    expect(find.text('My Listings'), findsNothing);
  });

  testWidgets('delete account asks for the password and signs out', (
    tester,
  ) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);

    await pumpApp(tester, authRepository: auth);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('sign-out-button'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('menu-delete-account'))).dy,
      ),
    );
    await tester.tap(find.byKey(const Key('menu-delete-account')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('delete-account-password')),
      '12345678',
    );
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('delete-account-progress')), findsNothing);
    expect(auth.deletedPasswords, ['12345678']);
    expect(auth.signOutCount, 1);
  });

  testWidgets('phone consent is a switch', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('ar')],
        home: Scaffold(
          body: ListingPhoneField(
            dialCode: '+965',
            national: TextEditingController(),
            consent: true,
            onConsent: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('phone-consent')), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    final enabled = tester.widget<Switch>(find.byType(Switch));
    expect(enabled.value, isTrue);
    final track = Theme.of(
      tester.element(find.byType(Switch)),
    ).switchTheme.trackColor;
    expect(track?.resolve({WidgetState.selected}), AppColors.controlActive);
    expect(track?.resolve({}), AppColors.controlInactive);
  });

  testWidgets('a direct chat can block the other person', (tester) async {
    final auth = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada Lovelace',
        username: 'ada',
        preferredLanguage: 'en',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(auth.dispose);
    final chat = ScriptedChatRepository(
      selfId: 'user-1',
      conversations: [
        ChatSummary(
          id: 'direct',
          title: 'Noura',
          updatedAt: DateTime.utc(2026, 4, 1),
          peerId: 'user-2',
          preview: 'Hello',
        ),
      ],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      chatRepository: chat,
      initialLocation: AppRoutes.conversationPath('direct'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-block')));
    await tester.pumpAndSettle();
    expect(chat.blockedIds, isNot(contains('user-2')));
    await tester.tap(find.byKey(const Key('chat-block-confirm')));
    await tester.pumpAndSettle();

    expect(chat.blockedIds, contains('user-2'));
    expect(find.byKey(const Key('chat-blocked')), findsOneWidget);
    expect(find.byKey(const Key('chat-message')), findsNothing);
  });
}
