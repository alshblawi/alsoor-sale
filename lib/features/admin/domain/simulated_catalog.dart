/// Illustrative listing copy for one main category.
///
/// The database generator uses the same titles, descriptions, and KWD figures.
/// These records are samples. They are not offers from a merchant.
class SimulatedKind {
  const SimulatedKind(this.nameAr, this.nameEn);

  final String nameAr;
  final String nameEn;
}

class SimulatedCategorySpec {
  const SimulatedCategorySpec({
    required this.slug,
    required this.basePrice,
    required this.step,
    required this.kinds,
  });

  final String slug;
  final num basePrice;
  final num step;
  final List<SimulatedKind> kinds;
}

class SimulatedDraft {
  const SimulatedDraft({
    required this.category,
    required this.index,
    required this.titleAr,
    required this.titleEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.priceKwd,
  });

  final String category;
  final int index;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final num priceKwd;

  /// Sample records never carry a photo.
  bool get hasImages => false;

  /// In-app chat stays off. A phone, when one exists, comes from the server pool.
  bool get chatEnabled => false;

  /// The catalog never invents a contact number.
  String? get contactPhone => null;
}

const simulatedSampleCount = 600;
const simulatedKindCount = 12;

const simulatedDisclaimerAr =
    'هذا السجل نموذج توضيحي. ليس إعلانًا عن سلعة متوفرة للبيع، ولا يمثل تاجرًا، ولا يؤكد أن المنتج موجود.';
const simulatedDisclaimerEn =
    'This record is a sample listing. It is not an advertisement for an item that is available for sale, it does not represent a merchant, and it does not confirm that a product is available.';

