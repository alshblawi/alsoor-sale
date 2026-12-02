import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/admin/domain/registration_counter.dart';
import 'package:foursale_pro/features/admin/domain/simulated_catalog.dart';
import 'package:foursale_pro/features/admin/domain/simulated_deletion.dart';
import 'package:foursale_pro/features/categories/domain/ad_category.dart';

void main() {
  test('administrative baseline counts a new Flutter verification once', () {
    final ledger = RegistrationLedger();
    expect(ledger.displayed, administrativeBaseline);
    expect(flutterSignupChannel, 'flutter');
    expect(
      ledger.record(
        userId: 'app-user',
        channel: flutterSignupChannel,
        confirmed: true,
        existedBefore: false,
      ),
      administrativeBaseline + 1,
    );
    expect(
      ledger.record(
        userId: 'app-user',
        channel: flutterSignupChannel,
        confirmed: true,
        existedBefore: false,
      ),
      isNull,
    );
    expect(
      ledger.record(
        userId: 'web-user',
        channel: websiteSignupChannel,
        confirmed: true,
        existedBefore: false,
      ),
      isNull,
    );
    expect(
      ledger.record(
        userId: 'pending',
        channel: flutterSignupChannel,
        confirmed: false,
        existedBefore: false,
      ),
      isNull,
    );
    expect(
      ledger.record(
        userId: 'existing',
        channel: flutterSignupChannel,
        confirmed: true,
        existedBefore: true,
      ),
      isNull,
    );
    expect(ledger.displayed, administrativeBaseline + 1);
    expect(ledger.flutterVerified, 1);
  });

  test('each main category has 600 text-only sample records', () {
    expect(
      simulatedCategories.map((spec) => spec.slug).toList(),
      AdCategory.classified.map((category) => category.slug).toList(),
    );
    final phone = RegExp(r'\+(965|966|971|974|973|968)\d');
    final titles = <String>{};
    for (final spec in simulatedCategories) {
      final drafts = simulatedDrafts(spec.slug);
      expect(drafts, hasLength(simulatedSampleCount));
      expect(spec.kinds, hasLength(simulatedKindCount));
      for (final draft in drafts) {
        expect(draft.titleAr.startsWith('نموذج توضيحي'), isTrue);
        expect(draft.titleEn.startsWith('Sample listing'), isTrue);
        expect(draft.descriptionAr, contains(simulatedDisclaimerAr));
        expect(draft.descriptionEn, contains(simulatedDisclaimerEn));
        expect(draft.titleAr.length, inInclusiveRange(3, 120));
        expect(draft.priceKwd, greaterThan(0));
        expect(draft.hasImages, isFalse);
        expect(draft.chatEnabled, isFalse);
        expect(draft.contactPhone, isNull);
        expect(phone.hasMatch(draft.titleAr), isFalse);
        expect(phone.hasMatch(draft.titleEn), isFalse);
        expect(phone.hasMatch(draft.descriptionAr), isFalse);
        expect(phone.hasMatch(draft.descriptionEn), isFalse);
        expect(titles.add('${draft.category}:${draft.titleAr}'), isTrue);
      }
    }
  });

  test('select all and bulk deletion ignore genuine listings', () {
    const rows = [
      SimulatedRow(id: 'sample-1', simulated: true),
      SimulatedRow(id: 'genuine-1', simulated: false),
      SimulatedRow(id: 'sample-2', simulated: true),
    ];
    expect(SimulatedDeletion.selectAll(rows), {'sample-1', 'sample-2'});
    expect(
      SimulatedDeletion.idsForDeletion(
        rows: rows,
        selected: {'sample-2'},
      ),
      ['sample-2'],
    );
    expect(
      () => SimulatedDeletion.idsForDeletion(
        rows: rows,
        selected: {'genuine-1'},
      ),
      throwsStateError,
    );
    expect(
      () => SimulatedDeletion.idsForDeletion(
        rows: rows,
        selected: {'sample-1', 'genuine-1'},
      ),
      throwsStateError,
    );
  });
}
