// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'السور سيل';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navCategories => 'الأقسام';

  @override
  String get navAddAd => 'أضف إعلان';

  @override
  String get navChats => 'المحادثات';

  @override
  String get navProfile => 'حسابي';

  @override
  String get homeHeadline => 'مع السور، إعلانك أسهل';

  @override
  String get homeSubheadline => 'إعلانات مميزة مختارة لك';

  @override
  String get searchHint => 'ابحث عن سيارات، شقق، هواتف…';

  @override
  String get searchTitle => 'البحث';

  @override
  String get searchEmptyTitle => 'ابحث عمّا تحتاجه';

  @override
  String get searchEmptyMessage =>
      'اكتب كلمة للبحث في الإعلانات ضمن جميع الأقسام.';

  @override
  String get searchNoResultsTitle => 'لا توجد نتائج';

  @override
  String searchNoResultsMessage(String query) {
    return 'لم نعثر على إعلانات تطابق «$query».';
  }

  @override
  String get clearSearch => 'مسح البحث';

  @override
  String get sectionCategories => 'الأقسام';

  @override
  String get sectionNewestAds => 'أحدث الإعلانات';

  @override
  String get sectionRecommendedAds => 'مقترحة لك';

  @override
  String get sectionPinnedListings => 'الإعلانات المثبتة';

  @override
  String get sectionServicesContracting => 'الخدمات والمقاولات';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get newestEmptyTitle => 'لا توجد إعلانات بعد';

  @override
  String get newestEmptyMessage => 'ستظهر الإعلانات الجديدة هنا فور نشرها.';

  @override
  String get recommendedEmptyTitle => 'لا توجد اقتراحات بعد';

  @override
  String get recommendedEmptyMessage => 'تصفّح الأقسام وسنقترح عليك ما يناسبك.';

  @override
  String get categoryVehicles => 'المركبات';

  @override
  String get categoryRealEstate => 'العقارات';

  @override
  String get categoryElectronics => 'الإلكترونيات';

  @override
  String get categoryContracting => 'المقاولات';

  @override
  String get categoryServices => 'الخدمات';

  @override
  String get categoryCamping => 'التخييم';

  @override
  String get categorySports => 'الرياضة';

  @override
  String get categoryAnimals => 'الحيوانات';

  @override
  String get categoryFashionFamily => 'الأزياء';

  @override
  String get categoryChildrensToys => 'ألعاب الأطفال';

  @override
  String get categoryGames => 'الألعاب';

  @override
  String get categoryAgriculture => 'الزراعة والمشاتل والحدائق';

  @override
  String get categoryGifts => 'الهدايا';

  @override
  String get categoryFurniture => 'الأثاث';

  @override
  String get categoryJobs => 'الوظائف';

  @override
  String get categoryEducation => 'التعليم';

  @override
  String get categoryMiscellaneous => 'متفرقات';

  @override
  String get categoriesTitle => 'الأقسام';

  @override
  String categoriesSubtitle(int count) {
    return 'تصفّح $count قسمًا';
  }

  @override
  String categoryEmptyTitle(String category) {
    return 'لا توجد إعلانات في $category بعد';
  }

  @override
  String get categoryEmptyMessage => 'كن أول من ينشر إعلانًا في هذا القسم.';

  @override
  String get categoryNotFound => 'هذا القسم غير موجود.';

  @override
  String get postAd => 'أضف إعلانًا';

  @override
  String get addAdTitle => 'أضف إعلانك';

  @override
  String get addAdSubtitle => 'انشر إعلانك بخطوات بسيطة.';

  @override
  String get addAdStepCategory => 'اختر القسم';

  @override
  String get addAdStepDetails => 'أضف الصور والسعر والتفاصيل';

  @override
  String get addAdStepPublish => 'انشر وتواصل مع المشترين';

  @override
  String get addAdStart => 'ابدأ الآن';

  @override
  String get addAdSelectCategory => 'اختر قسمًا';

  @override
  String get comingSoon => 'هذه الميزة قادمة قريبًا.';

  @override
  String get chatsTitle => 'المحادثات';

  @override
  String get chatsEmptyTitle => 'لا توجد محادثات بعد';

  @override
  String get chatsEmptyMessage =>
      'عند تواصلك مع شخص أو استلامك رسالة، ستظهر هنا.';

  @override
  String get chatHint => 'رسالة';

  @override
  String get chatSending => 'جارٍ الإرسال';

  @override
  String get chatSendFailed => 'لم تُرسل الرسالة.';

  @override
  String get leaveDraftTitle => 'مغادرة هذه الشاشة؟';

  @override
  String get leaveDraftBody => 'سيُفقد النص غير المحفوظ.';

  @override
  String get leaveDraftStay => 'البقاء';

  @override
  String get leaveDraftLeave => 'مغادرة';

  @override
  String get chatEarlier => 'رسائل أقدم';

  @override
  String get chatSend => 'إرسال';

  @override
  String get chatThreadEmpty => 'أرسل رسالة لبدء المحادثة.';

  @override
  String get chatAttachment => 'مرفق';

  @override
  String get chatConversation => 'محادثة';

  @override
  String get chatTyping => 'جاري الكتابة...';

  @override
  String get chatOnline => 'متصل';

  @override
  String get chatOffline => 'غير متصل';

  @override
  String chatLastSeen(String time) {
    return 'آخر ظهور $time';
  }

  @override
  String get chatAdd => 'محادثة جديدة';

  @override
  String get chatDelete => 'حذف المحادثة';

  @override
  String get chatDeleteTitle => 'حذف هذه المحادثة؟';

  @override
  String get chatDeleteBody =>
      'ستختفي من محادثاتك. تبقى الرسائل عند الطرف الآخر.';

  @override
  String get chatDeleteFailed => 'تعذر حذف المحادثة.';

  @override
  String get chatBlock => 'حظر';

  @override
  String get chatUnblock => 'إلغاء الحظر';

  @override
  String get chatBlocked =>
      'حظرت هذا الشخص. تبقى الرسائل مغلقة إلى أن تلغي الحظر.';

  @override
  String get chatBlockFailed => 'تعذر تحديث الحظر.';

  @override
  String get chatBlockTitle => 'حظر هذا الشخص؟';

  @override
  String get chatBlockBody =>
      'لن تتمكنا من مراسلة بعضكما. تبقى الرسائل الحالية في المحادثة.';

  @override
  String get chatMessagingClosed => 'الرسائل مغلقة.';

  @override
  String get reportListing => 'الإبلاغ عن الإعلان';

  @override
  String get reportUser => 'الإبلاغ عن المستخدم';

  @override
  String get reportDetails => 'تفاصيل (اختياري)';

  @override
  String get reportSubmit => 'إرسال البلاغ';

  @override
  String get reportSent => 'تم إرسال البلاغ. يمكن للمشرف مراجعته.';

  @override
  String get reportAlready => 'سبق أن أرسلت بلاغًا عن هذا.';

  @override
  String get reportFailed => 'تعذر إرسال البلاغ. حاول مرة أخرى.';

  @override
  String get reportSignInTitle => 'سجّل الدخول للإبلاغ';

  @override
  String get reportSignInBody =>
      'سجّل الدخول لإرسال البلاغ. ستعود إلى الإعلان.';

  @override
  String get reportReasonSpam => 'رسائل مزعجة';

  @override
  String get reportReasonFraud => 'احتيال';

  @override
  String get reportReasonProhibited => 'عنصر ممنوع';

  @override
  String get reportReasonOffensive => 'مسيء';

  @override
  String get reportReasonHarassment => 'مضايقة';

  @override
  String get reportReasonCategory => 'قسم غير صحيح';

  @override
  String get reportReasonDuplicate => 'مكرر';

  @override
  String get reportReasonMisleading => 'مضلل';

  @override
  String get reportReasonOther => 'أخرى';

  @override
  String get blockedUsers => 'المستخدمون المحظورون';

  @override
  String get blockedUsersEmpty => 'لم تحظر أي شخص.';

  @override
  String get blockedUsersFailed =>
      'تعذر تحميل المستخدمين المحظورين. حاول مرة أخرى.';

  @override
  String get chatPreviewEmpty => 'لا توجد رسائل بعد';

  @override
  String get chatSearchHint => 'ابحث بالاسم';

  @override
  String get chatSearchEmpty => 'لا يوجد أشخاص مطابقون';

  @override
  String get sellerFollow => 'متابعة';

  @override
  String get sellerUnfollow => 'إلغاء المتابعة';

  @override
  String sellerFollowers(int count) {
    return '$count متابع';
  }

  @override
  String get sellerFollowFailed => 'تعذر تحديث المتابعة. حاول مرة أخرى.';

  @override
  String get sellerUnavailable => 'هذا الحساب غير متاح.';

  @override
  String get sellerListings => 'الإعلانات';

  @override
  String get sellerListingsEmpty => 'لا توجد إعلانات عامة حالياً.';

  @override
  String get browseAds => 'تصفّح الإعلانات';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profileGuest => 'زائر';

  @override
  String get profileGuestSubtitle =>
      'سجّل الدخول لإدارة إعلاناتك ومفضلتك ورسائلك.';

  @override
  String get profileVerified => 'تم التحقق';

  @override
  String get profileEdit => 'تعديل الملف الشخصي';

  @override
  String get profileSave => 'حفظ';

  @override
  String get listingReactionOwn => 'لا يمكنك التفاعل مع إعلانك.';

  @override
  String get listingReactionFailed => 'تعذر تحديث التفاعل. حاول مرة أخرى.';

  @override
  String get listingLikeOnce => 'الإعجاب دائم ولا يمكن إلغاؤه.';

  @override
  String get remoteMaintenance => 'السور تحت الصيانة. حاول مرة أخرى لاحقًا.';

  @override
  String get adminRemoteConfig => 'إدارة التطبيق عن بعد';

  @override
  String get adminRemoteConfigHelp =>
      'هذه المفاتيح تغيّر المحتوى الذي يعرفه التطبيق المثبّت. لا تنزّل كودًا جديدًا ولا تشغّله.';

  @override
  String get adminRemoteSaved => 'تم حفظ الإعدادات البعيدة.';

  @override
  String get adminShowHomeSlogan => 'إظهار عبارة الصفحة الرئيسية';

  @override
  String get adminRemoteAnnouncement => 'إعلان';

  @override
  String get adminRemotePromo => 'عرض ترويجي';

  @override
  String get adminRemoteHidden => 'الأقسام والميزات والفئات المخفية';

  @override
  String get profileEditSaved => 'تم تحديث الملف.';

  @override
  String get profileEditFailed => 'تعذر تحديث الملف. حاول مرة أخرى.';

  @override
  String get profileBio => 'نبذة';

  @override
  String get profileBioTooLong => 'يجب ألا تتجاوز النبذة 500 حرف.';

  @override
  String get profilePhoto => 'صورة الملف';

  @override
  String get profilePhotoTooLarge => 'هذه الصورة أكبر من 2 ميغابايت.';

  @override
  String get profileMyListings => 'إعلاناتي';

  @override
  String get profileFollowers => 'المتابعون';

  @override
  String get profileRating => 'التقييم';

  @override
  String get profileLikes => 'الإعجابات';

  @override
  String get profileNoRatings => 'لا توجد تقييمات بعد';

  @override
  String get profileFollowing => 'أتابع';

  @override
  String get profileSavedSearches => 'عمليات البحث المحفوظة';

  @override
  String get profileSavedEmptyTitle => 'لا توجد عمليات بحث محفوظة';

  @override
  String get profileSavedEmptyMessage => 'ستظهر هنا عمليات البحث التي تحفظها.';

  @override
  String get profileSavedDelete => 'حذف';

  @override
  String get profileSavedDeleteConfirm => 'حذف عملية البحث المحفوظة؟';

  @override
  String get profileAccountSettings => 'إعدادات الحساب';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get profileGuestSignIn => 'تسجيل الدخول';

  @override
  String get profileGuestCreateAccount => 'إنشاء حساب';

  @override
  String get myAds => 'إعلاناتي';

  @override
  String get favorites => 'المفضلة';

  @override
  String get settings => 'الإعدادات';

  @override
  String get appearance => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeSystem => 'النظام';

  @override
  String get language => 'اللغة';

  @override
  String get changeLanguage => 'تغيير اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get about => 'عن الـسـور';

  @override
  String version(String version) {
    return 'الإصدار $version';
  }

  @override
  String get notFoundTitle => 'الصفحة غير موجودة';

  @override
  String get notFoundMessage => 'الصفحة التي تبحث عنها غير موجودة.';

  @override
  String get backToHome => 'العودة للرئيسية';

  @override
  String get authSignInTitle => 'تسجيل الدخول';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authFullName => 'الاسم الكامل';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authCreateAccount => 'إنشاء حساب';

  @override
  String get authHaveAccount => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get authRegisterAction => 'إنشاء الحساب';

  @override
  String get authConsentLead => 'أوافق على ';

  @override
  String get authConsentMiddle => ' و';

  @override
  String get authConsentEnd => '.';

  @override
  String get authTermsLink => 'شروط الخدمة';

  @override
  String get authPrivacyLink => 'سياسة الخصوصية';

  @override
  String get authLegalConsentRequired =>
      'يجب الموافقة على شروط الخدمة وسياسة الخصوصية لإنشاء الحساب.';

  @override
  String get authPasswordHelper =>
      '6 أحرف على الأقل. أحرف أو أرقام أو الاثنان معًا.';

  @override
  String get authForgotTitle => 'إعادة تعيين كلمة المرور';

  @override
  String get authForgotMessage =>
      'أدخل بريدك وسنرسل رابطًا لاختيار كلمة مرور جديدة.';

  @override
  String get authSendResetLink => 'إرسال رابط إعادة التعيين';

  @override
  String get authResetEmailSent =>
      'تحقق من بريدك لرابط إعادة التعيين، ثم افتحه على هذا الجهاز.';

  @override
  String get authVerifyTitle => 'أكّد بريدك الإلكتروني';

  @override
  String authVerifyMessage(String email) {
    return 'أرسلنا رسالة تأكيد إلى $email.';
  }

  @override
  String get authVerifyMessageNoEmail =>
      'تحقق من بريدك لرسالة التأكيد من السور.';

  @override
  String get authResendEmail => 'إعادة إرسال الرسالة';

  @override
  String get authResendSent => 'أُرسلت رسالة تأكيد جديدة.';

  @override
  String get authOtpLabel => 'رمز التحقق';

  @override
  String get authOtpVerify => 'تأكيد الرمز';

  @override
  String get authVerifyLinkHint =>
      'إذا ظهرت في الرسالة 6 أرقام، أدخلها في الأسفل. تنتهي صلاحية الرمز خلال ساعة. إذا ظهر رابط تأكيد، افتحه على هذا الجهاز.';

  @override
  String get authOtpInvalid =>
      'الرمز غير صحيح. تحقق من الأرقام ثم أعد المحاولة.';

  @override
  String get authOtpExpired => 'انتهت صلاحية الرمز. اطلب رمزًا جديدًا.';

  @override
  String get authOtpUsed => 'استُخدم هذا الرمز من قبل. اطلب رمزًا جديدًا.';

  @override
  String get authChangeEmail => 'تغيير البريد';

  @override
  String authResendIn(int seconds) {
    return 'إعادة الإرسال خلال $seconds ث';
  }

  @override
  String get authBackToSignIn => 'العودة لتسجيل الدخول';

  @override
  String get authResetTitle => 'اختر كلمة مرور جديدة';

  @override
  String get authResetMessage => 'أدخل كلمة مرور جديدة لحسابك.';

  @override
  String get authUpdatePassword => 'تحديث كلمة المرور';

  @override
  String get authSignOut => 'تسجيل الخروج';

  @override
  String get accountDelete => 'حذف الحساب';

  @override
  String get accountDeleteTitle => 'حذف الحساب؟';

  @override
  String get accountDeleteBody => 'يُحذف الحساب نهائياً ولا يمكن التراجع.';

  @override
  String get accountDeleteNoteListings =>
      'تُزال إعلاناتك الشخصية ومتابعاتك ومفضلتك.';

  @override
  String get accountDeleteNoteCompany => 'تنتقل إعلانات الشركة إلى مالكها.';

  @override
  String get accountDeleteNoteMessages => 'تبقى الرسائل التي أرسلتها دون اسمك.';

  @override
  String get accountDeleteNoteBlocked => 'لا يُحذف مالك شركة أو حساب المسؤول.';

  @override
  String get accountDeletePassword => 'كلمة المرور';

  @override
  String get accountDeleteFailed => 'تعذر حذف الحساب.';

  @override
  String get accountDeleteOwnsCompany => 'هذا الحساب يملك شركة، لذلك لم يُحذف.';

  @override
  String get accountDeleteIsAdmin => 'لم يُحذف حساب المسؤول.';

  @override
  String get accountDeleteSucceeded => 'تم حذف الحساب.';

  @override
  String get subcategoryAll => 'الكل';

  @override
  String get attributeOther => 'أخرى';

  @override
  String get authSignOutTitle => 'تسجيل الخروج؟';

  @override
  String get authSignOutMessage =>
      'ستحتاج إلى تسجيل الدخول مرة أخرى لنشر الإعلانات أو المحادثة أو فتح صفحات الحساب الخاصة.';

  @override
  String get authCancel => 'إلغاء';

  @override
  String get authRequiredTitle => 'يلزم تسجيل الدخول';

  @override
  String get addAdAuthMessage => 'سجّل الدخول لنشر إعلان.';

  @override
  String get chatsAuthMessage => 'سجّل الدخول لقراءة الرسائل وإرسالها.';

  @override
  String get authCallbackTitle => 'جارٍ إكمال تسجيل الدخول';

  @override
  String get authCallbackMessage => 'نؤكد الرابط مع الـسـور.';

  @override
  String get authCallbackMissing =>
      'تُفتح هذه الشاشة من رابط في البريد. اطلب رابطًا جديدًا إذا لم يصلك.';

  @override
  String get authCallbackFailed => 'تعذر تأكيد هذا الرابط.';

  @override
  String get authEmailVerified => 'تم تأكيد البريد';

  @override
  String get authEmailNotVerified => 'البريد غير مؤكد';

  @override
  String get authAccountRestricted => 'الحساب مقيّد';

  @override
  String get authAccountRestrictedMessage =>
      'الحسابات الموقوفة أو المحظورة لا تستطيع نشر الإعلانات أو استخدام المحادثات.';

  @override
  String get authProfileUnavailable => 'ملفك غير متاح بعد.';

  @override
  String get authRetry => 'حاول مرة أخرى';

  @override
  String get authNotConfigured =>
      'تسجيل الدخول غير متاح في هذا الإصدار. لم تُوفَّر بيانات Supabase.';

  @override
  String get authInvalidCredentials => 'البريد أو كلمة المرور غير صحيحة.';

  @override
  String get authEmailNotConfirmed => 'أكّد بريدك قبل تسجيل الدخول.';

  @override
  String get authEmailInUse =>
      'يوجد حساب بهذا البريد. سجّل الدخول أو أعد تعيين كلمة المرور.';

  @override
  String get authWeakPassword =>
      'استخدم 10 أحرف على الأقل مع أحرف كبيرة وصغيرة ورقم.';

  @override
  String get authRateLimited => 'محاولات كثيرة. حاول لاحقًا.';

  @override
  String get authNetwork =>
      'تعذر الاتصال بـ الـسـور. تحقق من الشبكة وحاول مرة أخرى.';

  @override
  String get authSessionExpired => 'انتهت الجلسة. سجّل الدخول مرة أخرى.';

  @override
  String get authSamePassword => 'اختر كلمة مرور لم تستخدمها من قبل.';

  @override
  String get authLinkExpired => 'انتهت صلاحية هذا الرابط. اطلب رابطًا جديدًا.';

  @override
  String get authSameDevice => 'افتح الرابط على الجهاز نفسه الذي طلبته منه.';

  @override
  String get authSignupDisabled => 'لا يُقبل إنشاء حسابات جديدة حاليًا.';

  @override
  String get authGenericError => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get authNameRequired => 'أدخل اسمك.';

  @override
  String get authNameTooLong => 'يجب ألا يتجاوز الاسم 80 حرفًا.';

  @override
  String get authEmailRequired => 'أدخل بريدك الإلكتروني.';

  @override
  String get authEmailInvalid => 'أدخل بريدًا إلكترونيًا صالحًا.';

  @override
  String get authPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get authPasswordTooShort =>
      'يجب أن تكون كلمة المرور 6 أحرف على الأقل.';

  @override
  String get authPasswordComplexity =>
      'استخدم أحرفًا أو أرقامًا أو الاثنين معًا.';

  @override
  String get authPasswordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get authShowPassword => 'إظهار كلمة المرور';

  @override
  String get authHidePassword => 'إخفاء كلمة المرور';

  @override
  String get addAdFieldTitle => 'عنوان الإعلان';

  @override
  String get addAdFieldDescription => 'الوصف';

  @override
  String get addAdFieldPrice => 'السعر (د.ك)';

  @override
  String get addAdPriceHelper => 'أدخل السعر بالدينار الكويتي.';

  @override
  String get addAdFieldCountry => 'الدولة';

  @override
  String get addAdFieldLocation => 'الموقع';

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get fieldOptional => 'اختياري';

  @override
  String get addAdSectionCategory => 'التصنيف';

  @override
  String get addAdFieldSubcategory => 'التصنيف الفرعي';

  @override
  String get addAdFieldMap => 'دبوس الخريطة';

  @override
  String get addAdSectionDetails => 'التفاصيل';

  @override
  String get addAdSectionLocation => 'الدولة والموقع';

  @override
  String get addAdSectionContact => 'التواصل';

  @override
  String get addAdAddPhoto => 'أضف صورة';

  @override
  String get addAdChangePhoto => 'تغيير الصورة';

  @override
  String get addAdPublish => 'نشر الإعلان';

  @override
  String get addAdPublishing => 'جارٍ النشر…';

  @override
  String get addAdPublished => 'تم نشر إعلانك.';

  @override
  String get addAdRetry => 'حاول مرة أخرى';

  @override
  String get addAdCategoryRequired => 'اختر قسمًا.';

  @override
  String get addAdTitleInvalid => 'يجب أن يكون العنوان من 3 إلى 120 حرفًا.';

  @override
  String get addAdDescriptionInvalid => 'أدخل وصفًا لا يتجاوز 5000 حرف.';

  @override
  String get addAdPriceInvalid => 'أدخل سعرًا من 0 إلى 999999999.999 د.ك.';

  @override
  String get addAdCountryRequired => 'اختر الدولة.';

  @override
  String get addAdLocationRequired => 'اختر الموقع.';

  @override
  String get addAdImageRequired => 'أضف صورة.';

  @override
  String get addAdImageTooLarge => 'يجب ألا يتجاوز حجم الصورة 8 ميغابايت.';

  @override
  String get addAdImageType => 'استخدم صورة JPEG أو PNG أو WebP أو HEIC.';

  @override
  String get addAdPhotoUnavailable => 'تعذر فتح الصورة.';

  @override
  String get addAdAttributeRequired => 'هذا الحقل مطلوب.';

  @override
  String get addAdMissingFields => 'يرجى استكمال الحقول التالية:';

  @override
  String get vehicleModel => 'نوع السيارة';

  @override
  String get addAdAttributeInvalid => 'أدخل قيمة صالحة.';

  @override
  String get addAdNotConfigured =>
      'النشر غير متاح في هذا الإصدار. لم تُوفَّر بيانات Supabase.';

  @override
  String get addAdNotSignedIn => 'سجّل الدخول لنشر إعلان.';

  @override
  String get addAdDuplicate => 'لديك إعلان بنفس العنوان والوصف.';

  @override
  String get addAdLimit => 'تم بلوغ حد الإعلانات النشطة.';

  @override
  String get addAdLocationMismatch => 'هذا الموقع لا يتبع الدولة المحددة.';

  @override
  String get addAdCategoryUnavailable => 'هذا القسم غير متاح.';

  @override
  String get addAdMissingAttribute => 'أكمل التفاصيل المطلوبة لهذا القسم.';

  @override
  String get addAdRateLimited => 'تم نشر إعلانات كثيرة الآن. حاول لاحقًا.';

  @override
  String get addAdRestricted => 'لا يمكن لهذا الحساب نشر الإعلانات.';

  @override
  String get addAdNetwork => 'تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get addAdImageRejected =>
      'استخدم صورة JPEG أو PNG أو WebP أو HEIC بحجم 8 ميغابايت أو أقل.';

  @override
  String get addAdMediaRejected =>
      'رُفضت الصورة أو الفيديو. تحقق من النوع والحجم ثم حاول مرة أخرى.';

  @override
  String get addAdFailed => 'تعذر نشر الإعلان. حاول مرة أخرى.';

  @override
  String get addAdAddMorePhotos => 'أضف المزيد من الصور';

  @override
  String get addAdTakePhoto => 'التقط صورة';

  @override
  String get addAdAddVideo => 'أضف فيديو';

  @override
  String get addAdRecordVideo => 'سجّل فيديو';

  @override
  String get addAdChangeVideo => 'تغيير الفيديو';

  @override
  String get addAdRemoveMedia => 'إزالة';

  @override
  String get addAdPhotosHelper =>
      'أضف من صورة إلى 5 صور. الفيديو اختياري وواحد فقط.';

  @override
  String addAdPhotoCount(int count) {
    return '$count من 5 صور';
  }

  @override
  String get addAdTooManyPhotos => 'الحد الأقصى 5 صور لكل إعلان.';

  @override
  String get addAdVideoTooLarge => 'يجب ألا يتجاوز حجم الفيديو 100 ميغابايت.';

  @override
  String get addAdVideoType => 'استخدم فيديو MP4 أو MOV.';

  @override
  String get addAdVideoTooLong => 'الحد الأقصى لمدة الفيديو 30 ثانية.';

  @override
  String get addAdVideoUnavailable => 'تعذر فتح الفيديو.';

  @override
  String get addAdPermissionDenied =>
      'اسمح بالوصول إلى الصور أو الكاميرا أو الميكروفون من الإعدادات لإضافة الوسائط.';

  @override
  String get addAdOpenSettings => 'فتح الإعدادات';

  @override
  String addAdUploadProgress(int completed, int total) {
    return 'جارٍ رفع $completed من $total';
  }

  @override
  String get addAdMapTitle => 'الموقع على الخريطة';

  @override
  String get addAdMapHelper =>
      'ابحث عن عنوان، أو استخدم موقعك الحالي، أو المس الخريطة. الدبوس اختياري.';

  @override
  String get addAdAddressLabel => 'العنوان';

  @override
  String get addAdAddressHint => 'ابحث بالعربية أو بالإنجليزية';

  @override
  String get addAdAddressNoResults => 'لا توجد عناوين مطابقة.';

  @override
  String get addAdAddressFailed =>
      'تعذر البحث عن العنوان. يمكنك وضع الدبوس على الخريطة.';

  @override
  String get addAdUseLocation => 'الموقع الحالي';

  @override
  String get addAdClearPin => 'إزالة الدبوس';

  @override
  String get addAdLocationDenied =>
      'اسمح بالوصول إلى الموقع لاستخدام موضعك الحالي. يمكنك أيضًا وضع دبوس على الخريطة.';

  @override
  String get addAdLocationUnavailable =>
      'الموقع الحالي غير متاح. ضع دبوسًا على الخريطة بدلًا من ذلك.';

  @override
  String get listingPriceOnRequest => 'السعر عند التواصل';

  @override
  String get listingPriceNotSpecified => 'السعر غير محدد';

  @override
  String get listingNotFoundTitle => 'الإعلان غير متاح';

  @override
  String get listingNotFoundMessage => 'لم يعد هذا الإعلان منشورًا.';

  @override
  String get similarListings => 'إعلانات مشابهة';

  @override
  String get listingVideoLabel => 'فيديو';

  @override
  String get listingPlayVideo => 'تشغيل الفيديو';

  @override
  String get listingPauseVideo => 'إيقاف الفيديو';

  @override
  String listingPhotoCount(int current, int total) {
    return '$current من $total';
  }

  @override
  String get adsLoadFailedTitle => 'تعذر تحميل الإعلانات';

  @override
  String get adsLoadFailedMessage => 'تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get adsLoadQuotaMessage =>
      'الإعلانات محفوظة. وصل Supabase إلى حد الخطة المجانية لنقل البيانات، لذلك يتعذر تحميل الإعلانات حتى يتجدد الحد.';

  @override
  String get menuOpen => 'القائمة';

  @override
  String get menuClose => 'إغلاق القائمة';

  @override
  String get menuGuestHint =>
      'سجّل الدخول لفتح المفضلة والإعلانات والمتابعة والإشعارات والدعم.';

  @override
  String get menuAbout => 'من نحن';

  @override
  String get menuDeveloper => 'عن المطوّر';

  @override
  String get menuDeveloperTitle => 'عن المطوّر';

  @override
  String get menuDeveloperName => 'عبدالرحمن الشبلاوي';

  @override
  String get menuDeveloperApp => 'السور | ALSOOR';

  @override
  String get menuDeveloperRole => 'مطور تطبيق السور | ALSOOR';

  @override
  String get menuDeveloperWebsite => 'https://vyron.me';

  @override
  String get menuDeveloperBody =>
      'انطلق مشروع السور من رؤية طموحة لتقديم تجربة عصرية ومتكاملة في عالم البيع والشراء، تجمع بين سهولة الاستخدام والتصميم الاحترافي والتقنيات الحديثة.\n\nيسعى المطوّر عبدالرحمن الشبلاوي إلى بناء حلول رقمية مبتكرة، مع التركيز على الجودة والأداء وتطوير تجربة المستخدم باستمرار.\n\nمن فكرة بسيطة إلى منصة بطموح كبير.';

  @override
  String get menuAboutTitle => 'عن الـسـور';

  @override
  String get menuAboutBody =>
      'عن السور\nالـسـور سوق إعلانات مبوبة للأفراد والشركات. هو مكان لتصفح الإعلانات العامة ونشر إعلانك والتواصل مع الطرف الآخر داخل التطبيق. تُعرض الإعلانات العامة داخل السوق.\n\nكيف يعمل\nيتصفح المشتري ما هو معروض، ويصف البائع ما لديه. توفّر الـسـور الإعلان والمحادثة والحساب. هي لا تشتري الأشياء ولا تبيعها، ولا تحتفظ بثمنها.\n\nإعلانات مجانية\nنشر الإعلان لا يفرض رسوم نشر داخل التطبيق. النشر غير مقيّد بعدد الإعلانات النشطة. إعلان الشركة يبقى مشروطًا باعتماد الشركة.\n\nمدة الإعلان\nيبقى الإعلان المنشور نشطًا إلى أن يحذفه صاحبه أو يعلّمه مباعًا أو تراجعه الإدارة. لا ينتهي الإعلان بسبب عمره.\n\nالأقسام\nينتمي كل إعلان إلى قسم واحد من ستة عشر قسمًا: المركبات، العقارات، الإلكترونيات، المقاولات، الخدمات، التخييم، الرياضة، الحيوانات، الأزياء، ألعاب الأطفال، الزراعة والمشاتل والحدائق، الهدايا، الأثاث، الوظائف، التعليم، أو متنوع.\n\nالتواصل\nيمكن للمستخدم المسجّل مراسلة مستخدم مسجّل آخر من الإعلان أو من صفحته. المتابعة ليست شرطًا. يمكن استخدام رقم الهاتف المنشور للاتصال أو لفتح واتساب. يستطيع الزائر التصفح. أما النشر والمتابعة والمراسلة فتحتاج إلى حساب.\n\nالسلامة والمراجعة\nيبقى الإعلان عامًا فقط ما دام نشطًا. يمكن للـسـور إخفاء إعلان أو إيقاف حساب يخالف الشروط، بما في ذلك المحتوى الاحتيالي أو الممنوع. تبقى المفضلة والمتابعات والرسائل مع الحساب الذي أنشأها. التطبيق متاح بالعربية والإنجليزية، وبمظهر فاتح أو داكن أو حسب النظام.\n\nالدعم والخصوصية\nتُرسل الأسئلة وطلبات الخصوصية ومساعدة الحساب إلى الدعم الفني داخل التطبيق. لم تنشر الـسـور رقم سجل تجاري أو عنوانًا بريديًا هنا.';

  @override
  String get menuFollows => 'المتابعون والمتابَعون';

  @override
  String get menuFollowers => 'المتابعون';

  @override
  String get menuFollowing => 'أتابع';

  @override
  String get menuFollowersEmpty => 'لا يوجد متابعون بعد.';

  @override
  String get menuFollowingEmpty => 'لا تتابع أحدًا بعد.';

  @override
  String get menuProfileUnavailable => 'الملف غير متاح';

  @override
  String get menuCompanyUnavailable => 'الشركة غير متاحة';

  @override
  String get menuNotifications => 'الإشعارات';

  @override
  String get menuNotificationsHistory =>
      'تبقى الإشعارات المقروءة وغير المقروءة في هذه القائمة.';

  @override
  String get menuNotificationsEmptyTitle => 'لا توجد إشعارات';

  @override
  String get menuNotificationsEmptyMessage =>
      'ستظهر هنا تحديثات الإعلانات والرسائل وردود الدعم.';

  @override
  String get menuNotificationFallback => 'إشعار';

  @override
  String get menuMarkAllRead => 'تعليم الكل كمقروء';

  @override
  String get noticeDelete => 'حذف';

  @override
  String get noticeDeleteAll => 'حذف الكل';

  @override
  String get noticeDeleteAllTitle => 'حذف كل الإشعارات؟';

  @override
  String get noticeDeleteAllBody => 'سيؤدي ذلك إلى إزالتها من حسابك.';

  @override
  String get noticeDeleteFailed => 'تعذر حذف الإشعار.';

  @override
  String get menuNotificationSettings => 'إعدادات الإشعارات';

  @override
  String get menuAllNotifications => 'كل الإشعارات';

  @override
  String get menuAllNotificationsOn =>
      'تنبيهات التطبيق مفعّلة لكل أنواع الإشعارات.';

  @override
  String get menuAllNotificationsOff =>
      'تنبيهات التطبيق متوقفة لكل أنواع الإشعارات.';

  @override
  String get menuCategoryAlerts => 'تنبيهات الأقسام';

  @override
  String get menuCategoryAlertsUnavailable =>
      'التنبيهات المنفصلة لكل قسم غير متاحة. تُحفظ التفضيلات حسب نوع الإشعار، ولا يوجد إعداد لكل قسم يمكن حفظه.';

  @override
  String get menuWebQr => 'رمز QR للموقع';

  @override
  String get menuWebQrMissingTitle => 'لا يوجد عنوان موقع';

  @override
  String get menuWebQrMissingMessage =>
      'لا يوجد عنوان موقع عام مُعدّ لـ الـسـور، لذلك لا يوجد رمز QR لعرضه.';

  @override
  String get menuSupport => 'الدعم الفني';

  @override
  String get menuLiveSupport => 'الدعم المباشر';

  @override
  String get liveSupportOpening => 'جارٍ فتح الدعم المباشر…';

  @override
  String get liveSupportUnavailable =>
      'الدعم المباشر غير متاح حتى يُعيَّن حساب الدعم الرسمي.';

  @override
  String get liveSupportFailed => 'تعذر فتح الدعم المباشر. حاول مرة أخرى.';

  @override
  String get liveSupportSendFailed =>
      'تعذر إرسال الرسالة. لم تُحفظ، حاول مرة أخرى.';

  @override
  String get liveSupportMessageInvalid =>
      'الرسالة فارغة أو أطول من الحد المسموح.';

  @override
  String get liveSupportResolved =>
      'تم حل المشكلة. هذه المحادثة مغلقة والسجل محفوظ.';

  @override
  String get liveSupportResolve => 'تم حل المشكلة';

  @override
  String get liveSupportResolveTitle => 'إغلاق المحادثة';

  @override
  String get liveSupportResolveBody =>
      'هل تريد إغلاق هذه المحادثة بعد حل المشكلة؟ لن يستطيع المستخدم إرسال رسائل جديدة، ويبقى السجل محفوظاً.';

  @override
  String get liveSupportResolveFailed => 'تعذر إغلاق المحادثة.';

  @override
  String get adminStartConversation => 'بدء محادثة';

  @override
  String get menuSupportNew => 'تذكرة جديدة';

  @override
  String get menuSupportSubject => 'الموضوع';

  @override
  String get menuSupportMessage => 'الرسالة';

  @override
  String get menuSupportSend => 'إرسال';

  @override
  String get menuSupportSubjectInvalid => 'أدخل موضوعًا بين 3 و150 حرفًا.';

  @override
  String get menuSupportMessageInvalid => 'أدخل رسالة بين حرف واحد و5000 حرف.';

  @override
  String get menuSupportEmptyTitle => 'لا توجد تذاكر دعم';

  @override
  String get menuSupportEmptyMessage =>
      'ابدأ محادثة مع الـسـور. يظهر رد المسؤول في المحادثة نفسها.';

  @override
  String get menuSupportRefreshHint => 'تظهر الرسائل هنا فور وصولها.';

  @override
  String get menuSupportClose => 'إغلاق التذكرة';

  @override
  String get menuSupportReopen => 'إعادة فتح التذكرة';

  @override
  String get menuSupportYou => 'أنت';

  @override
  String get menuSupportStaff => 'دعم الـسـور';

  @override
  String get menuSupportCustomer => 'العميل';

  @override
  String get menuSupportClosed => 'هذه التذكرة مغلقة.';

  @override
  String get menuSupportStatusOpen => 'مفتوحة';

  @override
  String get menuSupportStatusInProgress => 'قيد المعالجة';

  @override
  String get menuSupportStatusPending => 'بانتظارك';

  @override
  String get menuSupportStatusResolved => 'تم الحل';

  @override
  String get menuSupportStatusClosed => 'مغلقة';

  @override
  String get supportCategoryHeading => 'نوع المشكلة';

  @override
  String get supportCategoryAccount => 'الحساب';

  @override
  String get supportCategoryListing => 'الإعلان';

  @override
  String get supportCategoryCompany => 'الشركة';

  @override
  String get supportCategoryChat => 'المحادثة';

  @override
  String get supportCategoryJobs => 'الوظائف';

  @override
  String get supportCategorySafety => 'السلامة';

  @override
  String get supportCategoryTechnical => 'مشكلة تقنية';

  @override
  String get supportCategoryOther => 'أخرى';

  @override
  String get menuTerms => 'الشروط والأحكام';

  @override
  String get menuTermsBody =>
      'تنطبق هذه الشروط على استخدامك لتطبيق الـسـور في دول مجلس التعاون الخليجي. تصف كيف تعمل الحسابات والإعلانات والرسائل. هي ليست سجلًا تجاريًا ولا تعد بنتيجة قانونية محددة.\n\nتسجيل الحساب والأهلية. تحتاج إلى حساب لتنشر أو تتابع أو تراسل أو تتواصل مع الدعم. تقدّم اسمًا وبريدًا إلكترونيًا وكلمة مرور. يجب أن تكون قادرًا على الارتباط بالحساب الذي تفتحه. لا يفتح الشخص حسابًا لغيره من دون صلاحية. أنت مسؤول عن النشاط ضمن حسابك، بما في ذلك الحفاظ على بيانات الدخول سرية.\n\nمسؤوليات المستخدم. استخدم التطبيق بشكل قانوني. لا تعطل الآخرين أو الخدمة أو أمنها. لا تنشر محتوى لا تملك حق مشاركته. ينبغي أن تكون المعلومات التي تنشرها صحيحة بحسب علمك.\n\nقواعد الإعلان المجاني وانتهاء الصلاحية. نشر الإعلان لا يفرض رسوم نشر داخل التطبيق. يبقى الإعلان المنشور نشطًا إلى أن يحذفه صاحبه أو يعلّمه مباعًا أو تراجعه الإدارة. لا ينتهي الإعلان بسبب عمره. لا يظهر الإعلان المحذوف أو المباع أو الذي خضع للمراجعة كإعلان عام.\n\nعدد الإعلانات. الإعلانات النشطة غير مقيّدة بنوع الحساب. إعلان الشركة يبقى مشروطًا باعتماد الشركة. تبقى المسودات والإعلانات التي لم تعد نشطة في الحساب.\n\nالإعلانات الممنوعة والاحتيالية. لا تعرض ما هو غير قانوني أو مسروق أو غير آمن أو مضلل. لا تنتحل صفة شخص أو شركة. لا تستخدم الإعلان لجمع المال أو المعلومات بذريعة كاذبة. يجب أن تتعلق الصور والفيديو والوصف بما يُعرض.\n\nالمراجعة والتعليق. قد تراجع الـسـور الإعلانات والحسابات. يمكن إخفاء إعلان، ويمكن تعليق حساب أو حظره، عند مخالفة هذه الشروط أو عند حاجة بلاغ إلى المراجعة. لا تعني المراجعة أن كل إعلان فُحص، ولا تعني أن الإعلان غير المفحوص معتمد.\n\nالمشتري والبائع. تتعاملان مع بعضكما. اتفقا على السلعة والسعر والمكان والدفع بينكما. تحققا مما تشتريانه أو تبيعانه قبل التسليم. الـسـور ليست طرفًا في هذا التسليم.\n\nلا ضمان للصفقات. لا تضمن الـسـور أن الإعلان دقيق، أو أن الشخص سيرد، أو أن اللقاء آمن، أو أن البيع سيكتمل. المحادثة أو رقم الهاتف أو المتابعة ليست وعدًا بالشراء أو البيع.\n\nالملكية الفكرية. يبقى اسم الـسـور وتصميم التطبيق وبرمجته لمالكيه. تحتفظ بحقوق النص والصور والفيديو التي ترسلها، وتسمح لـ الـسـور بتخزينها وعرضها لكي يعمل الإعلان والصفحة والرسائل. لا ترفع محتوى ينتهك حقوق غيرك.\n\nالتعليق وإنهاء الحساب. يمكنك التوقف عن استخدام التطبيق في أي وقت. يمكن لـ الـسـور تعليق حساب أو إغلاقه إذا خالف هذه الشروط أو استُخدم للاحتيال أو أنشأ خطرًا أمنيًا. إغلاق الحساب لا يلغي بذاته رسالة أو إعلانًا وصل إلى الآخرين، إلا إذا حذفته الخدمة أو أخفته.\n\nالنزاعات والقوانين الواجبة التطبيق. حاول حل الخلاف مع الطرف الآخر أولًا. استخدم الدعم الفني داخل التطبيق عندما تحتاج إلى مساعدة في الخدمة. لا تسمي هذه الشروط محكمة أو جهة تسجيل أو رقم شركة، لأنه لم يُنشر شيء من ذلك في التطبيق. القوانين الواجبة هي قوانين المكان الذي تستخدم فيه الخدمة، من دون أن تدّعي الـسـور اختصاص جهة بعينها.\n\nتظهر هذه الشروط داخل التطبيق وقد تُحدَّث. استمرارك في الاستخدام بعد التحديث يعني أنك تستخدم الشروط المعروضة حينها.';

  @override
  String get menuPrivacy => 'سياسة الخصوصية';

  @override
  String get menuPrivacyBody =>
      'تصف هذه السياسة المعلومات التي تخزّنها الـسـور لكي يعمل التطبيق. هي لا تضيف ضمانًا قانونيًا يتجاوز ما تفعله الخدمة فعلًا. تذهب أسئلة الخصوصية إلى الدعم الفني داخل التطبيق. لم يُنشر هنا بريد إلكتروني منفصل للخصوصية.\n\nمعلومات الحساب. يخزّن التسجيل اسمك وبريدك الإلكتروني واللغة التي تختارها. تُدار كلمة المرور بواسطة خدمة تسجيل الدخول ولا تُعرض في التطبيق. يخزّن الحساب أيضًا الحالة اللازمة لتسجيل الدخول، مثل كون الحساب نشطًا أو مقيّدًا.\n\nصور الإعلان والفيديو والموقع. يخزّن الإعلان العنوان والوصف والسعر والقسم والبلد أو المدينة التي تختارها. تُخزَّن الصور والفيديو الاختياري ليظهرا في الإعلان. إذا وضعت دبوسًا على الخريطة، يُحفظ خط العرض وخط الطول. إذا لم تضع دبوسًا، لا يُحفظ موقع خريطة لهذا الإعلان.\n\nالرسائل والمرفقات. تُحفظ الرسائل بين المستخدمين مع المحادثة، بما في ذلك النص ووقت الإرسال. يمكن للخدمة أيضًا حفظ مرفقات الصورة والفيديو والمستند والصوت على الرسالة. تُحفظ تذاكر الدعم وردودها مع حسابك. المتابعة ليست شرطًا قبل المحادثة.\n\nأرقام التواصل وظهورها. يُحفظ رقم الهاتف على الإعلان عندما تدخله. يظهر لمن يشاهد الإعلان فقط إذا وافقت على نشره. إعدادات التواصل الخاصة بك ليست هي الرقم المنشور. يمكنك إيقاف المحادثة لحسابك، ولا يستطيع الشخص المحظور مراسلتك.\n\nالتخزين والأمان. تُخزَّن بيانات الحساب والإعلان والرسالة والملف بواسطة خدمة تسجيل الدخول وقاعدة البيانات المهيأة للتطبيق. الوصول إلى الصفوف الخاصة محدود بقواعد الحساب: يستطيع الزائر قراءة الإعلانات العامة النشطة، وتحتاج العناصر الخاصة مثل الرسائل إلى المشارك المسجّل. لا توجد طريقة تخزين آمنة تمامًا، ولا تعد هذه السياسة بأن الوصول غير المصرح به مستحيل.\n\nالإشعارات وأذونات الجهاز. قد يطلب التطبيق إذن مكتبة الصور والكاميرا والميكروفون والموقع عند إضافة إعلان، وإذن الإشعارات عندما تسمح بالتنبيهات. يمكن تشغيل تنبيهات التطبيق والإشعارات الفورية أو إيقافها معًا من إعدادات الإشعارات. لا يُحفظ مفتاح منفصل لكل قسم. يمكن أن ينشئ المتابع الجديد والرسالة الجديدة ورد الدعم إشعارًا عندما تكون التنبيهات مفعّلة.\n\nالاحتفاظ والحذف. تبقى المعلومات ما دام الحساب والإعلان أو المحادثة المرتبطة موجودين. يمكنك أن تطلب من الدعم الفني داخل التطبيق حذف الحساب. عندما يُسجَّل طلب الحذف، يُجدول بعد 14 يومًا ويمكن إلغاؤه وهو ما زال معلّقًا. الحذف المكتمل يزيل الحساب، وقد تبقى بعض السجلات مثل طلب الحذف نفسه كسجل تشغيلي. قد تبقى الرسائل والإعلانات ظاهرة للطرف الآخر إلى أن تحذفها الخدمة أو تخفيها.\n\nحقوق الخصوصية. يمكنك رؤية تفاصيل الحساب التي يسمح التطبيق بتعديلها وتحديثها، وإيقاف الإشعارات، وإلغاء نشر رقم التواصل على إعلان تديره، وإلغاء متابعة شخص، وسؤال الدعم عن المعلومات المحفوظة لحسابك. لا تنشر الـسـور جهة رقابية منفصلة أو عنوانًا بريديًا في هذا التطبيق، لذلك تُعالَج هذه الطلبات عبر الدعم الفني.\n\nخدمات الغير. يوفّر خدمة تسجيل الدخول وتخزين قاعدة البيانات وتخزين الملفات الجهة المهيأة للتطبيق. تفتح اتجاهات الخريطة في تطبيق الخرائط الذي تختاره. يفتح الاتصال وواتساب في تطبيقيهما عند الضغط، باستخدام رقم نشره البائع. لتلك الخدمات سياساتها الخاصة. لا تبيع الـسـور معلوماتك كمنتج لهذا التطبيق.\n\nالدعم واستفسارات الخصوصية. استخدم الدعم الفني من القائمة الجانبية. صف الطلب في التذكرة. يظهر الرد في المحادثة نفسها. لا ترسل كلمات المرور أو أرقام بطاقات الدفع كاملة في رسالة.\n\nحذف الحساب. يمكن حذف الحساب المسجّل من القائمة الجانبية بعد تأكيد كلمة المرور مرة أخرى. حذف الحساب يزيل سجل تسجيل الدخول والملف. تُزال مع الملف الإعلانات الشخصية والمتابعات والمفضلة والإشعارات وعمليات الحظر وتذاكر الدعم المخزّنة على ذلك الحساب. ينتقل الإعلان المنشور باسم شركة إلى مالك تلك الشركة. تبقى الرسائل التي أُرسلت في محادثة الطرف الآخر، ويُمسح مرجع المرسل. يُمسح مرجع المشتري أو البائع على المحادثة. لا يُحذف حساب يملك شركة ما دامت تلك الشركة موجودة. لا يُحذف حساب المسؤول.';

  @override
  String get menuFavoritesEmptyTitle => 'لا توجد مفضلة بعد';

  @override
  String get menuFavoritesEmptyMessage => 'ستظهر هنا الإعلانات التي تحفظها.';

  @override
  String get menuFavoriteUnavailable => 'لم يعد هذا الإعلان متاحًا.';

  @override
  String get menuMyAdsEmptyTitle => 'لا توجد إعلانات بعد';

  @override
  String get menuMyAdsEmptyMessage =>
      'ستظهر هنا الإعلانات التي تنشرها، بما فيها المسودات.';

  @override
  String get menuStatusDraft => 'مسودة';

  @override
  String get menuStatusActive => 'نشط';

  @override
  String get menuStatusReserved => 'محجوز';

  @override
  String get menuStatusSold => 'مباع';

  @override
  String get menuStatusExpired => 'منتهٍ';

  @override
  String get menuStatusSuspended => 'موقوف';

  @override
  String get menuStatusRemoved => 'محذوف';

  @override
  String get menuAuthFavorites => 'سجّل الدخول لرؤية مفضلتك.';

  @override
  String get menuAuthMyAds => 'سجّل الدخول لرؤية إعلاناتك.';

  @override
  String get menuAuthFollows => 'سجّل الدخول لرؤية المتابعين ومن تتابعهم.';

  @override
  String get menuAuthNotifications => 'سجّل الدخول لرؤية إشعاراتك.';

  @override
  String get menuAuthNotificationSettings =>
      'سجّل الدخول لتغيير إعدادات الإشعارات.';

  @override
  String get menuAuthSupport => 'سجّل الدخول للتواصل مع الدعم.';

  @override
  String get menuCouldNotLoad => 'تعذر التحميل';

  @override
  String get menuAccountNotConfigured =>
      'هذه الميزة غير متاحة لأن Supabase غير مُعدّ.';

  @override
  String get menuAccountNotSignedIn => 'سجّل الدخول لاستخدام هذه الميزة.';

  @override
  String get menuAccountInvalid => 'تحقق من البيانات ثم حاول مرة أخرى.';

  @override
  String get menuAccountRateLimited => 'طلبات كثيرة. حاول لاحقًا.';

  @override
  String get menuAccountClosed => 'هذه التذكرة مغلقة.';

  @override
  String get menuAccountNotFound => 'تعذر العثور على هذا.';

  @override
  String get menuAccountNetwork =>
      'تعذر الوصول إلى الـسـور. تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get menuAccountUnknown => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get addAdPhoneLabel => 'رقم الجوال';

  @override
  String get addAdPhoneHint => 'الرقم بدون رمز الدولة';

  @override
  String get addAdPhoneInvalid => 'أدخل رقم جوال صحيحًا للدولة المحددة.';

  @override
  String get addAdPhoneConsent => 'أوافق على نشر هذا الرقم مع الإعلان.';

  @override
  String get addAdPhoneConsentError => 'وافق على نشر رقم الجوال قبل النشر.';

  @override
  String get addAdContactRequired => 'أضف رقم جوال صحيحًا ووافق على نشره.';

  @override
  String get addAdDialKw => 'الكويت (+965)';

  @override
  String get addAdDialSa => 'السعودية (+966)';

  @override
  String get addAdDialAe => 'الإمارات (+971)';

  @override
  String get addAdDialQa => 'قطر (+974)';

  @override
  String get addAdDialBh => 'البحرين (+973)';

  @override
  String get addAdDialOm => 'عُمان (+968)';

  @override
  String get listingSeller => 'البائع';

  @override
  String get listingSpecsTitle => 'المواصفات';

  @override
  String get listingSpecsOverview => 'نظرة عامة';

  @override
  String get listingSpecsDetails => 'التفاصيل';

  @override
  String get listingViewSeller => 'عرض ملف البائع';

  @override
  String get listingCall => 'اتصال';

  @override
  String get listingWhatsApp => 'واتساب';

  @override
  String get listingShare => 'مشاركة الإعلان';

  @override
  String get listingCopyLink => 'نسخ الرابط';

  @override
  String get listingLinkCopied => 'تم نسخ الرابط';

  @override
  String get listingChat => 'محادثة';

  @override
  String get listingChatUnavailable => 'هذا البائع لا يستقبل المحادثات.';

  @override
  String get listingChatFailed => 'تعذر بدء المحادثة. حاول مرة أخرى.';

  @override
  String get listingContactFailed => 'تعذر فتح وسيلة التواصل.';

  @override
  String get listingVideoLoading => 'جارٍ تحميل الفيديو…';

  @override
  String get listingVideoRetry => 'حاول مرة أخرى';

  @override
  String get listingMute => 'كتم';

  @override
  String get listingUnmute => 'إلغاء الكتم';

  @override
  String get listingFullscreen => 'ملء الشاشة';

  @override
  String get listingClose => 'إغلاق';

  @override
  String get myAdsUpdatePhone => 'تحديث الرقم';

  @override
  String get myAdsPhoneSaved => 'تم تحديث رقم التواصل.';

  @override
  String get myAdsPhoneTitle => 'رقم التواصل';

  @override
  String listingMediaCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get listingDirections => 'الاتجاهات';

  @override
  String get listingDirectionsFailed => 'تعذر فتح خرائط Google.';

  @override
  String get addAdCoreLocked =>
      'لا يمكن تغيير الفئة والدولة إلا قبل نشر الإعلان.';

  @override
  String get myAdsSectionActive => 'النشطة';

  @override
  String get myAdsSectionExpired => 'المنتهية';

  @override
  String get myAdsSectionDrafts => 'المسودات';

  @override
  String get myAdsSectionOther => 'أخرى';

  @override
  String get myAdsEdit => 'تعديل';

  @override
  String get myAdsDelete => 'حذف الإعلان';

  @override
  String get myAdsRepublish => 'إعادة النشر';

  @override
  String get myAdsPublish => 'نشر';

  @override
  String get myAdsDeleteTitle => 'حذف هذا الإعلان؟';

  @override
  String get myAdsDeleteBody =>
      'سيُزال الإعلان من الـسـور. لا يمكن التراجع عن ذلك.';

  @override
  String get myAdsDeleteConfirm => 'حذف';

  @override
  String get myAdsCancel => 'إلغاء';

  @override
  String get myAdsRepublished => 'أصبح إعلانك منشورًا من جديد.';

  @override
  String get myAdsDeleted => 'تم حذف الإعلان.';

  @override
  String get myAdsSaved => 'تم حفظ التعديلات بنجاح';

  @override
  String get myAdsNotRenewable => 'لا يمكن إعادة نشر هذا الإعلان.';

  @override
  String get myAdsMediaInvalid => 'تحقق من الصور والفيديو ثم حاول مرة أخرى.';

  @override
  String get myAdsCategoryLocked =>
      'تبقى الفئة والدولة كما نُشرتا. يمكنك تغيير المدينة.';

  @override
  String get editAdTitle => 'تعديل الإعلان';

  @override
  String get editAdSave => 'حفظ';

  @override
  String get editAdSaving => 'جارٍ الحفظ…';

  @override
  String get editAdPhotos => 'الصور';

  @override
  String get editAdAddPhoto => 'إضافة صورة';

  @override
  String get editAdVideo => 'فيديو';

  @override
  String get editAdAddVideo => 'إضافة فيديو';

  @override
  String get editAdRemove => 'إزالة';

  @override
  String get editAdMoveBack => 'تحريك للخلف';

  @override
  String get editAdMoveForward => 'تحريك للأمام';

  @override
  String get notifyGroupsTitle => 'أنواع الإشعارات';

  @override
  String get notifyGroupSubtitle => 'تنبيهات داخل التطبيق لهذه المجموعة.';

  @override
  String get notifyGroupMessages => 'الرسائل';

  @override
  String get notifyGroupReactions => 'تفاعلات الإعلان';

  @override
  String get notifyGroupSupport => 'الدعم';

  @override
  String get notifyGroupFollows => 'المتابعات';

  @override
  String get notifyGroupListings => 'الإعلانات';

  @override
  String get notifyGroupFindIt => 'دَوّر لي';

  @override
  String get notifyGroupAccount => 'الحساب';

  @override
  String get pushNotConfigured =>
      'هذا الإصدار لا يتضمن مشروع Firebase، لذلك لا يمكن إرسال إشعارات الدفع. إشعارات التطبيق تصل كالمعتاد. يبدأ الدفع بعد ضبط FIREBASE_API_KEY وFIREBASE_APP_ID وFIREBASE_MESSAGING_SENDER_ID وFIREBASE_PROJECT_ID.';

  @override
  String get browseCountryTitle => 'اختر بلدك';

  @override
  String get browseCountryMessage =>
      'الموقع غير متاح أو خارج دول الخليج. اختر بلدًا لعرض إعلاناته. يمكنك تغييره من الإعدادات.';

  @override
  String get browseCountryOutside =>
      'يدعم السور حاليًا الكويت والسعودية والإمارات وقطر والبحرين وعُمان. اختر دولة مدعومة لعرض إعلاناتها.';

  @override
  String get browseCountryPermission =>
      'إذن الموقع مغلق أو غير متاح، لذلك لا يستطيع السور تحديد بلدك. اختر دولة مدعومة للمتابعة. يمكنك السماح بالموقع من الإعدادات.';

  @override
  String get browseCountryOpenSettings => 'فتح الإعدادات';

  @override
  String get browseCountryLabel => 'البلد';

  @override
  String get accountCountryMessage =>
      'اختر دولة الخليج لحسابك. يمكنك تغييرها لاحقًا من الإعدادات.';

  @override
  String get settingsSectionAccount => 'الحساب';

  @override
  String get settingsSectionNotifications => 'الإشعارات';

  @override
  String get settingsSectionPreferences => 'التفضيلات';

  @override
  String get settingsWhatsapp => 'واتساب';

  @override
  String get settingsContactUs => 'تواصل معنا';

  @override
  String get settingsWhatsappFailed => 'تعذر فتح واتساب.';

  @override
  String get settingsTiktokFailed => 'تعذر فتح TikTok.';

  @override
  String get adminDashboard => 'لوحة الإدارة';

  @override
  String get adminDenied => 'هذا الحساب ليس حساب مسؤول.';

  @override
  String get adminStats => 'الإحصاءات';

  @override
  String get adminUsers => 'المستخدمون';

  @override
  String get adminListings => 'الإعلانات';

  @override
  String get adminCategories => 'الفئات';

  @override
  String get adminCompanies => 'الشركات';

  @override
  String get adminDocuments => 'مستندات الشركات';

  @override
  String get adminLicenses => 'رخص الشركات';

  @override
  String get adminJobs => 'الوظائف والطلبات';

  @override
  String get adminReports => 'البلاغات';

  @override
  String get adminAppeals => 'الطعون';

  @override
  String get adminCases => 'نشاط يحتاج إلى مراجعة';

  @override
  String get adminFraud => 'نشاط يحتاج إلى مراجعة';

  @override
  String get adminBanners => 'سلايدر الإعلانات';

  @override
  String get adminAnnouncements => 'الإشعارات العامة';

  @override
  String get adminAudienceAll => 'الجميع';

  @override
  String get adminSettings => 'قواعد العمل';

  @override
  String get adminAudit => 'سجل المراجعة';

  @override
  String get adminSearch => 'بحث';

  @override
  String get adminSearchByUserNumber => 'البحث برقم المستخدم';

  @override
  String get adminUserNotFound => 'لم يتم العثور على المستخدم';

  @override
  String get adminVerifyAccount => 'توثيق الحساب';

  @override
  String adminVerifyAccountConfirm(String name, int number) {
    return 'توثيق حساب $name برقم المستخدم $number؟';
  }

  @override
  String get adminAccountVerified => 'الحساب موثّق';

  @override
  String get adminUserListingsEmpty => 'لا توجد إعلانات لهذا الحساب.';

  @override
  String get adminAccountCreated => 'تاريخ إنشاء الحساب';

  @override
  String get adminReason => 'السبب';

  @override
  String get adminSuspend => 'إيقاف';

  @override
  String get adminReactivate => 'إعادة التفعيل';

  @override
  String get adminHide => 'إخفاء';

  @override
  String get adminRestore => 'استعادة';

  @override
  String get adminRemove => 'إزالة';

  @override
  String get adminApprove => 'قبول';

  @override
  String get adminReject => 'رفض';

  @override
  String get adminVerify => 'توثيق';

  @override
  String get adminStaff => 'الموظفون';

  @override
  String get adminResolved => 'تم الحل';

  @override
  String get adminInProgress => 'قيد المعالجة';

  @override
  String get adminClosed => 'مغلق';

  @override
  String get adminTitleEn => 'العنوان بالإنجليزية';

  @override
  String get adminTitleAr => 'العنوان بالعربية';

  @override
  String get adminBodyEn => 'الرسالة بالإنجليزية';

  @override
  String get adminBodyAr => 'الرسالة بالعربية';

  @override
  String get homeThemeToggle => 'فاتح أو داكن';

  @override
  String get smartMin => 'من';

  @override
  String get smartMax => 'إلى';

  @override
  String get smartYear => 'السنة';

  @override
  String get saveSearch => 'حفظ البحث';

  @override
  String get searchSaved =>
      'تم حفظ البحث. الإعلانات المطابقة الجديدة تصل إلى إشعاراتك.';

  @override
  String get mapSearch => 'الخريطة';

  @override
  String get mapAny => 'الكل';

  @override
  String get mapKm => 'كم';

  @override
  String get mapNearMe => 'قريب مني';

  @override
  String get mapEmpty => 'لا توجد إعلانات بموقع عام تطابق هذه التصفية.';

  @override
  String get nearby => 'حولك';

  @override
  String get nearbyDenied =>
      'اسمح بالوصول إلى الموقع لتصفية الإعلانات حسب المسافة.';

  @override
  String get nearbyUnavailable => 'الموقع غير متاح على هذا الجهاز.';

  @override
  String get nearbyEmpty => 'لا توجد إعلانات بموقع محفوظ داخل هذه المسافة.';

  @override
  String get nearbyAll => 'كل الأقسام';

  @override
  String get nearbySearch => 'ابحث بالعنوان أو الكلمات';

  @override
  String get nearbyMyLocation => 'موقعي';

  @override
  String get nearbyPlace => 'اضغط مطولاً على الخريطة لاختيار مكان البحث.';

  @override
  String get nearbyOpen => 'افتح الإعلان';

  @override
  String get videoFeed => 'الفيديو';

  @override
  String get videoEmpty => 'لا توجد فيديوهات للإعلانات بعد.';

  @override
  String get videoDetails => 'التفاصيل';

  @override
  String get videoPlay => 'تشغيل أو إيقاف';

  @override
  String get videoMute => 'كتم';

  @override
  String get priceHistory => 'سجل السعر';

  @override
  String get priceReduced => 'انخفض';

  @override
  String get priceRaised => 'ارتفع';

  @override
  String get verifiedBadge => 'موثّق';

  @override
  String get compareAdd => 'قارن';

  @override
  String get compareRemove => 'إزالة من المقارنة';

  @override
  String get compareOpen => 'فتح المقارنة';

  @override
  String get compareFull => 'يمكن مقارنة 3 إعلانات كحد أقصى.';

  @override
  String get compareCategory => 'اختر إعلانات من نفس القسم.';

  @override
  String get compareTitle => 'مقارنة';

  @override
  String get compareEmpty => 'أضف إعلانين أو ثلاثة من نفس القسم.';

  @override
  String get comparePrice => 'السعر';

  @override
  String get compareCity => 'الموقع';

  @override
  String get compareCondition => 'الحالة';

  @override
  String get analyticsViews => 'المشاهدات';

  @override
  String get analyticsContacts => 'التواصل';

  @override
  String get analyticsFavorites => 'المفضلة';

  @override
  String get analyticsShares => 'المشاركات';

  @override
  String get analyticsWeek => '7 أيام';

  @override
  String get analyticsMonth => '30 يومًا';

  @override
  String get adminUnverify => 'إلغاء التوثيق';

  @override
  String get adminVerifiedNow => 'موثق';

  @override
  String get adminVerificationDenied => 'تغيير التوثيق متاح للمشرف فقط.';

  @override
  String get adminVerificationIneligible =>
      'لا يمكن توثيق هذا الحساب وهو غير نشط.';

  @override
  String get accountIndividual => 'فرد';

  @override
  String get accountCompany => 'شركة';

  @override
  String get companySetupTitle => 'حساب الشركة';

  @override
  String get companyPending => 'يراجع المشرف الشركة قبل أن تتمكن من النشر.';

  @override
  String get companyTradeName => 'الاسم التجاري';

  @override
  String get companyDescription => 'الوصف';

  @override
  String get companyCountry => 'الدولة';

  @override
  String get companyCategory => 'القسم';

  @override
  String get companyLicense => 'رقم الترخيص التجاري';

  @override
  String get companyLicensePublicNotice =>
      'سيظهر رقم الترخيص التجاري في الملف العام للشركة.';

  @override
  String get companyAuthority => 'جهة الإصدار';

  @override
  String get companyPhone => 'الهاتف';

  @override
  String get companyEmail => 'البريد الإلكتروني للتواصل';

  @override
  String get companyNameRequired => 'أدخل اسم الشركة.';

  @override
  String get companyLicenseRequired => 'أدخل رقم الرخصة أو السجل.';

  @override
  String get companyCountryRequired => 'اختر الدولة.';

  @override
  String get companyPhoneInvalid =>
      'أدخل رقم الهاتف مع رمز الدولة، مثل ‎+96550000000.';

  @override
  String get companyEmailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا.';

  @override
  String get companyExpiry => 'انتهاء الرخصة';

  @override
  String get companyDocument => 'صورة الرخصة';

  @override
  String get adminServices => 'أسعار الخدمات';

  @override
  String get adminEnable => 'تفعيل';

  @override
  String get adminDisable => 'إيقاف';

  @override
  String get adminPrice => 'السعر';

  @override
  String get serviceFree => 'مجاني خلال الإطلاق الحالي.';

  @override
  String servicePrice(String price, String currency) {
    return 'السعر قبل الدفع: $price $currency. لا يتم تحصيل الدفع داخل التطبيق.';
  }

  @override
  String get onboardingSkip => 'تخطّي';

  @override
  String get onboardingBack => 'رجوع';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingStart => 'ابدأ الآن';

  @override
  String get onboardingBrowseTitle => 'تصفّح كل الأقسام';

  @override
  String get onboardingBrowseBody =>
      'استعرض الإعلانات في كل الأقسام، من المركبات والعقارات إلى الإلكترونيات والخدمات.';

  @override
  String get onboardingSearchTitle => 'ابحث واكتشف';

  @override
  String get onboardingSearchBody =>
      'اعثر على المنتجات والخدمات بالبحث في السوق كله.';

  @override
  String get onboardingPublishTitle => 'انشر إعلانك بسهولة';

  @override
  String get onboardingPublishBody =>
      'أضف التفاصيل والصور والسعر، ثم انشر إعلانك بخطوات قليلة.';

  @override
  String get onboardingContactTitle => 'تواصل مع البائع';

  @override
  String get onboardingContactBody =>
      'تواصل مع البائعين عبر المحادثة أو واتساب أو الاتصال.';

  @override
  String get recentlyViewed => 'شاهدته مؤخراً';

  @override
  String get recentlyViewedEmpty => 'الإعلانات التي تفتحها ستظهر هنا.';

  @override
  String get recentlyViewedClear => 'مسح السجل';

  @override
  String get recentlyViewedRemove => 'إزالة';

  @override
  String get instagram => 'تابعنا على Instagram';

  @override
  String get tiktokFollow => 'تابعنا على TikTok';

  @override
  String get advertisingSpace => 'تبي تعرض إعلانك اهني ؟';

  @override
  String get advertisingPlaceholder => 'يمكن أن يظهر إعلانك هنا.';

  @override
  String get advertisingContactLead => 'تبي تعرض إعلانك هنا؟ ';

  @override
  String get advertisingContactAction => 'تواصل مع الإدارة';

  @override
  String get advertisingContactTail => '.';

  @override
  String get menuContactAdministration => 'تواصل مع الإدارة';

  @override
  String get carouselAdvertisingTitle => 'إعلانات السلايدر';

  @override
  String get carouselAdvertisingAuth =>
      'سجّل الدخول لإرسال استفسار عن إعلانات السلايدر.';

  @override
  String get carouselAdvertisingNew => 'استفسار جديد';

  @override
  String get carouselAdvertisingSubject => 'إعلان في السلايدر';

  @override
  String get carouselAdvertisingEmptyTitle => 'لا توجد استفسارات إعلانية';

  @override
  String get carouselAdvertisingEmptyMessage =>
      'أرسل رسالتك وسترد الإدارة في هذه المحادثة.';

  @override
  String get adminAdvertisingInquiries => 'استفسارات الإعلانات';

  @override
  String get supportCategoryAdvertising => 'إعلانات';

  @override
  String get replayTutorial => 'شرح البحث';

  @override
  String get tourFinish => 'إنهاء';

  @override
  String get tourBack => 'السابق';

  @override
  String get tourNext => 'التالي';

  @override
  String get tourSkip => 'تخطي';

  @override
  String get tourFindSearchTitle => 'البحث';

  @override
  String get tourFindSearchBody =>
      'اضغط على البحث للوصول إلى الإعلانات اللي تدور عليها.';

  @override
  String get tourQueryTitle => 'البحث';

  @override
  String get tourQueryBody =>
      'اكتب اسم الإعلان أو المنتج في خانة البحث لعرض النتائج.';

  @override
  String get tourFiltersTitle => 'الفلاتر';

  @override
  String get tourFiltersBody =>
      'استخدم الفلاتر لتحديد السعر والقسم والموقع والحصول على نتائج أدق.';

  @override
  String get tourOpenListingTitle => 'الإعلان';

  @override
  String get tourOpenListingBody =>
      'اضغط على أي إعلان لمشاهدة الصور والسعر والوصف ومعلومات البائع.';

  @override
  String get filterSearch => 'الفلاتر';

  @override
  String get filterShowResults => 'عرض النتائج';

  @override
  String get filterClear => 'مسح الفلاتر';

  @override
  String get filterMinPrice => 'السعر من';

  @override
  String get filterMaxPrice => 'السعر إلى';

  @override
  String get filterPriceInvalid => 'أدخل سعرًا صحيحًا.';

  @override
  String get filterPriceNegative => 'لا يمكن أن يكون السعر سالبًا.';

  @override
  String get filterPriceReversed => 'لا يمكن أن يكون أقل سعر أكبر من أعلى سعر.';

  @override
  String get filterCategory => 'القسم';

  @override
  String get filterSubcategory => 'القسم الفرعي';

  @override
  String get filterCity => 'المدينة';

  @override
  String get filterArea => 'المنطقة';

  @override
  String get filterAny => 'أي';

  @override
  String get filterCurrency => 'د.ك';

  @override
  String get filterNoResults => 'لا توجد إعلانات تطابق هذه الفلاتر.';

  @override
  String get websiteQrSave => 'حفظ رمز QR';

  @override
  String get websiteQrShare => 'مشاركة رمز QR';

  @override
  String get adminBannerTitle => 'عنوان الإعلان';

  @override
  String get adminBannerLink => 'رابط الوجهة';

  @override
  String get adminBannerOrder => 'الترتيب';

  @override
  String get adminBannerImage => 'صورة الإعلان';

  @override
  String get adminBannerSize =>
      'استخدم صورة 1200 × 400 بكسل (قياسي) أو 2400 × 800 بكسل (عالي الدقة). حافظ على نسبة 3:1. النسب الأخرى تُعرض بالكامل داخل الإطار دون قص أو تمديد.';

  @override
  String get adminBannerLinkHelp => 'الصق رابط http أو https، أو معرّف إعلان.';

  @override
  String get bannerLinkFailed => 'تعذر فتح هذا الرابط.';

  @override
  String get adminBannerAdd => 'إضافة إعلان';

  @override
  String get adminBannerEdit => 'تعديل';

  @override
  String get adminBannerDelete => 'حذف الإعلان';

  @override
  String get adminBannerActive => 'نشط';

  @override
  String get sectionFeaturedListings => 'إعلانات مبوبة مميزة';

  @override
  String get featuredEmptyTitle => 'لا توجد إعلانات مميزة حالياً';

  @override
  String get featuredEmptyMessage =>
      'تظهر الإعلانات المميزة هنا عندما تكون متاحة.';

  @override
  String get rateApp => 'قيّم التطبيق';

  @override
  String vehicleStepProgress(int step) {
    return 'الخطوة $step من 2';
  }

  @override
  String get vehicleStepContinue => 'متابعة';

  @override
  String get vehicleStepBack => 'رجوع';

  @override
  String get platePrivacyTitle => 'لوحة المركبة';

  @override
  String get platePrivacyHint =>
      'اسحب المربع الداكن فوق اللوحة، ثم اختر إظهارها أو إخفاءها في الصورة المنشورة.';

  @override
  String get platePrivacyShow => 'إظهار لوحة المركبة';

  @override
  String get platePrivacyHide => 'تغطية اللوحة بشعار السور';

  @override
  String get platePrivacyFailed =>
      'تعذر تغطية اللوحة. حرّك الشعار وأعد المحاولة. لن تُنشر الصورة الأصلية.';

  @override
  String get platePrivacyWorking => 'جارٍ تغطية اللوحة…';

  @override
  String get platePrivacyReview => 'هذه هي الصورة التي ستُنشر. اللوحة مغطاة.';

  @override
  String get platePrivacyUse => 'استخدام هذه الصورة';

  @override
  String get platePrivacyPhotos =>
      'يمكنك تغطية لوحة المركبة قبل نشر صورة المركبة.';

  @override
  String get vehicleSectionAppearance => 'المظهر';

  @override
  String get vehicleSectionMechanical => 'المواصفات الميكانيكية';

  @override
  String get vehicleSectionEquipment => 'التجهيزات';

  @override
  String get vehicleSectionSale => 'تفاصيل البيع';

  @override
  String get vehicleCondition => 'الحالة';

  @override
  String get vehicleConditionNew => 'جديد';

  @override
  String get vehicleConditionUsed => 'مستعمل';

  @override
  String get vehicleConditionScrap => 'سكراب';

  @override
  String get vehicleInspection => 'تقرير الفحص';

  @override
  String get vehicleInspectionHint =>
      'اختياري: PDF أو JPG أو PNG أو WEBP، بحد أقصى 10 ميجابايت.';

  @override
  String get vehicleInspectionReady => 'تم إرفاق تقرير الفحص';

  @override
  String get vehicleInspectionRemove => 'إزالة التقرير';

  @override
  String get vehicleOpenInspection => 'فتح تقرير الفحص';

  @override
  String get vehicleFilterTitle => 'المركبة';

  @override
  String get filterBrand => 'الشركة';

  @override
  String get filterModel => 'الطراز';

  @override
  String get filterYearFrom => 'من سنة';

  @override
  String get filterYearTo => 'إلى سنة';

  @override
  String get filterOrigin => 'بلد الصنع';

  @override
  String get filterMileageFrom => 'المسافة من (كم)';

  @override
  String get filterMileageTo => 'المسافة إلى (كم)';

  @override
  String get filterCondition => 'الحالة';

  @override
  String get filterAll => 'الكل';

  @override
  String get filters => 'تصفية';

  @override
  String get filterListings => 'تصفية الإعلانات';

  @override
  String get applyFilters => 'تطبيق الفلاتر';

  @override
  String get filterReset => 'إعادة تعيين';

  @override
  String searchMatchCount(int count) {
    return '$count إعلان';
  }

  @override
  String get noticeToday => 'اليوم';

  @override
  String get noticeYesterday => 'أمس';

  @override
  String get noticeOlder => 'أقدم';

  @override
  String get addAdPreview => 'معاينة';

  @override
  String get closeFilters => 'إغلاق';

  @override
  String get filterTransmission => 'ناقل الحركة';

  @override
  String get filterFuel => 'الوقود';

  @override
  String get filterInspection => 'الفحص';

  @override
  String get filterPayment => 'الدفع';

  @override
  String get vehicleHubNewCars => 'سيارات جديدة';

  @override
  String get vehicleHubUsedCars => 'سيارات مستعملة';

  @override
  String get vehicleHubScrapCars => 'سيارات سكراب';

  @override
  String get vehicleHubMotorcycles => 'دراجات';

  @override
  String get vehicleHubBoats => 'قوارب و جت سكي';

  @override
  String get vehicleHubParts => 'قطع غيار';

  @override
  String get vehicleHubTrucks => 'مركبات ومعدات';

  @override
  String get vehicleHubNewBadge => 'جديد';

  @override
  String get vehicleOriginHeading => 'تصفح حسب بلد المنشأ';

  @override
  String get vehicleOriginUsa => 'أمريكا';

  @override
  String get vehicleOriginChina => 'الصين';

  @override
  String get vehicleOriginJapan => 'اليابان';

  @override
  String get vehicleOriginGermany => 'ألمانيا';

  @override
  String get vehicleOriginEurope => 'أوروبا';

  @override
  String get vehicleOriginSouthKorea => 'كوريا الجنوبية';

  @override
  String get vehicleOriginEmptyTitle => 'لا توجد سيارات مطابقة';

  @override
  String get vehicleOriginEmptyMessage =>
      'لا توجد سيارات من بلد المنشأ هذا ضمن الدولة المحددة.';

  @override
  String get vehicleManufacturerOrigin => 'بلد منشأ الماركة';

  @override
  String get vehicleOriginDetected => 'تم تحديده من الماركة المختارة';

  @override
  String get vehicleOriginUnknown => 'لا توجد دولة منشأ موثقة لهذه الماركة';

  @override
  String get categorySensitiveServiceNotice =>
      'هذا إعلان. السور لا يؤكد ترخيصاً أو تصريحاً أو صفة رسمية.';

  @override
  String get categoryAccountSafetyNotice =>
      'لا تضع كلمة المرور أو رمز الدخول أو رمز الاستعادة.';

  @override
  String get addAdOriginMismatch => 'دولة المنشأ لا تطابق الماركة المحددة.';

  @override
  String get adminCategoryImages => 'صور الفئات';

  @override
  String get adminCategoryImageChoose => 'اختيار صورة';

  @override
  String get adminCategoryImageSave => 'حفظ الصورة';

  @override
  String get adminCategoryImageRestore => 'استعادة الصورة الافتراضية';

  @override
  String get adminCategoryImageSaved => 'تم حفظ الصورة';

  @override
  String get adminCategoryImageInvalid =>
      'استخدم صورة JPG أو PNG أو WEBP بحجم 5 ميغابايت كحد أقصى.';

  @override
  String get adminCategoryImageEmpty => 'لا توجد فئات مطابقة لبحثك.';

  @override
  String get adminCategoryImageCurrent => 'الصورة الحالية';

  @override
  String get categoryAnimalClaimNotice =>
      'هذا وصف البائع. السور لا يؤكد الصحة أو التطعيم أو النسب.';

  @override
  String get categoryAuthenticityNotice =>
      'معلومات الأصالة يكتبها البائع. السور لا يتحقق منها.';

  @override
  String get categoryJobPreferenceNotice =>
      'تفضيل الجنسية والجنس اختياري ويجب أن يلتزم بالقانون الذي ينطبق على هذه الوظيفة.';

  @override
  String get jobVacancyTitle => 'المسمى الوظيفي';

  @override
  String get jobSeekerTitle => 'المسمى الوظيفي المطلوب';

  @override
  String get jobApplicationsClosed => 'انتهى التقديم';

  @override
  String get jobApplicationsOpen => 'مفتوح';

  @override
  String get jobApplicationStatus => 'حالة التقديم';

  @override
  String get jobFilterAny => 'الكل';

  @override
  String get jobSalaryFrom => 'الراتب من';

  @override
  String get jobSalaryTo => 'الراتب إلى';

  @override
  String get jobExperienceFilter => 'الحد الأدنى للسنوات';

  @override
  String get browsePriceFrom => 'السعر من';

  @override
  String get browsePriceTo => 'السعر إلى';

  @override
  String get browseResetFilters => 'إعادة تعيين التصفية';

  @override
  String get browseListView => 'قائمة';

  @override
  String get browseGridView => 'شبكة';

  @override
  String get browseSliderView => 'تمرير';

  @override
  String get browseNoMatches => 'لا توجد إعلانات مطابقة';

  @override
  String get browseNoMatchesMessage =>
      'لا توجد إعلانات تطابق هذه التصفية في الدولة المحددة.';

  @override
  String get browseInvalidRange => 'الحد الأدنى أعلى من الحد الأعلى.';

  @override
  String get discardAttributesTitle => 'تغيير الفئة؟';

  @override
  String get discardAttributesBody =>
      'ستُزال الحقول التي لا تنتمي إلى الفئة الجديدة. تبقى الحقول المحفوظة التي ما زالت تنطبق.';

  @override
  String get discardAttributesConfirm => 'إزالة هذه الحقول';

  @override
  String get browseCancel => 'إلغاء';

  @override
  String get continueBrowsing => 'متابعة';

  @override
  String get sortBy => 'فرز حسب';

  @override
  String get sortNewest => 'الأحدث';

  @override
  String get sortOldest => 'الأقدم';

  @override
  String get sortPriceLow => 'السعر: من الأقل';

  @override
  String get sortPriceHigh => 'السعر: من الأعلى';

  @override
  String get sortYear => 'السنة: الأحدث';

  @override
  String get sortYearOldest => 'السنة: الأقدم';

  @override
  String get sortMileage => 'الممشى: الأقل';

  @override
  String get sortMileageHigh => 'الممشى: الأعلى';

  @override
  String get soldConfirmTitle => 'تأكيد البيع';

  @override
  String get soldConfirmBody => 'هل أنت متأكد أنك تبي تحدد الإعلان كتم البيع؟';

  @override
  String get soldConfirmAction => 'تأكيد';

  @override
  String get soldSuccess => 'تم تعليم الإعلان كمباع.';

  @override
  String get markAvailable => 'إعادة عرض الإعلان';

  @override
  String get markAvailableSuccess => 'الإعلان معروض من جديد.';

  @override
  String get pinPromptTitle => 'تبي تثبّت إعلانك؟ تواصل مع الإدارة';

  @override
  String get pinPromptBody => 'التواصل مع الإدارة لا يثبّت الإعلان تلقائيًا.';

  @override
  String get pinPromptContact => 'تواصل مع الإدارة';

  @override
  String get pinPromptDismiss => 'ليس الآن';

  @override
  String get removeProfilePhoto => 'حذف صورة البروفايل';

  @override
  String get removeProfilePhotoBody =>
      'ستظهر الصورة الافتراضية. لن يُحذف ملف مشترك.';

  @override
  String get requestVerification => 'وثّق حسابك';

  @override
  String get accountVerificationTitle => 'توثيق الحساب';

  @override
  String get accountVerificationAuth =>
      'سجّل الدخول لطلب توثيق حسابك من السور.';

  @override
  String get accountVerificationExplanation =>
      'يصل هذا الطلب إلى إدارة السور. يبقى حسابك غير موثّق حتى توافق الإدارة.';

  @override
  String get accountVerificationSubject => 'أرغب في توثيق حسابي';

  @override
  String get accountVerificationMessageLabel => 'رسالة إضافية (اختياري)';

  @override
  String get accountVerificationSent => 'تم إرسال طلب التوثيق إلى الإدارة.';

  @override
  String get accountVerificationAlready => 'هذا الحساب موثّق بالفعل.';

  @override
  String get verificationExplanation =>
      'تحققت الإدارة من هذا الحساب وفق إجراءات التحقق الخاصة بها.';

  @override
  String get browseCountryHint => 'اختر الدولة التي تريد مشاهدة إعلاناتها';

  @override
  String get adminPin => 'تثبيت';

  @override
  String get adminUnpin => 'إلغاء التثبيت';

  @override
  String get adminShow => 'إظهار';

  @override
  String get adminDelete => 'حذف';

  @override
  String get adminHomepageCopy => 'نص الصفحة الرئيسية';

  @override
  String get adminHomepageCopyHelp =>
      'هذا عنوان البيع والشراء في الصفحة الرئيسية. يُحفظ النص العربي والإنجليزي كل على حدة.';

  @override
  String get adminHomepageCopyEn => 'العنوان بالإنجليزية';

  @override
  String get adminHomepageCopyAr => 'العنوان بالعربية';

  @override
  String get adminHomepageCopyInvalid =>
      'اكتب العنوانين، وبحد أقصى ١٢٠ حرفًا لكل عنوان.';

  @override
  String get adminHomepageCopySaved => 'تم حفظ نص الصفحة الرئيسية.';

  @override
  String get adminHomepageSloganSaveFailed =>
      'تعذر حفظ إظهار العبارة. تمت استعادة الإعداد السابق.';

  @override
  String get adminRestoreTitle => 'استعادة هذا الإعلان؟';

  @override
  String get adminRestoreBody => 'سيظهر الإعلان مرة أخرى.';

  @override
  String get adminListingDeleted => 'تم حذف الإعلان.';

  @override
  String get adminListingRestored => 'تمت استعادة الإعلان.';

  @override
  String get adminListingHidden => 'تم إخفاء الإعلان.';

  @override
  String get adminListingShown => 'تم إظهار الإعلان.';

  @override
  String get adminListingPinned => 'تم تثبيت الإعلان.';

  @override
  String get adminListingUnpinned => 'تم إلغاء تثبيت الإعلان.';

  @override
  String get pinnedListing => 'مثبت';

  @override
  String get verificationConsentTitle => 'شروط التوثيق';

  @override
  String get verificationConditionEmail =>
      'يجب أن يكون للبريد الإلكتروني تأكيد.';

  @override
  String get verificationConditionPhone => 'رقم الهاتف غير مطلوب للتوثيق.';

  @override
  String get verificationConditionOwner => 'يجب أن تكون صاحب الحساب الحقيقي.';

  @override
  String get verificationConditionDocument =>
      'يجب تقديم وثيقة هوية حكومية سارية.';

  @override
  String get verificationConditionSelfie =>
      'يجب إرسال صورة شخصية واضحة يظهر فيها وجهك.';

  @override
  String get verificationConditionMatch => 'يجب أن تكون وثيقة الهوية باسمك.';

  @override
  String get verificationConditionAccount =>
      'يجب ألا يكون الحساب موقوفًا أو مرتبطًا باحتيال أو انتحال مؤكد.';

  @override
  String get verificationConditionFalse =>
      'تقديم مستندات غير صحيحة أو معدّلة قد يؤدي إلى الرفض أو سحب التوثيق.';

  @override
  String get verificationConditionMeaning =>
      'التوثيق يعني أن هوية الحساب تمت مراجعتها. لا يضمن الإعلانات أو المنتجات أو المدفوعات أو المعاملات.';

  @override
  String get verificationConditionMore =>
      'قد تطلب الإدارة معلومات إضافية أو ترفض الطلب إذا تعذر إكمال التوثيق.';

  @override
  String get verificationConditionRevoke =>
      'يمكن سحب التوثيق إذا خالف الحساب هذه الشروط لاحقًا.';

  @override
  String get verificationPrivacyTitle => 'الخصوصية';

  @override
  String get verificationPrivacyBody =>
      'يجمع السور صورة وثيقة الهوية، والصورة الشخصية، ومعرّف الحساب، والبريد الإلكتروني المؤكد، ووقت الموافقة، وقرار الإدارة. تُجمع حتى تقارن الإدارة الصورتين وتقرر توثيق الحساب. لا يفتح الصور إلا أنت ومسؤولو السور المخولون. لا تظهر في ملفك العام ولا في قوائم الإعلانات ولا في التحليلات. بعد رفض الطلب تبقى الصور 30 يومًا من تاريخ قرار الرفض ثم تُحذف من التخزين الخاص. إذا أُزيل التوثيق لاحقًا تبقى الصور 30 يومًا من تاريخ الإزالة ثم تُحذف. صور الحساب الذي ما زال موثقًا تبقى إلى أن يعتمد السور سياسة احتفاظ منفصلة. لا تُحذف تلقائيًا الطلبات قيد المراجعة ولا الطلبات التي طُلبت إعادة صورها. يبقى قرار التوثيق وسجل المراجعة بعد حذف الصور.';

  @override
  String get verificationConsentOff => 'غير موافق';

  @override
  String get verificationConsentOn => 'موافق على الشروط';

  @override
  String get verificationAgree => 'موافق، متابعة';

  @override
  String get verificationEmailRequired =>
      'أكد بريدك الإلكتروني قبل إرسال طلب التوثيق.';

  @override
  String get verificationUploadTitle => 'مستندات الهوية';

  @override
  String get verificationIdentityLabel => 'صورة وثيقة الهوية';

  @override
  String get verificationSelfieLabel => 'الصورة الشخصية';

  @override
  String get verificationReplace => 'استبدال';

  @override
  String get verificationChoosePhoto => 'اختر صورة';

  @override
  String get verificationFileType => 'استخدم صورة JPEG أو PNG أو WebP.';

  @override
  String get verificationFileSize => 'يجب ألا تتجاوز كل صورة 8 ميغابايت.';

  @override
  String get verificationUploadFailed =>
      'لم يكتمل الرفع. راجع الصور وحاول مرة أخرى.';

  @override
  String get verificationSubmit => 'إرسال طلب التوثيق';

  @override
  String get verificationStatusReview => 'قيد المراجعة';

  @override
  String get verificationStatusVerified => 'تم التوثيق';

  @override
  String get verificationStatusRejected => 'تم رفض الطلب';

  @override
  String get verificationStatusResubmit => 'مطلوب إعادة التقديم';

  @override
  String get verificationStatusRevoked =>
      'تمت إزالة التوثيق. يمكنك إرسال طلب جديد.';

  @override
  String get verificationStatusExpired =>
      'انتهت صلاحية التوثيق. يلزم موافقة الإدارة على التجديد.';

  @override
  String get verificationValidUntil => 'ساري حتى';

  @override
  String get verificationLicenseLabel => 'مستند الترخيص التجاري';

  @override
  String get verificationLicenseMissing =>
      'سجّل رقم الترخيص التجاري قبل طلب التوثيق.';

  @override
  String get verificationLicenseMismatch =>
      'رقم الترخيص لا يطابق الترخيص التجاري المسجّل.';

  @override
  String get verificationChooseFile => 'اختر ملفًا';

  @override
  String get verificationRetry => 'حاول مرة أخرى';

  @override
  String get verificationArchive => 'أرشفة';

  @override
  String get verificationArchiveTitle => 'أرشفة هذا الطلب؟';

  @override
  String get verificationArchiveBody =>
      'يخرج الطلب من قائمة المراجعة النشطة. يبقى التوثيق الحالي كما هو، ويبقى القرار في سجل المراجعة.';

  @override
  String get verificationArchiveConfirm => 'أرشفة الطلب';

  @override
  String get reviewHistoryEmpty => 'لا يوجد سجل مراجعة بعد.';

  @override
  String get reviewHistoryUnavailable => 'سجل المراجعة غير متاح.';

  @override
  String get reviewHistorySearch => 'ابحث بالاسم أو الحساب';

  @override
  String get reviewHistoryAllDecisions => 'كل القرارات';

  @override
  String get reviewHistoryRenewed => 'تجديد';

  @override
  String get reviewHistoryRevoked => 'سحب';

  @override
  String get reviewHistoryExpired => 'انتهاء';

  @override
  String get reviewHistoryArchived => 'أرشفة';

  @override
  String get reviewHistorySubmitted => 'إرسال';

  @override
  String get reviewHistoryActor => 'المسؤول';

  @override
  String get reviewHistoryRequest => 'الطلب';

  @override
  String get reviewHistoryWhen => 'وقت القرار';

  @override
  String get reviewHistoryAccount => 'الحساب';

  @override
  String get verificationDuplicate => 'يوجد طلب توثيق قيد المراجعة.';

  @override
  String get verificationResubmit => 'إعادة الإرسال';

  @override
  String get adminVerificationRequests => 'طلبات التوثيق';

  @override
  String get verificationAdminEmpty => 'لا توجد طلبات توثيق.';

  @override
  String get verificationAdminApprove => 'موافقة';

  @override
  String get verificationAdminReject => 'رفض';

  @override
  String get verificationAdminResubmit => 'طلب إعادة التقديم';

  @override
  String get verificationAdminHistory => 'القرارات السابقة';

  @override
  String get verificationSubmittedOn => 'تاريخ الإرسال';

  @override
  String get adminStories => 'قصص السور';

  @override
  String get storyRingLabel => 'السور';

  @override
  String get storyPublish => 'نشر القصة';

  @override
  String get storyTextHint => 'اكتب القصة';

  @override
  String get storyPhoto => 'صورة';

  @override
  String get storyVideo => 'فيديو';

  @override
  String get storyDelete => 'حذف القصة';

  @override
  String get storyViewers => 'المشاهدون';

  @override
  String get storyExpired => 'هذه القصة لم تعد متاحة';

  @override
  String get storyLike => 'إعجاب';

  @override
  String get storyUnlike => 'إلغاء الإعجاب';

  @override
  String get storyFollow => 'متابعة';

  @override
  String get storyFollowing => 'تتابعه';

  @override
  String get storyEmpty => 'لا توجد قصص نشطة';

  @override
  String get storySaved => 'تم نشر القصة';

  @override
  String get storyFailed => 'تعذر نشر القصة';

  @override
  String get storyTooLarge => 'حجم الملف أكبر من المسموح';

  @override
  String get storyTooLong => 'عذراً، الحد الأقصى لمدة الفيديو هو دقيقة واحدة.';

  @override
  String get storyUnavailable => 'حساب السور غير جاهز لنشر القصص بعد';

  @override
  String get storyMediaFailed => 'تعذر عرض هذه القصة';

  @override
  String get storyRetry => 'إعادة المحاولة';

  @override
  String get storyUnsupported => 'هذا الملف لا يمكن تشغيله على هذا الجهاز';

  @override
  String get userIdLabel => 'رقم المستخدم';

  @override
  String get profilePhoneLabel => 'رقم الهاتف';

  @override
  String get previewBackToEdit => 'العودة للتعديل';

  @override
  String get previewCurrency => 'العملة';

  @override
  String get previewVideoReady => 'محدد';

  @override
  String get previewPlateApplied => 'مطبقة على الصورة';

  @override
  String get userIdCopied => 'تم نسخ رقم المستخدم';

  @override
  String get officialAdministration => 'الإدارة';

  @override
  String get adminTotalUsers => 'إجمالي المستخدمين';

  @override
  String get adminUsersEmpty => 'لا يوجد مستخدمون مطابقون.';

  @override
  String get adminUsersFailed => 'تعذر تحميل المستخدمين.';

  @override
  String get adminFilterAll => 'الكل';

  @override
  String get adminFilterType => 'نوع الحساب';

  @override
  String get adminFilterVerification => 'التوثيق';

  @override
  String get adminFilterStatus => 'الحالة';

  @override
  String get adminStatusActive => 'نشط';

  @override
  String get adminStatusSuspended => 'موقوف';

  @override
  String get adminStatusBanned => 'محظور';

  @override
  String get adminVerifiedFilter => 'موثّق';

  @override
  String get adminUnverifiedFilter => 'غير موثّق';

  @override
  String get adminActions => 'إجراءات';

  @override
  String get adminConfirmVerify => 'توثيق هذا الحساب؟';

  @override
  String get adminConfirmRevoke => 'إلغاء توثيق هذا الحساب؟';

  @override
  String get adminLoadMore => 'عرض المزيد';

  @override
  String get statsToday => 'اليوم';

  @override
  String get statsLast7Days => 'آخر 7 أيام';

  @override
  String get statsLast30Days => 'آخر 30 يومًا';

  @override
  String get statsCustomRange => 'نطاق مخصص';

  @override
  String get statsUnavailable => 'غير متاح';

  @override
  String get statsLifetime => 'الإجمالي';

  @override
  String get statsNewToday => 'جدد اليوم';

  @override
  String get statsNewWeek => 'جدد هذا الأسبوع';

  @override
  String get statsNewMonth => 'جدد هذا الشهر';

  @override
  String get statsNewInPeriod => 'جديد في الفترة المحددة';

  @override
  String get statsVerification => 'التوثيق';

  @override
  String get statsPending => 'قيد الانتظار';

  @override
  String get statsApproved => 'مقبول';

  @override
  String get statsRejected => 'مرفوض';

  @override
  String get statsExpiredVerification => 'توثيق منتهٍ';

  @override
  String get statsVerifiedIndividuals => 'أفراد موثّقون';

  @override
  String get statsVerifiedCompanies => 'شركات موثّقة';

  @override
  String get statsActive => 'نشط';

  @override
  String get statsSold => 'مباع';

  @override
  String get statsExpired => 'منتهٍ';

  @override
  String get statsRemoved => 'إعلانات محذوفة محتفظ بها';

  @override
  String get statsPinned => 'مثبّت';

  @override
  String get statsByCountry => 'حسب الدولة';

  @override
  String get statsByCategory => 'حسب القسم الرئيسي';

  @override
  String get statsModeration => 'الإشراف والدعم';

  @override
  String get statsReportsOpen => 'بلاغات مفتوحة';

  @override
  String get statsReportsReview => 'بلاغات قيد المراجعة';

  @override
  String get statsReportsResolved => 'بلاغات محسومة';

  @override
  String get statsReportsDismissed => 'بلاغات مرفوضة';

  @override
  String get statsPendingAppeals => 'طعون معلّقة';

  @override
  String get statsConversations => 'المحادثات';

  @override
  String get statsSupport => 'استفسارات الدعم';

  @override
  String get statsScheduled => 'مجدول';

  @override
  String get statsStories => 'القصص';

  @override
  String get statsActiveStories => 'قصص نشطة';

  @override
  String get statsExpiredStories => 'قصص منتهية';

  @override
  String get statsFailed => 'تعذر تحميل الإحصائيات.';

  @override
  String get statsTotalUsers => 'إجمالي المستخدمين';

  @override
  String get statsVerifiedUsers => 'الموثقون';

  @override
  String get statsUnverifiedUsers => 'غير الموثقين';

  @override
  String get statsVerificationRequests => 'إجمالي طلبات التوثيق';

  @override
  String get statsTotalListings => 'إجمالي الإعلانات';

  @override
  String get statsActiveListings => 'الإعلانات النشطة';

  @override
  String get statsTotalBanners => 'إجمالي إعلانات السلايدر';

  @override
  String get statsActiveBanners => 'إعلانات السلايدر النشطة';

  @override
  String get statsSectionEmpty => 'لم يُحدَّد أي إحصاء لهذا القسم بعد.';

  @override
  String get statsMetricUnavailable => 'غير متاح';

  @override
  String get pinNotice => 'تبي تثبّت إعلانك؟ تواصل مع الدعم المباشر.';

  @override
  String get pinInquirySubject => 'طلب تثبيت الإعلان';

  @override
  String get appealTitle => 'طعن';

  @override
  String get appealExplanation => 'اكتب سبب طلب مراجعة هذا القرار.';

  @override
  String get appealSubmit => 'إرسال الطعن';

  @override
  String get appealPending => 'قيد المراجعة';

  @override
  String get appealAccepted => 'مقبول';

  @override
  String get appealRejected => 'مرفوض';

  @override
  String get appealWithdrawn => 'مسحوب';

  @override
  String get appealDuplicate => 'يوجد طعن قيد المراجعة لهذا القرار.';

  @override
  String get appealUnavailable => 'لا يمكن الطعن في هذا القرار.';

  @override
  String get appealEmpty => 'لا يوجد قرار إشراف يمكنك الطعن فيه.';

  @override
  String get appealSent => 'تم إرسال الطعن.';

  @override
  String get adminQueueEmpty => 'لا يوجد شيء في هذه القائمة.';

  @override
  String get adminConfirmTitle => 'تأكيد';

  @override
  String get adminConfirmBody => 'يُسجَّل هذا القرار ولا يُلغى من هذه الشاشة.';

  @override
  String get adminAllStatuses => 'كل الحالات';

  @override
  String get adminCountsFailed => 'تعذر تحميل أعداد الانتظار.';

  @override
  String get verificationReceived =>
      'تم استلام طلب توثيق حسابك بنجاح.\n\nسيتم مراجعة طلبك والتحقق من البيانات المرسلة، وقد تستغرق عملية المراجعة مدة تصل إلى 24 ساعة.\n\nسيصلك إشعار فور الانتهاء من مراجعة طلبك، سواء بالموافقة أو الرفض.\n\nشكراً لثقتك بنا.';

  @override
  String get verificationCameraUnavailable =>
      'تعذر فتح الكاميرا الأمامية. اسمح بالوصول إلى الكاميرا ثم حاول مرة أخرى.';

  @override
  String get listingOnBid => 'على السوم';

  @override
  String get listingCurrentOffer => 'سعر السومة اللي واصل';

  @override
  String get listingCurrentOfferField => 'سعر السومة اللي واصل';

  @override
  String get listingPriceNormal => 'سعر عادي';

  @override
  String get addAdVideoRecordLimit =>
      'الحد الأقصى لتسجيل الفيديو 30 ثانية. سيتوقف التسجيل عند 30 ثانية.';

  @override
  String get watermarkSize => 'حجم العلامة المائية';

  @override
  String get watermarkSizeSmall => 'صغير';

  @override
  String get watermarkSizeMedium => 'متوسط';

  @override
  String get watermarkSizeLarge => 'كبير';

  @override
  String get plateOriginalShow => 'إظهار لوحة المركبة';

  @override
  String get plateOriginalMissing =>
      'لم تُحفظ الصورة الأصلية، لذلك لا يمكن استعادة اللوحة المغطاة.';

  @override
  String get findItTitle => 'دَوّر لي';

  @override
  String get findItSubtitle =>
      'صف ما تبحث عنه. يمكن لمن لديه إعلان منشور في نفس التصنيف أن يرسل عرضًا.';

  @override
  String get findItMyRequests => 'طلباتي';

  @override
  String get findItMatching => 'طلبات تناسب إعلاناتك';

  @override
  String get findItCreate => 'طلب جديد';

  @override
  String get findItEmptyMineTitle => 'لا توجد طلبات بعد';

  @override
  String get findItEmptyMineMessage =>
      'انشر ما تريده ليقدم البائعون الذين لديهم إعلان مطابق عروضهم.';

  @override
  String get findItEmptyMatchingTitle => 'لا توجد طلبات مطابقة';

  @override
  String get findItEmptyMatchingMessage =>
      'تظهر الطلبات هنا عندما يكون لديك إعلان منشور في نفس التصنيف.';

  @override
  String get findItLoadFailed => 'تعذر تحميل الطلبات.';

  @override
  String get findItRetry => 'حاول مرة أخرى';

  @override
  String get findItLoadMore => 'عرض المزيد';

  @override
  String get findItStatusAll => 'الكل';

  @override
  String get findItStatusOpen => 'مفتوح';

  @override
  String get findItStatusClosed => 'مغلق';

  @override
  String get findItStatusExpired => 'منتهٍ';

  @override
  String get findItStatusPending => 'قيد الانتظار';

  @override
  String get findItStatusAccepted => 'مقبول';

  @override
  String get findItStatusRejected => 'مرفوض';

  @override
  String get findItStatusWithdrawn => 'مسحوب';

  @override
  String get findItBudgetOptional => 'أقصى ميزانية (د.ك)';

  @override
  String get findItNoBudget => 'بدون ميزانية';

  @override
  String get findItKwd => 'د.ك';

  @override
  String findItBudgetAmount(String amount) {
    return '$amount د.ك';
  }

  @override
  String get findItCondition => 'الحالة';

  @override
  String get findItConditionAny => 'أي حالة';

  @override
  String get findItConditionNew => 'جديد';

  @override
  String get findItConditionLikeNew => 'كالجديد';

  @override
  String get findItConditionUsed => 'مستعمل';

  @override
  String get findItConditionRefurbished => 'مجدد';

  @override
  String get findItConditionForParts => 'للقطع';

  @override
  String get findItConditionScrap => 'سكراب';

  @override
  String get findItExpires => 'تاريخ الانتهاء';

  @override
  String get findItExpiresRequired => 'اختر تاريخ انتهاء في المستقبل.';

  @override
  String findItExpiresOn(String date) {
    return 'ينتهي في $date';
  }

  @override
  String findItClosedOn(String date) {
    return 'أُغلق في $date';
  }

  @override
  String get findItTitleField => 'العنوان';

  @override
  String get findItTitleHint => 'ماذا تبحث عنه؟';

  @override
  String get findItTitleInvalid => 'استخدم من 3 إلى 120 حرفًا.';

  @override
  String get findItDescription => 'الوصف';

  @override
  String get findItDescriptionHint =>
      'الماركة أو الموديل أو المنطقة أو أي تفصيل يساعد البائع.';

  @override
  String get findItDescriptionInvalid => 'أضف وصفًا لا يتجاوز 5000 حرف.';

  @override
  String get findItCategory => 'التصنيف';

  @override
  String get findItCategoryRequired => 'اختر تصنيفًا.';

  @override
  String get findItSelectCategory => 'اختر تصنيفًا';

  @override
  String get findItSubcategory => 'التصنيف الفرعي';

  @override
  String get findItSubcategoryAny => 'أي تصنيف فرعي';

  @override
  String get findItImages => 'صور توضيحية';

  @override
  String get findItAddPhotos => 'إضافة صور';

  @override
  String get findItTakePhoto => 'التقاط صورة';

  @override
  String get findItRemoveImage => 'إزالة';

  @override
  String get findItImageLimit => 'يمكنك إضافة 10 صور كحد أقصى.';

  @override
  String get findItSubmit => 'نشر الطلب';

  @override
  String get findItSave => 'حفظ التعديلات';

  @override
  String get findItEdit => 'تعديل';

  @override
  String get findItClose => 'إغلاق الطلب';

  @override
  String get findItCloseTitle => 'إغلاق هذا الطلب؟';

  @override
  String get findItCloseBody => 'لن يتمكن البائعون من إرسال عروض بعد ذلك.';

  @override
  String get findItCloseConfirm => 'إغلاق';

  @override
  String get findItCancel => 'إلغاء';

  @override
  String get findItCreated => 'تم نشر طلبك.';

  @override
  String get findItUpdated => 'تم تحديث طلبك.';

  @override
  String get findItClosedDone => 'تم إغلاق الطلب.';

  @override
  String get findItOffers => 'العروض';

  @override
  String get findItOffersEmpty => 'لا توجد عروض بعد.';

  @override
  String get findItOfferPrice => 'السعر (د.ك)';

  @override
  String get findItOfferTitle => 'عنوان العرض';

  @override
  String get findItOfferDescription => 'الوصف';

  @override
  String get findItOfferMessage => 'رسالة إلى المشتري';

  @override
  String get findItOfferListing => 'إرفاق أحد إعلاناتك';

  @override
  String get findItOfferListingNone => 'بدون إعلان';

  @override
  String get findItOfferSubmit => 'إرسال العرض';

  @override
  String get findItOfferSent => 'تم إرسال عرضك.';

  @override
  String get findItMakeOffer => 'قدّم عرضًا';

  @override
  String get findItAccept => 'قبول';

  @override
  String get findItReject => 'رفض';

  @override
  String get findItWithdraw => 'سحب';

  @override
  String get findItAcceptTitle => 'قبول هذا العرض؟';

  @override
  String get findItRejectTitle => 'رفض هذا العرض؟';

  @override
  String get findItWithdrawTitle => 'سحب هذا العرض؟';

  @override
  String get findItOfferAccepted => 'تم قبول العرض.';

  @override
  String get findItOfferRejected => 'تم رفض العرض.';

  @override
  String get findItOfferWithdrawn => 'تم سحب العرض.';

  @override
  String get findItContactSeller => 'مراسلة البائع';

  @override
  String get findItContactBuyer => 'مراسلة المشتري';

  @override
  String get findItCompare => 'مقارنة العروض';

  @override
  String get findItCompareEmpty => 'يلزم عرضان على الأقل للمقارنة.';

  @override
  String get findItCompareTitle => 'مقارنة العروض';

  @override
  String findItRequestNumber(String number) {
    return 'طلب رقم $number';
  }

  @override
  String get findItSeller => 'البائع';

  @override
  String get findItUnavailable => 'دَوّر لي غير متاح في هذا الإصدار.';

  @override
  String get findItSignInRequired => 'سجّل الدخول لاستخدام دَوّر لي.';

  @override
  String get findItAuthMessage =>
      'سجّل الدخول لنشر طلب أو للرد على طلب يطابق إعلاناتك.';

  @override
  String get findItInvalidRequest => 'راجع الطلب ثم حاول مرة أخرى.';

  @override
  String get findItInvalidBudget =>
      'أدخل ميزانية من 0.000 إلى 999999999.999 د.ك.';

  @override
  String get findItInvalidPrice => 'أدخل سعرًا من 0.000 إلى 999999999.999 د.ك.';

  @override
  String get findItInvalidExpires => 'اختر وقت انتهاء في المستقبل.';

  @override
  String get findItInvalidCategory => 'لا يمكن استخدام هذا التصنيف.';

  @override
  String get findItInvalidListing => 'لا يمكن إرفاق هذا الإعلان.';

  @override
  String get findItRequestClosed => 'هذا الطلب مغلق.';

  @override
  String get findItRequestExpired => 'انتهت صلاحية هذا الطلب.';

  @override
  String get findItNotFound => 'تعذر العثور على هذا الطلب.';

  @override
  String get findItNotEligible =>
      'تحتاج إلى إعلان منشور في هذا التصنيف قبل تقديم عرض.';

  @override
  String get findItOwnRequest => 'لا يمكنك تقديم عرض على طلبك.';

  @override
  String get findItOfferPending => 'لديك عرض قيد الانتظار على هذا الطلب.';

  @override
  String get findItOfferTitleInvalid =>
      'استخدم من 3 إلى 120 حرفًا، أو أرفق إعلانًا.';

  @override
  String get findItPriceRequired => 'أدخل السعر بالدينار.';

  @override
  String get findItImageRejected => 'تعذر حفظ إحدى الصور.';

  @override
  String get findItRateLimited => 'محاولات كثيرة. حاول لاحقًا.';

  @override
  String get findItBlocked => 'المراسلة محظورة بين هذين الحسابين.';

  @override
  String get findItNetwork => 'تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get findItUnknown => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get findItRestricted => 'لا يمكن لحسابك النشر أو تقديم العروض الآن.';

  @override
  String get findItServerMissing => 'ميزة دَوّر لي غير متاحة على الخادم بعد.';

  @override
  String get categoryDigitalStores => 'متاجر رقمية';

  @override
  String get storeDirectoryEmpty => 'لا توجد متاجر منشورة بعد.';

  @override
  String get storeSearch => 'ابحث في المتجر';

  @override
  String get storeClosed => 'مغلق';

  @override
  String get storeOpen => 'مفتوح';

  @override
  String get storeContact => 'تواصل مع المتجر';

  @override
  String get storeFeatured => 'مميز';

  @override
  String get storeNewArrivals => 'وصل حديثًا';

  @override
  String get storeCurrentOffers => 'العروض الحالية';

  @override
  String get storeAll => 'الكل';

  @override
  String get storeUnavailable => 'غير متاح';

  @override
  String get storeRequest => 'إرسال طلب شراء';

  @override
  String get storeRequestSent => 'تم إرسال الطلب. لم تحصّل السور أي مبلغ.';

  @override
  String get storePaymentNotice => 'هذا طلب شراء. السور لا تحصّل المدفوعات.';

  @override
  String get storePending => 'قيد الانتظار';

  @override
  String get storeConfirmed => 'مؤكد';

  @override
  String get storeCancelled => 'ملغى';

  @override
  String get storeCompleted => 'مكتمل';

  @override
  String get storeDashboard => 'لوحة المتجر';

  @override
  String get storeTypeLabel => 'نوع المتجر';

  @override
  String get storeTypeInternal => 'متجر داخل السور';

  @override
  String get storeTypeExternal => 'متجر بموقع خارجي';

  @override
  String get storeWebsiteUrl => 'رابط موقع المتجر';

  @override
  String get storeWebsiteInvalid => 'أدخل عنوان موقع عام يبدأ بـ https.';

  @override
  String get storeLogoInvalid =>
      'اختر شعاراً بصيغة JPEG أو PNG أو WebP وأقل من 8 ميغابايت.';

  @override
  String get storeNameInvalid => 'أدخل اسم متجر من حرفين إلى 80 حرفاً.';

  @override
  String get storePublished => 'منشور';

  @override
  String get storeHidden => 'مخفي';

  @override
  String get storeStatusLabel => 'الحالة';

  @override
  String get storeDisplayOrder => 'ترتيب العرض';

  @override
  String get storeLogoRequired => 'شعار المتجر مطلوب.';

  @override
  String get storeRetry => 'إعادة المحاولة';

  @override
  String get storeRemoveDirectory => 'إزالة من الدليل';

  @override
  String get storeDeletePermanent => 'حذف المتجر';

  @override
  String get storeDeletePermanentTitle => 'حذف المتجر نهائياً';

  @override
  String get storeDeletePermanentBody =>
      'هل أنت متأكد من حذف هذا المتجر نهائياً؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get storeDeletePermanentConfirm => 'حذف نهائي';

  @override
  String get storeLogoCropTitle => 'قص الشعار';

  @override
  String get storeLogoUseOriginal => 'استخدام الصورة';

  @override
  String get storeLogoCrop => 'قص الصورة';

  @override
  String get storeWebsiteMissing => 'لم يُضف رابط الموقع بعد.';

  @override
  String get storeVisitWebsite => 'زيارة الموقع';

  @override
  String get storeExternalNote => 'يفتح هذا المتجر موقع التاجر.';

  @override
  String get storeCompletedNotRevenue =>
      'الطلبات المكتملة ليست إيراداً محصلاً.';

  @override
  String get storeWebsiteVisitsNotTracked => 'زيارات موقع التاجر لا تُقاس هنا.';

  @override
  String get storeOwnershipRetry =>
      'تعذر التحقق من ملكية المتجر. أعد المحاولة.';

  @override
  String get storeSlug => 'رابط المتجر';

  @override
  String get storeNoStore =>
      'ينشئ المشرف متجرك. تصبح الهوية والمنتجات جاهزة فور تعيينه.';

  @override
  String get storeInventory => 'المخزون';

  @override
  String get storeOrders => 'الطلبات';

  @override
  String get storePromotions => 'العروض';

  @override
  String get storeAnalytics => 'النشاط';

  @override
  String get storeBranding => 'الهوية';

  @override
  String get storeSettings => 'إعدادات المتجر';

  @override
  String get storeAddProduct => 'إضافة منتج';

  @override
  String get storeSave => 'حفظ';

  @override
  String get storeCreated => 'تم إنشاء المتجر';

  @override
  String get storeUpdated => 'تم تحديث المتجر';

  @override
  String get storePrice => 'السعر بالدينار';

  @override
  String get storeStock => 'الكمية';

  @override
  String get storeVariants => 'الخيارات، اسم وكمية في كل سطر';

  @override
  String get storeBanner => 'الغلاف';

  @override
  String get storeLogo => 'الشعار';

  @override
  String get storeTheme => 'لون المتجر';

  @override
  String get storeName => 'اسم المتجر';

  @override
  String get storeDescription => 'الوصف';

  @override
  String get storePreview => 'معاينة الواجهة';

  @override
  String get storeCrop => 'استخدام هذا القص';

  @override
  String get storePhone => 'الهاتف';

  @override
  String get storeEmail => 'البريد';

  @override
  String get storeAvailability => 'استقبال الطلبات';

  @override
  String get storeViews => 'مشاهدات المنتجات';

  @override
  String get storeCompletedValue => 'قيمة الطلبات المكتملة';

  @override
  String get storeNoPayment => 'لم يتم تحصيل أي مبلغ.';

  @override
  String get storeEmptyProducts => 'لا توجد منتجات بعد.';

  @override
  String get storeEmptyOrders => 'لا توجد طلبات بعد.';

  @override
  String get storeEmptyOffers => 'لا توجد عروض حالية.';

  @override
  String get storeAdminTitle => 'المتاجر الرقمية';

  @override
  String get storeOwnerId => 'معرّف حساب المالك';

  @override
  String get storeProvision => 'إنشاء المتجر';

  @override
  String get storeProvisioned => 'تم إنشاء المتجر.';

  @override
  String get storeAlreadyProvisioned => 'لهذا الحساب متجر بالفعل.';

  @override
  String get storeSuspend => 'إيقاف';

  @override
  String get storeActivate => 'تفعيل';

  @override
  String get storeDeactivate => 'تعطيل';

  @override
  String get storeAssign => 'تعيين المالك';

  @override
  String get storeReports => 'البلاغات';

  @override
  String get storeAudit => 'سجل النشاط';

  @override
  String get storeArchive => 'أرشفة';

  @override
  String get storeDelete => 'حذف';

  @override
  String get storeFeature => 'تمييز';

  @override
  String get storeQuantity => 'الكمية';

  @override
  String get storeNote => 'ملاحظة';

  @override
  String get storeOutOfStock => 'نفدت الكمية';

  @override
  String get storeFailure => 'تعذر إكمال ذلك. حاول مرة أخرى.';

  @override
  String get storeRateLimited => 'محاولات كثيرة. حاول لاحقًا.';

  @override
  String get storeOwnOrder => 'لا يمكنك طلب منتج من متجرك.';

  @override
  String get storeInsufficient => 'الكمية غير كافية.';

  @override
  String get storeBulk => 'تطبيق على المحدد';

  @override
  String get storeCollection => 'مجموعة';

  @override
  String get storeAddOffer => 'إضافة عرض';

  @override
  String get storeOfferPercent => 'خصم بالنسبة';

  @override
  String get storeOfferFixed => 'خصم بمبلغ ثابت';

  @override
  String get storeOfferLimited => 'عرض لفترة محدودة';

  @override
  String get storeOfferFeatured => 'حملة منتج مميز';

  @override
  String get storeOfferNew => 'ترويج وصول جديد';

  @override
  String get storeOfferSeasonal => 'تخفيض موسمي';

  @override
  String get storeExpiredHidden => 'العروض المنتهية لا تظهر في الواجهة.';

  @override
  String get storeReport => 'إبلاغ';

  @override
  String get storeMedia => 'صور وفيديو';

  @override
  String get storeProductsLabel => 'المنتجات';

  @override
  String get signupBaselineTitle => 'عدد المستخدمين';

  @override
  String get signupBaselineCaption =>
      'هذا الرقم الابتدائي خط أساس إداري، وليس عدد الحسابات الموثّقة.';

  @override
  String signupBaselineAdded(int count) {
    return 'أُضيف $count بعد التحقق من التطبيق';
  }

  @override
  String get signupBaselineUnavailable => 'العداد غير متاح بعد.';

  @override
  String get adminGeneratedListings => 'إدارة الإعلانات المنشأة';

  @override
  String get generatedListingsIntro =>
      'هذه السجلات نماذج توضيحية. ليست إعلانات عن سلع متوفرة للبيع، ولا تمثل تاجرًا. بلا صور وبلا محادثة داخل التطبيق. كل قسم فرعي نهائي نشط يحصل على 600 نموذجًا. الحذف يزيل هذه السجلات المنشأة فقط.';

  @override
  String get generatedListingsCategory => 'القسم';

  @override
  String get generatedListingsAll => 'كل الإعلانات المنشأة';

  @override
  String get generatedListingsSearch => 'ابحث في العناوين';

  @override
  String get generatedListingsGenerate => 'إنشاء 600 نموذج';

  @override
  String get generatedListingsGenerateAll => 'إنشاء جميع الإعلانات';

  @override
  String generatedListingsAllProgress(int done, int total) {
    return '$done من $total قسم';
  }

  @override
  String get generatedListingsAuthorize => 'اعتماد رقمي المحفوظ';

  @override
  String get generatedListingsPoolReady => 'رقم التواصل المعتمد جاهز.';

  @override
  String get generatedListingsPoolMissing =>
      'احفظ رقمك الخليجي في إعدادات الحساب ثم اعتمده. لا يُختلق أي رقم.';

  @override
  String generatedListingsTotal(int count) {
    return '$count إعلانًا منشأً';
  }

  @override
  String get generatedListingsEmpty => 'لا توجد إعلانات منشأة مطابقة.';

  @override
  String get generatedListingsSelectAll => 'تحديد الكل';

  @override
  String get generatedListingsDeleteSelected => 'حذف المحدد';

  @override
  String get generatedListingsDeleteAll => 'حذف كل الإعلانات المنشأة';

  @override
  String generatedListingsConfirmDelete(int count) {
    return 'حذف $count من الإعلانات المنشأة؟ إعلانات الأعضاء تبقى.';
  }

  @override
  String get generatedListingsConfirmDeleteAll =>
      'حذف كل الإعلانات المنشأة في هذا التصفية؟ إعلانات الأعضاء تبقى.';

  @override
  String get generatedListingsConfirm => 'حذف';

  @override
  String get generatedListingsCancel => 'إلغاء';

  @override
  String generatedListingsCreated(int created, int total) {
    return 'أُنشئ $created. أصبح في هذا القسم $total إعلانًا منشأً.';
  }

  @override
  String generatedListingsDeleted(int count) {
    return 'حُذف $count من الإعلانات المنشأة.';
  }

  @override
  String get generatedListingsAuthorized =>
      'اعتُمد رقمك المحفوظ لنماذج الإعلانات.';

  @override
  String get generatedListingsFailed => 'تعذر إكمال ذلك.';

  @override
  String get generatedListingsMigration =>
      'طبّق ترحيل عداد التسجيل والإعلانات النموذجية قبل استخدام هذا القسم.';

  @override
  String get generatedListingsNotOwned => 'هذا الرقم ليس رقمك المحفوظ.';

  @override
  String get generatedListingsProtected =>
      'يمكن حذف الإعلانات المنشأة فقط من هنا.';

  @override
  String get generatedListingsCategoryRequired =>
      'اختر قسمًا رئيسيًا قبل الإنشاء.';

  @override
  String get generatedListingsHasMedia => 'يحتوي وسائط';

  @override
  String get generatedListingsChatOn => 'المحادثة مفعلة';

  @override
  String get sampleListingBadge => 'نموذج توضيحي';

  @override
  String get pinOfferTitle => 'ثبّت إعلانك';

  @override
  String get pinOfferBody =>
      'يظهر إعلانك في قسم المثبتة بالصفحة الرئيسية للمدة التي تختارها.';

  @override
  String get pinOfferPay => 'الدفع قريباً';

  @override
  String get pinOfferSkip => 'لا شكراً';

  @override
  String get pinOfferLater => 'تثبيت الإعلان';

  @override
  String get pinOfferPinned => 'تم تثبيت إعلانك.';

  @override
  String get pinOfferDraftKept => 'لم يكتمل الدفع. لم يتم تثبيت الإعلان.';

  @override
  String get pinOfferUnavailable =>
      'الدفع عبر Apple غير متاح الآن. لم يتم تثبيت الإعلان.';

  @override
  String get pinOfferIos =>
      'يتم شراء التثبيت من تطبيق السور سيل على iPhone بعد تأكيد Apple.';

  @override
  String get pinOfferDays => 'أيام';

  @override
  String get pinOfferOff => 'خصم';

  @override
  String get adminFullscreenAds => 'إعلانات ملء الشاشة';

  @override
  String get adminFullscreenAdAdd => 'حملة جديدة';

  @override
  String get adminFullscreenAdEdit => 'تعديل الحملة';

  @override
  String get adminFullscreenAdTitle => 'اسم الحملة';

  @override
  String get adminFullscreenAdSize =>
      'المقاس الموصى به: 1080 × 1920 بكسل، 9:16';

  @override
  String get adminFullscreenAdImage => 'صورة الإعلان';

  @override
  String get adminFullscreenAdUrl => 'رابط الوجهة (اختياري)';

  @override
  String get adminFullscreenAdPriority => 'أولوية العرض';

  @override
  String get adminFullscreenAdFrequency => 'تكرار العرض لكل مستخدم';

  @override
  String get adminFullscreenAdSession => 'مرة في كل جلسة';

  @override
  String get adminFullscreenAdDaily => 'مرة في اليوم';

  @override
  String get adminFullscreenAdEnabled => 'مفعّل';

  @override
  String get adminFullscreenAdOff => 'متوقف';

  @override
  String get adminFullscreenAdImpressions => 'مرات الظهور';

  @override
  String get adminFullscreenAdClicks => 'النقرات';

  @override
  String get adminFullscreenAdDelete => 'حذف الحملة';

  @override
  String get adminFullscreenAdEmpty => 'لا توجد حملات بعد.';

  @override
  String get adminFullscreenAdSaved => 'تم حفظ الحملة.';
}
