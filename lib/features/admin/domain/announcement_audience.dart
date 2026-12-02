/// RPC arguments for an official announcement.
///
/// Empty filters are omitted so an unfiltered send still matches the
/// five-argument function that is already deployed. A person, a company,
/// an account type, and a country combine: every supplied filter applies.
Map<String, Object?> announcementRpcParams({
  required String titleEn,
  required String titleAr,
  String? bodyEn,
  String? bodyAr,
  String? language,
  String? accountType,
  String? countryId,
  String? userId,
  String? companyId,
}) {
  final params = <String, Object?>{
    'p_title_en': titleEn,
    'p_title_ar': titleAr,
    'p_body_en': _blank(bodyEn),
    'p_body_ar': _blank(bodyAr),
    'p_language': _blank(language),
  };
  final type = _blank(accountType);
  final country = _blank(countryId);
  final user = _blank(userId);
  final company = _blank(companyId);
  if (type != null) params['p_account_types'] = [type];
  if (country != null) params['p_country_ids'] = [country];
  if (user != null) params['p_user_ids'] = [user];
  if (company != null) params['p_company_ids'] = [company];
  return params;
}

/// True when [value] is a UUID. Blank text is not an id.
bool isAnnouncementId(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return true;
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(text);
}

({String id, String title, String detail, String status}) announcementRecord(
  Map<String, dynamic> row,
) {
  final recipients = _count(row['recipient_count']);
  final pending = _count(row['push_pending']);
  final sent = _count(row['push_sent']);
  final failed = _count(row['push_failed']);
  final skipped = _count(row['push_skipped']);
  final hasDelivery =
      row.containsKey('push_sent') || row.containsKey('push_pending');
  final detail = hasDelivery
      ? '$recipients · pending $pending · sent $sent · failed $failed · skipped $skipped'
      : '$recipients';
  return (
    id: '${row['id'] ?? ''}',
    title: '${row['title_en'] ?? ''}',
    detail: detail,
    status: '${row['status'] ?? ''}',
  );
}

String? _blank(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

int _count(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}
