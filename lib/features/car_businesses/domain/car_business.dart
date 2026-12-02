import '../../../core/format/english_digits.dart';
import '../../listings/domain/listing_input.dart';

/// A dealership is public while it is active. An agency is public only
/// after an administrator approves it.
enum CarBusinessKind { dealership, agency, rental }

enum CarBusinessApproval { notRequired, pending, approved, rejected }

class CarBusiness {
  const CarBusiness({
    required this.id,
    required this.ownerId,
    required this.kind,
    required this.slug,
    required this.name,
    required this.description,
    required this.status,
    required this.approval,
    this.logoUrl,
    this.logoPath,
    this.phone,
    this.location,
    this.deletedAt,
    this.ownerNumber,
  });

  final String id;
  final String ownerId;
  final CarBusinessKind kind;
  final String slug;
  final String name;
  final String description;
  final String status;
  final CarBusinessApproval approval;
  final String? logoUrl;
  final String? logoPath;
  final String? phone;
  final String? location;

  /// Set when an administrator removes the business. The row stays so it can
  /// be restored, and the owner's listings stay linked.
  final DateTime? deletedAt;

  /// Visible profile number. Never a user id.
  final int? ownerNumber;

  /// Stored when an administrator creates the row before the owner names it.
  /// Public pages replace this value with a temporary label.
  static const unfinishedName = 'setup-pending';

  bool get profileReady => name.trim() != unfinishedName;

  /// The owner form stays blank until a real name is saved.
  String get displayName => profileReady ? name.trim() : '';

  /// Name shown on public cards. An unfinished business keeps a clear label.
  String publicName(String languageCode) {
    if (profileReady) return name.trim();
    final english = languageCode == 'en';
    return switch (kind) {
      CarBusinessKind.dealership => english ? 'Car dealership' : 'مكتب سيارات',
      CarBusinessKind.agency =>
        english ? 'Official car agency' : 'وكالة سيارات',
      CarBusinessKind.rental =>
        english ? 'Car rental office' : 'مكتب تأجير سيارات',
    };
  }

  /// Empty search matches every eligible business. A typed name matches the
  /// stored name and the temporary labels in both languages.
  bool matchesQuery(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final haystack = [
      name,
      publicName('ar'),
      publicName('en'),
    ].join('\n').toLowerCase();
    return haystack.contains(needle);
  }

  String kindLabel(String languageCode) {
    final english = languageCode == 'en';
    return switch (kind) {
      CarBusinessKind.dealership =>
        english ? 'Car dealership' : 'مكتب سيارات',
      CarBusinessKind.agency =>
        english ? 'Official car agency' : 'وكالة سيارات',
      CarBusinessKind.rental =>
        english ? 'Car rental office' : 'مكتب تأجير سيارات',
    };
  }

  String managementTitle(String languageCode) {
    final english = languageCode == 'en';
    return switch (kind) {
      CarBusinessKind.dealership =>
        english ? 'Manage office' : 'إدارة المكتب',
      CarBusinessKind.agency => english ? 'Manage agency' : 'إدارة الوكالة',
      CarBusinessKind.rental =>
        english ? 'Manage rental office' : 'إدارة مكتب التأجير',
    };
  }

  /// Active dealerships and rental offices are public before the owner adds a
  /// name, logo, or cars. Agencies stay hidden until they are approved.
  bool get isPublic =>
      deletedAt == null &&
      status == 'active' &&
      (kind == CarBusinessKind.dealership ||
          kind == CarBusinessKind.rental ||
          approval == CarBusinessApproval.approved);

  static CarBusinessKind? kindFrom(String? value) {
    return switch (value) {
      'dealership' || 'dealerships' => CarBusinessKind.dealership,
      'agency' || 'agencies' => CarBusinessKind.agency,
      'rental' || 'rentals' => CarBusinessKind.rental,
      _ => null,
    };
  }

  static String kindValue(CarBusinessKind kind) => switch (kind) {
    CarBusinessKind.dealership => 'dealership',
    CarBusinessKind.agency => 'agency',
    CarBusinessKind.rental => 'rental',
  };

