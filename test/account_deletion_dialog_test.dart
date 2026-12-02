import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/localization/generated/app_localizations.dart';
import 'package:foursale_pro/core/theme/app_theme.dart';
import 'package:foursale_pro/features/account/presentation/delete_account_dialog.dart';
import 'package:foursale_pro/features/auth/application/auth_controller.dart';
import 'package:foursale_pro/features/auth/domain/auth_failure.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';

import 'helpers/scripted_auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the follow-up migration keeps one deletion path', () {
    final sql = File(
      'supabase/migrations/20261113230000_account_deletion_single_path.sql',
    ).readAsStringSync().toLowerCase();
    final appFunction = sql.split('function public.delete_own_account').last;
    expect(sql, contains('account_is_admin'));
    expect(sql, contains('owns_company'));
    expect(sql, contains('storage.allow_delete_query'));
    expect(sql, contains('not v_reassign'));
    expect(appFunction, isNot(contains('delete from storage.objects')));
    expect(sql, isNot(contains('disable row level security')));
    expect(
      sql.indexOf('account_is_admin'),
      lessThan(sql.indexOf('update public.listings')),
    );
    expect(
      sql.indexOf('owns_company'),
      lessThan(sql.indexOf('update public.listings')),
    );
    expect(
      sql,
      contains(
        'grant execute on function public.delete_own_account(text) to authenticated',
      ),
    );
  });

  testWidgets('a company owner is refused and the account stays signed in', (
    tester,
  ) async {
    final repository = RestoredSessionRepository(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(repository.dispose);
    repository.deleteAccountFailure = const AuthFailure(
      AuthFailureKind.unknown,
      message: 'owns_company',
    );
    final auth = AuthController(repository);
    addTearDown(auth.dispose);
    await _pump(tester, auth);

    await tester.tap(find.byKey(const Key('open-delete')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('delete-account-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pump();
    await tester.pump();

    expect(find.text('هذا الحساب يملك شركة، لذلك لم يُحذف.'), findsOneWidget);
    expect(find.text('تم حذف الحساب.'), findsNothing);
    expect(repository.deletedPasswords, isEmpty);
    expect(repository.signOutCount, 0);
    expect(auth.isSignedIn, isTrue);
  });

  testWidgets('success is shown only after deletion and the session ends', (
    tester,
  ) async {
    final repository = _SlowDelete(
      profile: const UserProfile(
        id: 'user-1',
        displayName: 'Ada',
        username: 'ada',
        preferredLanguage: 'ar',
        status: 'active',
        suspendedUntil: null,
      ),
    );
    addTearDown(repository.dispose);
    final auth = AuthController(repository);
    addTearDown(auth.dispose);
    await _pump(tester, auth);

    await tester.tap(find.byKey(const Key('open-delete')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('delete-account-password')),
      'secret',
    );
    await tester.tap(find.byKey(const Key('delete-account-confirm')));
    await tester.pump();
    expect(find.byKey(const Key('delete-account-progress')), findsOneWidget);
    expect(find.text('تم حذف الحساب.'), findsNothing);

    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();
    expect(find.byKey(const Key('delete-account-progress')), findsNothing);
    expect(find.text('تم حذف الحساب.'), findsOneWidget);
    expect(repository.deletedPasswords, ['secret']);
    expect(repository.signOutCount, 1);
    expect(auth.isSignedIn, isFalse);
  });
}

class _SlowDelete extends RestoredSessionRepository {
  _SlowDelete({required super.profile});

  @override
  Future<void> deleteAccount({required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await super.deleteAccount(password: password);
  }
}

Future<void> _pump(WidgetTester tester, AuthController auth) {
  return tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      theme: AppTheme.light(const Locale('ar')),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            key: const Key('open-delete'),
            onPressed: () => confirmDeleteAccount(context, auth),
            child: const Text('delete'),
          ),
        ),
      ),
    ),
  );
}
