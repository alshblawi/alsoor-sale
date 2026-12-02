import 'car_business.dart';

class BusinessRegistrationCopy {
  const BusinessRegistrationCopy({
    required this.kind,
    required this.title,
    required this.description,
    required this.stepsTitle,
    required this.steps,
    required this.whatsAppRequest,
    required this.signedOut,
    required this.liveSupport,
    required this.whatsApp,
  });

  final CarBusinessKind kind;
  final String title;
  final String description;
  final String stepsTitle;
  final List<String> steps;
  final String whatsAppRequest;
  final String signedOut;
  final String liveSupport;
  final String whatsApp;

  static BusinessRegistrationCopy of(CarBusinessKind kind, String languageCode) {
    final english = languageCode == 'en';
    return switch (kind) {
      CarBusinessKind.dealership => BusinessRegistrationCopy(
          kind: kind,
          title: english ? 'Add a car dealership' : 'إضافة مكتب سيارات',
          description: english
              ? 'Open your own car dealership inside ALSOOR for free, and publish an unlimited number of car advertisements.'
              : 'افتح مكتب سيارات خاص فيك داخل تطبيق السور مجاناً، واعرض سياراتك بعدد غير محدود من الإعلانات.',
          stepsTitle: english ? 'How to register' : 'طريقة التسجيل',
          steps: english
              ? const [
                  'Open your ALSOOR account.',
                  'Copy the user number shown on your profile.',
                  'Contact ALSOOR administration through live support or WhatsApp.',
                  'Send the user number and ask to activate a car dealership.',
                  'After activation, Manage my dealership appears on your account. You can add the logo and details and publish cars yourself.',
                ]
              : const [
                  'افتح حسابك في تطبيق السور.',
                  'انسخ رقم المستخدم الظاهر في ملفك الشخصي.',
                  'تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.',
                  'أرسل رقم المستخدم واطلب تفعيل مكتب سيارات.',
                  'بعد التفعيل، راح يظهر لك خيار "إدارة مكتبي" في حسابك، وتقدر تضيف شعار المكتب وبياناته وتنشر سياراتك بنفسك.',
                ],
          whatsAppRequest: english
              ? 'Please activate a car dealership for profile number'
              : 'أطلب تفعيل مكتب سيارات. رقم المستخدم',
          signedOut: english
              ? 'Register an ALSOOR account first, then copy the user number shown on your profile.'
              : 'سجّل حساباً في تطبيق السور أولاً، ثم انسخ رقم المستخدم الظاهر في ملفك الشخصي.',
          liveSupport: english ? 'Contact live support' : 'تواصل عبر الدعم المباشر',
          whatsApp: english ? 'Contact on WhatsApp' : 'تواصل عبر واتساب',
        ),
      CarBusinessKind.agency => BusinessRegistrationCopy(
          kind: kind,
          title: english ? 'Add an official car agency' : 'إضافة وكالة سيارات',
          description: english
              ? 'Add your agency inside ALSOOR and publish an unlimited number of agency cars for free.'
              : 'أضف وكالتك داخل تطبيق السور، واعرض سيارات الوكالة بعدد غير محدود من الإعلانات مجاناً.',
          stepsTitle: english ? 'How to register' : 'طريقة التسجيل',
          steps: english
              ? const [
                  'Open your ALSOOR account.',
                  'Copy the user number from your profile.',
                  'Contact ALSOOR administration through live support or WhatsApp.',
                  'Send the user number and ask to add an official car agency.',
                  'After administration approves and activates the agency, Manage my agency appears and you can manage the agency and its cars yourself.',
                ]
              : const [
                  'افتح حسابك في تطبيق السور.',
                  'انسخ رقم المستخدم من ملفك الشخصي.',
                  'تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.',
                  'أرسل رقم المستخدم واطلب إضافة وكالة سيارات.',
                  'بعد موافقة الإدارة وتفعيل الوكالة، راح يظهر لك خيار "إدارة وكالتي" وتقدر تدير بيانات الوكالة وسياراتها بنفسك.',
                ],
          whatsAppRequest: english
              ? 'Please add an official car agency for profile number'
              : 'أطلب إضافة وكالة سيارات. رقم المستخدم',
          signedOut: english
              ? 'Register an ALSOOR account first, then copy the user number shown on your profile.'
              : 'سجّل حساباً في تطبيق السور أولاً، ثم انسخ رقم المستخدم الظاهر في ملفك الشخصي.',
          liveSupport: english ? 'Contact live support' : 'تواصل عبر الدعم المباشر',
          whatsApp: english ? 'Contact on WhatsApp' : 'تواصل عبر واتساب',
        ),
      CarBusinessKind.rental => BusinessRegistrationCopy(
          kind: kind,
          title: english ? 'Add a car rental office' : 'إضافة مكتب تأجير سيارات',
          description: english
              ? 'Add your car rental office inside ALSOOR for free, and publish an unlimited number of rental advertisements.'
              : 'أضف مكتب تأجير السيارات الخاص فيك داخل تطبيق السور مجاناً، وانشر سيارات التأجير بعدد غير محدود من الإعلانات.',
          stepsTitle: english ? 'How to register' : 'طريقة التسجيل',
          steps: english
              ? const [
                  'Open your ALSOOR account.',
                  'Copy the user number from your profile.',
                  'Contact ALSOOR administration through live support or WhatsApp.',
                  'Send the user number and ask to activate a car rental office.',
                  'After activation, Manage my rental office appears and you can add the office details and rental cars yourself.',
                ]
              : const [
                  'افتح حسابك في تطبيق السور.',
                  'انسخ رقم المستخدم من ملفك الشخصي.',
                  'تواصل مع إدارة السور عبر الدعم المباشر أو واتساب.',
                  'أرسل رقم المستخدم واطلب تفعيل مكتب تأجير سيارات.',
                  'بعد التفعيل، راح يظهر لك خيار "إدارة مكتب التأجير" وتقدر تضيف بيانات المكتب وسيارات التأجير بنفسك.',
                ],
          whatsAppRequest: english
              ? 'Please activate a car rental office for profile number'
              : 'أطلب تفعيل مكتب تأجير سيارات. رقم المستخدم',
          signedOut: english
              ? 'Register an ALSOOR account first, then copy the user number shown on your profile.'
              : 'سجّل حساباً في تطبيق السور أولاً، ثم انسخ رقم المستخدم الظاهر في ملفك الشخصي.',
          liveSupport: english ? 'Contact live support' : 'تواصل عبر الدعم المباشر',
          whatsApp: english ? 'Contact on WhatsApp' : 'تواصل عبر واتساب',
        ),
    };
  }
}

/// Draft opened in WhatsApp. The visible profile number is included only when
/// it is a plain number. A UUID is never placed in the message, and nothing
/// is sent until the person presses send in WhatsApp.
String? businessRegistrationDraft({
  required String? userNumber,
  required String request,
}) {
  final number = userNumber?.trim() ?? '';
  if (!RegExp(r'^\d{1,12}$').hasMatch(number)) return null;
  return '$request $number';
}