  static String kindName(CarBusinessKind kind) => switch (kind) {
    CarBusinessKind.dealership => 'dealerships',
    CarBusinessKind.agency => 'agencies',
    CarBusinessKind.rental => 'rentals',
  };
}

/// Values shown in the owner form. Phone and the unfinished name are the
/// display values, not the raw database strings.
class CarBusinessEditDraft {
  const CarBusinessEditDraft({
    required this.name,
    required this.description,
    required this.phone,
    required this.location,
    this.removeLogo = false,
    this.replaceLogo = false,
  });

  final String name;
  final String description;
  final String phone;
  final String location;
  final bool removeLogo;
  final bool replaceLogo;
}

/// Fields that differ from the loaded record. Absent fields are left stored.
class CarBusinessEditPatch {
  const CarBusinessEditPatch({
    this.name,
    this.description,
    this.phone,
    this.location,
    this.clearDescription = false,
    this.clearPhone = false,
    this.clearLocation = false,
    this.removeLogo = false,
    this.replaceLogo = false,
  });

  final String? name;
  final String? description;
  final String? phone;
  final String? location;
  final bool clearDescription;
  final bool clearPhone;
  final bool clearLocation;
  final bool removeLogo;
  final bool replaceLogo;

  bool get changesStoredText =>
      name != null ||
      description != null ||
      phone != null ||
      location != null ||
      clearDescription ||
      clearPhone ||
      clearLocation;

  bool get hasChanges => changesStoredText || removeLogo || replaceLogo;
}

/// An empty optional field is a clear only when the loaded form showed a value.
/// The business name is required.
CarBusinessEditPatch carBusinessEditPatch({
  required CarBusinessEditDraft loaded,
  required CarBusinessEditDraft edited,
}) {
  final name = edited.name.trim();
  if (name.length < 2 ||
      name.length > 80 ||
      name == CarBusiness.unfinishedName) {
    throw StateError('name_invalid');
  }
  final description = edited.description.trim();
  if (description.length > 2000) throw StateError('description_invalid');
  final loadedDescription = loaded.description.trim();
  final phone = edited.phone.trim();
  final loadedPhone = loaded.phone.trim();
  final location = edited.location.trim();
  if (location.length > 160) throw StateError('location_invalid');
  final loadedLocation = loaded.location.trim();
  final replaceLogo = edited.replaceLogo;
  return CarBusinessEditPatch(
    name: name == loaded.name.trim() ? null : name,
    description: description == loadedDescription || description.isEmpty
        ? null
        : description,
    clearDescription: description.isEmpty && loadedDescription.isNotEmpty,
    phone: phone == loadedPhone || phone.isEmpty ? null : phone,
    clearPhone: phone.isEmpty && loadedPhone.isNotEmpty,
    location: location == loadedLocation || location.isEmpty ? null : location,
    clearLocation: location.isEmpty && loadedLocation.isNotEmpty,
    replaceLogo: replaceLogo,
    removeLogo: !replaceLogo && edited.removeLogo,
  );
}

bool carBusinessEditDirty({
  required CarBusinessEditDraft loaded,
  required CarBusinessEditDraft edited,
}) {
  try {
    return carBusinessEditPatch(loaded: loaded, edited: edited).hasChanges;
  } on StateError {
    return edited.name.trim() != loaded.name.trim() ||
        edited.description.trim() != loaded.description.trim() ||
        edited.phone.trim() != loaded.phone.trim() ||
        edited.location.trim() != loaded.location.trim() ||
        edited.removeLogo ||
        edited.replaceLogo;
  }
}

