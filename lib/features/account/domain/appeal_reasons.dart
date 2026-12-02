/// Reasons an advertisement owner can send with an appeal.
class AppealReasonChoice {
  const AppealReasonChoice({
    required this.code,
    required this.labelAr,
    required this.labelEn,
  });

  final String code;
  final String labelAr;
  final String labelEn;

  String label(String languageCode) =>
      languageCode.toLowerCase().startsWith('ar') ? labelAr : labelEn;
}

const List<AppealReasonChoice> listingAppealReasons = [
  AppealReasonChoice(
    code: 'listing_valid',
    labelAr: 'الإعلان صحيح ولا يخالف الشروط',
    labelEn: 'The advertisement is valid and does not break the rules',
  ),
  AppealReasonChoice(
    code: 'report_incorrect',
    labelAr: 'البلاغ غير صحيح أو كيدي',
    labelEn: 'The report is incorrect or abusive',
  ),
  AppealReasonChoice(
    code: 'listing_updated',
    labelAr: 'تم تعديل الإعلان ومعالجة الملاحظة',
    labelEn: 'The advertisement was updated',
  ),
  AppealReasonChoice(
    code: 'no_violation',
    labelAr: 'الإعلان لا يحتوي على مخالفة',
    labelEn: 'The advertisement has no violation',
  ),
  AppealReasonChoice(
    code: 'other',
    labelAr: 'سبب آخر',
    labelEn: 'Another reason',
  ),
];

const Set<String> listingAppealReasonCodes = {
  'listing_valid',
  'report_incorrect',
  'listing_updated',
  'no_violation',
  'other',
};
