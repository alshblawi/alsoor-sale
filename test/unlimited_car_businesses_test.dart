import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:foursale_pro/features/car_businesses/presentation/owned_businesses_section.dart';

CarBusiness business({
  required String id,
  required CarBusinessKind kind,
  required String name,
}) {
  return CarBusiness(
    id: id,
    ownerId: 'owner-1',
    kind: kind,
    slug: 'cb-$id',
    name: name,
    description: '',
    status: 'active',
    approval: kind == CarBusinessKind.agency
        ? CarBusinessApproval.approved
        : CarBusinessApproval.notRequired,
  );
}

void main() {
  test('official agencies sit directly under digital stores', () {
    final profile = File(
      'lib/features/profile/presentation/profile_screen.dart',
    ).readAsStringSync();
    final stores = profile.indexOf("Key('profile-row-stores')");
    final agencies = profile.indexOf("Key('profile-row-agencies')");
    expect(stores, greaterThan(0));
    expect(agencies, greaterThan(stores));
    expect(profile.indexOf("Key('profile-row-agencies')", agencies + 1), -1);
    final between = profile.substring(
      stores + "Key('profile-row-stores')".length,
      agencies,
    );
    expect(between.contains("Key('profile-row-"), isFalse);
    final website = File(
      'website/src/components/admin-account-links.tsx',
    ).readAsStringSync();
    expect(
      website.indexOf('/account/car-business/admin'),
      greaterThan(website.indexOf('/account/store/admin')),
    );
    final account = File('website/src/app/account/page.tsx').readAsStringSync();
    expect(
      account.indexOf('وكالات السيارات'),
      greaterThan(account.indexOf('المتاجر الرقمية')),
    );
    expect(account.indexOf('Official Car Agencies'), greaterThan(0));
  });

  test('public directories keep every business of one owner', () {
    final rows = [
      business(id: 'd1', kind: CarBusinessKind.dealership, name: 'مكتب السيارات الأول'),
      business(id: 'd2', kind: CarBusinessKind.dealership, name: 'مكتب السيارات الثاني'),
      business(id: 'a1', kind: CarBusinessKind.agency, name: 'وكالة السيارات الأولى'),
      business(id: 'r1', kind: CarBusinessKind.rental, name: 'مكتب تأجير السيارات'),
    ];
    final visible = rows.where((row) => row.isPublic && row.matchesQuery('')).toList();
    expect(visible.map((row) => row.id), ['d1', 'd2', 'a1', 'r1']);
    expect(visible.map((row) => row.ownerId).toSet(), {'owner-1'});
    expect(rows.first.managementTitle('ar'), 'إدارة المكتب');
    expect(rows[2].managementTitle('ar'), 'إدارة الوكالة');
    expect(rows[3].managementTitle('ar'), 'إدارة مكتب التأجير');
    expect(ownedBusinessesTitle('ar'), 'إدارة أنشطتي');
    expect(ownedBusinessesTitle('en'), 'My businesses');
    expect(
      AppRoutes.noticePath(entityType: 'car_business', entityId: 'biz-1'),
      '/menu/car-business?id=biz-1',
    );
    expect(
      AppRoutes.noticePath(entityType: 'car_business', entityId: 'biz-2'),
      isNot(AppRoutes.noticePath(entityType: 'car_business', entityId: 'biz-1')),
    );
  });

  testWidgets('owned businesses stay separate and centered', (tester) async {
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OwnedBusinessesSection(
            businesses: [
              business(id: 'd1', kind: CarBusinessKind.dealership, name: 'مكتب السيارات الأول'),
              business(id: 'd2', kind: CarBusinessKind.dealership, name: 'مكتب السيارات الثاني'),
            ],
            onOpen: (row) => opened.add(row.id),
          ),
        ),
      ),
    );
    expect(find.text('My businesses'), findsOneWidget);
    expect(find.text('مكتب السيارات الأول'), findsOneWidget);
    expect(find.text('مكتب السيارات الثاني'), findsOneWidget);
    expect(find.text('Manage office'), findsNWidgets(2));
    expect(find.textContaining('-'), findsNothing);
    await tester.tap(find.text('Manage office').first);
    expect(opened, ['d1']);
    final title = tester.widget<Text>(find.text('My businesses'));
    expect(title.textAlign, TextAlign.center);
    final button = tester.widget<Text>(find.text('Manage office').first);
    expect(button.textAlign, TextAlign.center);
  });
}