class CarBusinessListing {
  const CarBusinessListing({
    required this.id,
    required this.title,
    required this.status,
    this.description = '',
    this.priceKwd,
    this.condition,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String status;
  final String description;
  final num? priceKwd;

  /// Stored condition. Public cards hide values that are not a real
  /// vehicle condition, including the database default `not_applicable`.
  final String? condition;
  final String? imageUrl;
}

const duplicateCarBusinessOwnerAr =
    'هذا المستخدم لديه مكتب أو وكالة مسجلة بالفعل';
const duplicateCarBusinessOwnerEn =
    'This user already has a registered dealership, agency, or rental office.';

String duplicateCarBusinessOwnerMessage(String languageCode) =>
    languageCode == 'en'
    ? duplicateCarBusinessOwnerEn
    : duplicateCarBusinessOwnerAr;

/// A person may own any number of dealerships, agencies, and rental offices.
bool blocksAnotherCarBusiness({
  String? ownedBusinessId,
  String? editingBusinessId,
}) {
  return identical(ownedBusinessId, editingBusinessId) &&
      ownedBusinessId == '\u0000';
}

bool isDuplicateCarBusinessError(Object error) {
  final text = '$error';
  return text.contains('owner_has_business') ||
      text.contains('car_business_exists') ||
      text.contains('car_businesses_owner_id_key') ||
      text.contains('23505');
}

class CarBusinessLogoException implements Exception {
  const CarBusinessLogoException(this.business, this.cause);

  final CarBusiness business;
  final Object cause;

  @override
  String toString() => 'logo_failed';
}

/// Shown only after the database returns the new business id.
String createdCarBusinessMessage(CarBusinessKind kind, String languageCode) {
  final english = languageCode == 'en';
  return switch (kind) {
    CarBusinessKind.dealership =>
      english
          ? 'The car dealership was created successfully.'
          : 'تم إنشاء مكتب السيارات بنجاح',
    CarBusinessKind.rental =>
      english
          ? 'The car rental office was created successfully.'
          : 'تم إنشاء مكتب تأجير السيارات بنجاح',
    CarBusinessKind.agency =>
      english
          ? 'The official car agency was created successfully.'
          : 'تم إنشاء وكالة السيارات بنجاح',
  };
}

final RegExp _e164Phone = RegExp(r'^\+[1-9]\d{6,14}$');

/// Stores one E.164 value. A bare national number uses Kuwait because new
/// records have no country column. A number that already carries a GCC calling
/// code keeps that country, including when [existing] is the stored value and
/// the field contains only its national digits.
String? normalizeCarBusinessPhone(String? value, {String? existing}) {
  final compact = _compactPhone(value);
  if (compact == null) return null;
  if (compact.startsWith('+')) return _internationalPhone(compact);
  final digits = GccPhone.digits(compact);
  if (digits.isEmpty) throw StateError('phone_invalid');
  final coded = GccPhone.split('+$digits');
  if (coded != null &&
      digits.length == coded.dial.length - 1 + coded.national.length) {
    return '+$digits';
  }
  final prior = _storedInternational(existing);
  final priorSplit = prior == null ? null : GccPhone.split(prior);
  if (priorSplit != null && digits.length == priorSplit.national.length) {
    return '${priorSplit.dial}$digits';
  }
  if (digits.length == GccPhone.lengths['+965']) return '+965$digits';
  throw StateError('phone_invalid');
}

/// National digits when a known calling code is present. Other valid numbers
/// stay complete so an unknown prefix is not removed.
String? localCarBusinessPhone(String? value) {
  final dial = dialCarBusinessPhone(value);
  if (dial == null) return null;
  return GccPhone.split(dial)?.national ?? dial;
}

/// Full international number for calls and WhatsApp.
String? dialCarBusinessPhone(String? value) {
  try {
    return normalizeCarBusinessPhone(value);
  } on StateError {
    return null;
  }
}

String? whatsAppCarBusinessPhone(String? value) {
  final dial = dialCarBusinessPhone(value);
  if (dial == null) return null;
  return dial.replaceAll('+', '');
}

String? _compactPhone(String? value) {
  final compact = toEnglishDigits(
    value ?? '',
  ).replaceAll(RegExp(r'[\s().-]'), '');
  if (compact.isEmpty) return null;
  if (compact.startsWith('00')) return '+${compact.substring(2)}';
  return compact;
}

String? _storedInternational(String? value) {
  final compact = _compactPhone(value);
  if (compact == null || !compact.startsWith('+')) return null;
  try {
    return _internationalPhone(compact);
  } on StateError {
    return null;
  }
}

String _internationalPhone(String compact) {
  final candidate = '+${GccPhone.digits(compact)}';
  if (!_e164Phone.hasMatch(candidate)) throw StateError('phone_invalid');
  final startsGcc = GccPhone.lengths.keys.any(candidate.startsWith);
  if (startsGcc && GccPhone.split(candidate) == null) {
    throw StateError('phone_invalid');
  }
  return candidate;
}

String carBusinessSaveError(Object error, String languageCode) {
  if (error is CarBusinessLogoException || '$error'.contains('logo_failed')) {
    return languageCode == 'en'
        ? 'The business was saved, but the logo could not be uploaded.'
        : 'تم حفظ النشاط، وتعذر رفع الشعار.';
  }
  final text = '$error';
  final english = languageCode == 'en';
  if (text.contains('phone_invalid') || text.contains('car_businesses_phone_check')) {
    return english
        ? 'Enter a local number such as 12345678, or a full international number.'
        : 'أدخل الرقم المحلي مثل 12345678، أو الرقم الدولي كاملاً.';
  }
  if (text.contains('location_invalid') ||
      text.contains('car_businesses_location_check')) {
    return english
        ? 'The location must be 160 characters or fewer.'
        : 'الموقع يجب ألا يزيد عن 160 حرفاً.';
  }
  if (text.contains('logo_type') || text.contains('logo_too_large')) {
    return english
        ? 'Use a JPEG, PNG, or WebP logo under 8 MB.'
        : 'استخدم شعاراً بصيغة JPEG أو PNG أو WebP وأصغر من 8 ميغابايت.';
  }
  if (text.contains('admin_required')) {
    return english
        ? 'Only an administrator can create a car business.'
        : 'إنشاء النشاط متاح للمسؤول فقط.';
  }
  if (text.contains('save_rejected') ||
      text.contains('row-level security') ||
      text.contains('permission denied') ||
      text.contains('42501')) {
    return english
        ? 'This account is not allowed to update that business.'
        : 'تعذر حفظ النشاط. هذا الحساب غير مسموح له بتعديل هذا السجل.';
  }
  if (text.contains('agency_pending')) {
    return english
        ? 'The agency was created and still needs approval before it appears publicly.'
        : 'تم إنشاء الوكالة، وتحتاج إلى موافقة قبل ظهورها للعموم.';
  }
  if (text.contains('owner_not_found') || text.contains('owner_required')) {
    return english
        ? 'That profile number was not found.'
        : 'رقم المستخدم غير موجود.';
  }
  if (text.contains('owner_unavailable')) {
    return english
        ? 'That account cannot own a business.'
        : 'لا يمكن تعيين هذا الحساب مالكاً.';
  }
  if (text.contains('name_invalid') || text.contains('description_invalid')) {
    return english
        ? 'Check the business name and description.'
        : 'تحقق من اسم النشاط والنبذة.';
  }
  return english ? 'The business could not be saved.' : 'تعذر حفظ النشاط.';
}

class CarBusinessCopy {
  const CarBusinessCopy({
    required this.cars,
    required this.usedCars,
    required this.newCars,
    required this.dealerships,
    required this.agencies,
    required this.rentals,
    required this.search,
    required this.empty,
    required this.profileEmpty,
    required this.manage,
    required this.name,
    required this.description,
    required this.phone,
    required this.owner,
    required this.logo,
    required this.save,
    required this.saved,
    required this.kind,
    required this.dealership,
    required this.agency,
    required this.rental,
    required this.pending,
    required this.approved,
    required this.rejected,
    required this.companyRequired,
    required this.signIn,
    required this.addCar,
    required this.edit,
    required this.delete,
    required this.deleteConfirm,
    required this.official,
    required this.notFound,
    required this.carsOnly,
    required this.approve,
    required this.reject,
  });

  final String cars;
  final String usedCars;
  final String newCars;
  final String dealerships;
  final String agencies;
  final String rentals;
  final String search;
  final String empty;
  final String profileEmpty;
  final String manage;
  final String name;
  final String description;
  final String phone;
  final String owner;
  final String logo;
  final String save;
  final String saved;
  final String kind;
  final String dealership;
  final String agency;
  final String rental;
  final String pending;
  final String approved;
  final String rejected;
  final String companyRequired;
  final String signIn;
  final String addCar;
  final String edit;
  final String delete;
  final String deleteConfirm;
  final String official;
  final String notFound;
  final String carsOnly;
  final String approve;
  final String reject;

  static CarBusinessCopy of(String languageCode) {
    if (languageCode == 'en') return english;
    return arabic;
  }

  static const arabic = CarBusinessCopy(
    cars: 'سيارات',
    usedCars: 'سيارات مستعملة',
    newCars: 'سيارات جديدة',
    dealerships: 'مكاتب السيارات',
    agencies: 'وكالات السيارات',
    rentals: 'مكاتب تأجير السيارات',
    search: 'ابحث بالاسم',
    empty: 'لا توجد نتائج.',
    profileEmpty: 'لا توجد سيارات منشورة لهذا النشاط بعد.',
    manage: 'إدارة النشاط',
    name: 'الاسم',
    description: 'النبذة',
    phone: 'الهاتف',
    owner: 'المالك (اسم المستخدم أو رقم المستخدم)',
    logo: 'الشعار',
    save: 'حفظ',
    saved: 'تم الحفظ.',
    kind: 'النوع',
    dealership: 'مكتب سيارات',
    agency: 'وكالة سيارات',
    rental: 'مكتب تأجير',
    pending: 'بانتظار موافقة الإدارة قبل الظهور كوكالة رسمية.',
    approved: 'الوكالة معتمدة وتظهر للجميع.',
    rejected: 'لم تُعتمد الوكالة. يمكن تعديل البيانات وإعادة الطلب من الإدارة.',
    companyRequired:
        'إنشاء المكتب أو الوكالة أو مكتب التأجير متاح للإدارة فقط.',
    signIn: 'سجّل الدخول لإدارة نشاطك.',
    addCar: 'إضافة سيارة',
    edit: 'تعديل',
    delete: 'حذف',
    deleteConfirm: 'حذف هذه السيارة؟',
    official: 'وكالة رسمية',
    notFound: 'هذا النشاط غير متاح.',
    carsOnly:
        'السيارات الجديدة والمستعملة والكلاسيكية وسيارات السكراب تُربط تلقائيًا بهذا النشاط.',
    approve: 'اعتماد',
    reject: 'رفض',
  );

  static const english = CarBusinessCopy(
    cars: 'Cars',
    usedCars: 'Used Cars',
    newCars: 'New Cars',
    dealerships: 'Car Dealerships',
    agencies: 'Car Agencies',
    rentals: 'Car Rental Offices',
    search: 'Search by name',
    empty: 'No results.',
    profileEmpty: 'This business has no published cars yet.',
    manage: 'Manage business',
    name: 'Name',
    description: 'About',
    phone: 'Phone',
    owner: 'Owner (username or user number)',
    logo: 'Logo',
    save: 'Save',
    saved: 'Saved.',
    kind: 'Type',
    dealership: 'Dealership',
    agency: 'Agency',
    rental: 'Rental office',
    pending: 'Waiting for admin approval before this agency is shown publicly.',
    approved: 'This agency is approved and visible to everyone.',
    rejected:
        'This agency was not approved. You can edit the profile and ask an admin to review it again.',
    companyRequired:
        'Only an administrator can create a dealership, agency, or rental office.',
    signIn: 'Sign in to manage your business.',
    addCar: 'Add a car',
    edit: 'Edit',
    delete: 'Delete',
    deleteConfirm: 'Delete this car?',
    official: 'Official agency',
    notFound: 'This business is not available.',
    carsOnly:
        'New, used, classic, and scrap cars are linked to this business automatically.',
    approve: 'Approve',
    reject: 'Reject',
  );
}