const simulatedCategories = <SimulatedCategorySpec>[
  SimulatedCategorySpec(
    slug: 'vehicles',
    basePrice: 900,
    step: 35,
    kinds: [
      SimulatedKind('سيارة سيدان', 'Sedan'),
      SimulatedKind('سيارة دفع رباعي', 'SUV'),
      SimulatedKind('شاحنة خفيفة', 'Light truck'),
      SimulatedKind('دراجة نارية', 'Motorcycle'),
      SimulatedKind('حافلة صغيرة', 'Minibus'),
      SimulatedKind('سيارة عائلية', 'Family car'),
      SimulatedKind('سيارة اقتصادية', 'Economy car'),
      SimulatedKind('سيارة رياضية', 'Sports car'),
      SimulatedKind('فان', 'Van'),
      SimulatedKind('مركبة عمل', 'Work vehicle'),
      SimulatedKind('سيارة كلاسيكية', 'Classic car'),
      SimulatedKind('دراجة هوائية', 'Bicycle'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'real-estate',
    basePrice: 18000,
    step: 250,
    kinds: [
      SimulatedKind('شقة', 'Apartment'),
      SimulatedKind('بيت', 'House'),
      SimulatedKind('أرض', 'Land plot'),
      SimulatedKind('مكتب', 'Office space'),
      SimulatedKind('محل', 'Shop space'),
      SimulatedKind('مستودع', 'Warehouse'),
      SimulatedKind('استوديو', 'Studio'),
      SimulatedKind('دور سكني', 'Residential floor'),
      SimulatedKind('شاليه', 'Chalet'),
      SimulatedKind('مزرعة', 'Farm'),
      SimulatedKind('غرفة', 'Room'),
      SimulatedKind('مجمع', 'Compound'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'electronics',
    basePrice: 15,
    step: 2,
    kinds: [
      SimulatedKind('هاتف', 'Phone'),
      SimulatedKind('حاسوب محمول', 'Laptop'),
      SimulatedKind('شاشة', 'Monitor'),
      SimulatedKind('جهاز لوحي', 'Tablet'),
      SimulatedKind('كاميرا', 'Camera'),
      SimulatedKind('سماعة', 'Headphones'),
      SimulatedKind('طابعة', 'Printer'),
      SimulatedKind('جهاز ألعاب', 'Game console'),
      SimulatedKind('تلفاز', 'Television'),
      SimulatedKind('راوتر', 'Router'),
      SimulatedKind('ساعة ذكية', 'Smart watch'),
      SimulatedKind('لوحة مفاتيح', 'Keyboard'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'contracting',
    basePrice: 25,
    step: 4,
    kinds: [
      SimulatedKind('أعمال دهان', 'Paint work'),
      SimulatedKind('أعمال سباكة', 'Plumbing'),
      SimulatedKind('أعمال كهرباء', 'Electrical work'),
      SimulatedKind('أعمال جبس', 'Gypsum work'),
      SimulatedKind('أعمال بلاط', 'Tiling'),
      SimulatedKind('أعمال نجارة', 'Carpentry'),
      SimulatedKind('أعمال تكييف', 'Air-conditioning work'),
      SimulatedKind('أعمال عزل', 'Insulation'),
      SimulatedKind('أعمال حدادة', 'Metalwork'),
      SimulatedKind('أعمال ألمنيوم', 'Aluminum work'),
      SimulatedKind('أعمال ترميم', 'Restoration'),
      SimulatedKind('تنظيف موقع', 'Site cleaning'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'services',
    basePrice: 8,
    step: 1.5,
    kinds: [
      SimulatedKind('تنظيف', 'Cleaning'),
      SimulatedKind('نقل عفش', 'Moving'),
      SimulatedKind('صيانة عامة', 'General maintenance'),
      SimulatedKind('توصيل', 'Delivery'),
      SimulatedKind('تصميم', 'Design'),
      SimulatedKind('تصوير', 'Photography'),
      SimulatedKind('ترجمة', 'Translation'),
      SimulatedKind('تدريب', 'Training'),
      SimulatedKind('استشارة', 'Consultation'),
      SimulatedKind('حراسة', 'Security'),
      SimulatedKind('تنسيق', 'Planning'),
      SimulatedKind('إصلاح', 'Repair'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'camping',
    basePrice: 4,
    step: 0.75,
    kinds: [
      SimulatedKind('خيمة', 'Tent'),
      SimulatedKind('كرسي تخييم', 'Camp chair'),
      SimulatedKind('طاولة تخييم', 'Camp table'),
      SimulatedKind('فانوس', 'Lantern'),
      SimulatedKind('حقيبة نوم', 'Sleeping bag'),
      SimulatedKind('موقد تخييم', 'Camp stove'),
      SimulatedKind('مظلة', 'Canopy'),
      SimulatedKind('صندوق تبريد', 'Cooler box'),
      SimulatedKind('فرش أرض', 'Ground mat'),
      SimulatedKind('حبل', 'Rope'),
      SimulatedKind('حقيبة إسعاف', 'First-aid kit'),
      SimulatedKind('حقيبة رحلات', 'Travel bag'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'sports',
    basePrice: 3,
    step: 0.5,
    kinds: [
      SimulatedKind('كرة قدم', 'Football'),
      SimulatedKind('دراجة رياضية', 'Exercise bike'),
      SimulatedKind('أثقال', 'Weights'),
      SimulatedKind('مضرب', 'Racket'),
      SimulatedKind('كرة سلة', 'Basketball'),
      SimulatedKind('حذاء رياضي', 'Sports shoes'),
      SimulatedKind('حصيرة رياضية', 'Exercise mat'),
      SimulatedKind('قفاز رياضي', 'Sports gloves'),
      SimulatedKind('مرمى صغير', 'Small goal'),
      SimulatedKind('لوح تزلج', 'Skateboard'),
      SimulatedKind('حبل قفز', 'Jump rope'),
      SimulatedKind('ساعة رياضية', 'Sports watch'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'animals',
    basePrice: 1.5,
    step: 0.25,
    kinds: [
      SimulatedKind('طعام حيوانات', 'Pet food'),
      SimulatedKind('قفص', 'Cage'),
      SimulatedKind('حوض', 'Tank'),
      SimulatedKind('مقود', 'Leash'),
      SimulatedKind('سرير حيوان', 'Pet bed'),
      SimulatedKind('لعبة حيوان', 'Pet toy'),
      SimulatedKind('وعاء طعام', 'Food bowl'),
      SimulatedKind('صندوق نقل', 'Pet carrier'),
      SimulatedKind('فرشاة عناية', 'Grooming brush'),
      SimulatedKind('رمل عناية', 'Litter'),
      SimulatedKind('حظيرة صغيرة', 'Small pen'),
      SimulatedKind('بيت طيور', 'Bird house'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'fashion-family',
    basePrice: 2,
    step: 0.5,
    kinds: [
      SimulatedKind('قميص', 'Shirt'),
      SimulatedKind('فستان', 'Dress'),
      SimulatedKind('حذاء', 'Shoes'),
      SimulatedKind('حقيبة', 'Bag'),
      SimulatedKind('معطف', 'Coat'),
      SimulatedKind('بنطال', 'Trousers'),
      SimulatedKind('عباية', 'Abaya'),
      SimulatedKind('غترة', 'Ghutra'),
      SimulatedKind('ملابس أطفال', "Children's clothes"),
      SimulatedKind('وشاح', 'Scarf'),
      SimulatedKind('حزام', 'Belt'),
      SimulatedKind('قبعة', 'Cap'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'gifts',
    basePrice: 1,
    step: 0.25,
    kinds: [
      SimulatedKind('صندوق هدية', 'Gift box'),
      SimulatedKind('بطاقة معايدة', 'Greeting card'),
      SimulatedKind('ورد صناعي', 'Artificial flowers'),
      SimulatedKind('شمعة', 'Candle'),
      SimulatedKind('إطار صورة', 'Picture frame'),
      SimulatedKind('دمية', 'Doll'),
      SimulatedKind('لعبة', 'Toy'),
      SimulatedKind('طقم قرطاسية', 'Stationery set'),
      SimulatedKind('كوب', 'Mug'),
      SimulatedKind('وسادة صغيرة', 'Small cushion'),
      SimulatedKind('تقويم', 'Calendar'),
      SimulatedKind('علبة تذكارية', 'Keepsake box'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'furniture',
    basePrice: 18,
    step: 3,
    kinds: [
      SimulatedKind('كنبة', 'Sofa'),
      SimulatedKind('طاولة', 'Table'),
      SimulatedKind('كرسي', 'Chair'),
      SimulatedKind('سرير', 'Bed'),
      SimulatedKind('خزانة', 'Wardrobe'),
      SimulatedKind('مكتب', 'Desk'),
      SimulatedKind('رف', 'Shelf'),
      SimulatedKind('سجادة', 'Rug'),
      SimulatedKind('مرآة', 'Mirror'),
      SimulatedKind('أدراج', 'Dresser'),
      SimulatedKind('مكتبة', 'Bookcase'),
      SimulatedKind('طاولة جانبية', 'Side table'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'jobs',
    basePrice: 150,
    step: 4,
    kinds: [
      SimulatedKind('دور مكتبي', 'Office role'),
      SimulatedKind('دور مبيعات', 'Sales role'),
      SimulatedKind('دور خدمة', 'Service role'),
      SimulatedKind('دور تقني', 'Technical role'),
      SimulatedKind('دور تعليمي', 'Teaching role'),
      SimulatedKind('دور قيادة', 'Driving role'),
      SimulatedKind('دور محاسبة', 'Accounting role'),
      SimulatedKind('دور تصميم', 'Design role'),
      SimulatedKind('دور حراسة', 'Security role'),
      SimulatedKind('دور مطبخ', 'Kitchen role'),
      SimulatedKind('دور مستودع', 'Warehouse role'),
      SimulatedKind('دور استقبال', 'Reception role'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'education',
    basePrice: 2,
    step: 0.5,
    kinds: [
      SimulatedKind('كتاب', 'Book'),
      SimulatedKind('دورة تعليمية', 'Course'),
      SimulatedKind('دفتر', 'Notebook'),
      SimulatedKind('آلة حاسبة', 'Calculator'),
      SimulatedKind('حقيبة مدرسية', 'School bag'),
      SimulatedKind('سبورة', 'Board'),
      SimulatedKind('طقم أقلام', 'Pen set'),
      SimulatedKind('قاموس', 'Dictionary'),
      SimulatedKind('مجسم تعليمي', 'Teaching model'),
      SimulatedKind('آلة تدريب', 'Practice instrument'),
      SimulatedKind('مقعد دراسة', 'Study seat'),
      SimulatedKind('حاسوب تعليمي', 'Learning computer'),
    ],
  ),
  SimulatedCategorySpec(
    slug: 'miscellaneous',
    basePrice: 1,
    step: 0.25,
    kinds: [
      SimulatedKind('صندوق', 'Box'),
      SimulatedKind('أداة', 'Tool'),
      SimulatedKind('جهاز صغير', 'Small device'),
      SimulatedKind('قطعة', 'Part'),
      SimulatedKind('طقم', 'Set'),
      SimulatedKind('حقيبة أدوات', 'Tool bag'),
      SimulatedKind('حاوية', 'Container'),
      SimulatedKind('لوحة', 'Panel'),
      SimulatedKind('سلك', 'Cable'),
      SimulatedKind('مصباح', 'Lamp'),
      SimulatedKind('منظم', 'Organizer'),
      SimulatedKind('ملحق', 'Accessory'),
    ],
  ),
];

SimulatedCategorySpec? simulatedCategory(String slug) {
  for (final spec in simulatedCategories) {
    if (spec.slug == slug) return spec;
  }
  return null;
}

num simulatedPrice(SimulatedCategorySpec spec, int variant) {
  final raw = spec.basePrice + (variant - 1) * spec.step;
  return (raw * 1000).round() / 1000;
}

/// Builds the 600 sample records for one main category. Digital stores are not included.
List<SimulatedDraft> simulatedDrafts(String slug) {
  final spec = simulatedCategory(slug);
  if (spec == null || spec.kinds.length != simulatedKindCount) {
    throw ArgumentError('unsupported sample category');
  }
  return [
    for (var index = 1; index <= simulatedSampleCount; index++)
      _draft(spec, index),
  ];
}

SimulatedDraft _draft(SimulatedCategorySpec spec, int index) {
  final kind = spec.kinds[(index - 1) % simulatedKindCount];
  final variant = ((index - 1) ~/ simulatedKindCount) + 1;
  return SimulatedDraft(
    category: spec.slug,
    index: index,
    titleAr: 'نموذج توضيحي — ${kind.nameAr} $variant',
    titleEn: 'Sample listing — ${kind.nameEn} $variant',
    descriptionAr: '$simulatedDisclaimerAr ${kind.nameAr}.',
    descriptionEn: '$simulatedDisclaimerEn ${kind.nameEn}.',
    priceKwd: simulatedPrice(spec, variant),
  );
}
