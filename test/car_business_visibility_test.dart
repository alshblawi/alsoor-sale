import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/car_businesses/domain/car_business.dart';

CarBusiness sample({
  String name = CarBusiness.unfinishedName,
  String status = 'active',
  CarBusinessKind kind = CarBusinessKind.dealership,
  CarBusinessApproval approval = CarBusinessApproval.notRequired,
  String? phone,
}) {
  return CarBusiness(
    id: 'business',
    ownerId: 'owner',
    kind: kind,
    slug: 'cb-owner',
    name: name,
    description: '',
    status: status,
    approval: approval,
    phone: phone,
  );
}

void main() {
  test('an unfinished active dealership stays in the public directory', () {
    final business = sample();
    expect(business.isPublic, isTrue);
    expect(business.profileReady, isFalse);
    expect(business.displayName, isEmpty);
    expect(business.publicName('ar'), 'مكتب سيارات');
    expect(business.publicName('en'), 'Car dealership');
    expect(business.matchesQuery(''), isTrue);
    expect(business.matchesQuery('مكتب سيارات'), isTrue);
    expect(business.matchesQuery('dealership'), isTrue);
    expect(business.matchesQuery('وكالة'), isFalse);
  });

  test('each business type keeps its own public label', () {
    expect(
      sample(
        kind: CarBusinessKind.agency,
        approval: CarBusinessApproval.approved,
      ).publicName('ar'),
      'وكالة سيارات',
    );
    expect(
      sample(kind: CarBusinessKind.rental).publicName('en'),
      'Car rental office',
    );
    expect(sample(name: 'ALSOOR Motors').publicName('ar'), 'ALSOOR Motors');
    expect(sample(name: 'ALSOOR Motors').matchesQuery('alsoor'), isTrue);
  });

  test('suspended, rejected, and unapproved businesses stay hidden', () {
    expect(sample(status: 'suspended').isPublic, isFalse);
    expect(
      sample(
        kind: CarBusinessKind.agency,
        approval: CarBusinessApproval.pending,
      ).isPublic,
      isFalse,
    );
    expect(
      sample(
        kind: CarBusinessKind.agency,
        approval: CarBusinessApproval.rejected,
      ).isPublic,
      isFalse,
    );
    expect(
      sample(
        kind: CarBusinessKind.agency,
        approval: CarBusinessApproval.approved,
      ).isPublic,
      isTrue,
    );
    expect(
      sample(kind: CarBusinessKind.rental, status: 'active').isPublic,
      isTrue,
    );
  });

  test(
    'business phones keep a real calling code and show the local number',
    () {
      expect(normalizeCarBusinessPhone('+965 5000 0000'), '+96550000000');
      expect(normalizeCarBusinessPhone('+96512345678'), '+96512345678');
      expect(normalizeCarBusinessPhone('96512345678'), '+96512345678');
      expect(normalizeCarBusinessPhone('0096512345678'), '+96512345678');
      expect(normalizeCarBusinessPhone('12345678'), '+96512345678');
      expect(normalizeCarBusinessPhone('١٢٣٤٥٦٧٨'), '+96512345678');
      expect(normalizeCarBusinessPhone('  '), isNull);
      expect(normalizeCarBusinessPhone(null), isNull);
      expect(
        normalizeCarBusinessPhone(normalizeCarBusinessPhone('+96512345678')),
        '+96512345678',
      );
      expect(localCarBusinessPhone('+965 12345678'), '12345678');
      expect(localCarBusinessPhone('12345678'), '12345678');
      expect(localCarBusinessPhone('96512345678'), '12345678');
      expect(localCarBusinessPhone('0096512345678'), '12345678');
      expect(dialCarBusinessPhone('12345678'), '+96512345678');
      expect(whatsAppCarBusinessPhone('+96512345678'), '96512345678');
      expect(normalizeCarBusinessPhone('+966512345678'), '+966512345678');
      expect(localCarBusinessPhone('+966512345678'), '512345678');
      expect(dialCarBusinessPhone('00966512345678'), '+966512345678');
      expect(
        normalizeCarBusinessPhone('512345678', existing: '+966512345678'),
        '+966512345678',
      );
      expect(normalizeCarBusinessPhone('+441234567890'), '+441234567890');
      expect(localCarBusinessPhone('+441234567890'), '+441234567890');
      expect(() => normalizeCarBusinessPhone('123'), throwsStateError);
      expect(() => normalizeCarBusinessPhone('+9651234'), throwsStateError);
    },
  );

  test('an edit sends only the field the owner changed', () {
    const loaded = CarBusinessEditDraft(
      name: 'ALSOOR Motors',
      description: 'Showroom',
      phone: '12345678',
      location: 'Kuwait City',
    );
    final nameOnly = carBusinessEditPatch(
      loaded: loaded,
      edited: const CarBusinessEditDraft(
        name: 'North Motors',
        description: 'Showroom',
        phone: '12345678',
        location: 'Kuwait City',
      ),
    );
    expect(nameOnly.name, 'North Motors');
    expect(nameOnly.phone, isNull);
    expect(nameOnly.clearPhone, isFalse);
    expect(nameOnly.description, isNull);
    expect(nameOnly.location, isNull);
    expect(
      carBusinessEditPatch(
        loaded: loaded,
        edited: const CarBusinessEditDraft(
          name: 'ALSOOR Motors',
          description: 'Showroom',
          phone: '87654321',
          location: 'Kuwait City',
        ),
      ).phone,
      '87654321',
    );
    expect(
      carBusinessEditPatch(
        loaded: loaded,
        edited: const CarBusinessEditDraft(
          name: 'ALSOOR Motors',
          description: 'Updated',
          phone: '12345678',
          location: 'Kuwait City',
        ),
      ).description,
      'Updated',
    );
    expect(
      carBusinessEditPatch(
        loaded: loaded,
        edited: const CarBusinessEditDraft(
          name: 'ALSOOR Motors',
          description: 'Showroom',
          phone: '',
          location: 'Kuwait City',
        ),
      ).clearPhone,
      isTrue,
    );
    expect(
      carBusinessEditPatch(loaded: loaded, edited: loaded).hasChanges,
      isFalse,
    );
    expect(
      () => carBusinessEditPatch(
        loaded: loaded,
        edited: const CarBusinessEditDraft(
          name: '',
          description: 'Showroom',
          phone: '12345678',
          location: 'Kuwait City',
        ),
      ),
      throwsStateError,
    );
  });

  test('a removed business leaves the public directory', () {
    final removed = CarBusiness(
      id: 'business',
      ownerId: 'owner',
      kind: CarBusinessKind.dealership,
      slug: 'cb-owner',
      name: 'ALSOOR Motors',
      description: '',
      status: 'active',
      approval: CarBusinessApproval.notRequired,
      deletedAt: DateTime.utc(2026, 11, 24),
    );
    expect(removed.isPublic, isFalse);
    expect(sample().isPublic, isTrue);
  });

  test('save errors name the permission and field that failed', () {
    expect(
      carBusinessSaveError('save_rejected', 'ar'),
      'تعذر حفظ النشاط. هذا الحساب غير مسموح له بتعديل هذا السجل.',
    );
    expect(
      carBusinessSaveError(
        'PostgrestException(message: permission denied for column updated_at, code: 42501)',
        'ar',
      ),
      'تعذر حفظ النشاط. هذا الحساب غير مسموح له بتعديل هذا السجل.',
    );
    expect(
      carBusinessSaveError('car_businesses_location_check', 'en'),
      'The location must be 160 characters or fewer.',
    );
    expect(
      () => carBusinessEditPatch(
        loaded: const CarBusinessEditDraft(
          name: 'ALSOOR Motors',
          description: '',
          phone: '',
          location: '',
        ),
        edited: CarBusinessEditDraft(
          name: 'ALSOOR Motors',
          description: '',
          phone: '',
          location: 'x' * 161,
        ),
      ),
      throwsStateError,
    );
  });
}
