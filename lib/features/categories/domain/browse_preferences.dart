import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../listings/domain/catalog_fields.dart';

/// Account-scoped browsing preferences. Keys include the account id so a
/// shared device does not reveal the previous person's filters or category.
class BrowsePreferences {
  BrowsePreferences(this._preferences, String? accountId)
    : accountId = (accountId == null || accountId.isEmpty)
          ? 'guest'
          : accountId;

  final SharedPreferences _preferences;
  final String accountId;

  String get _scope => 'browse.$accountId';

  bool get listView => _preferences.getBool('$_scope.list') ?? false;

  Future<void> setListView(bool value) =>
      _preferences.setBool('$_scope.list', value);

  String? get lastCategory => _preferences.getString('$_scope.category');

  Future<void> setLastCategory(String slug) =>
      _preferences.setString('$_scope.category', slug);

  BrowseCriteria filtersFor(String slug) =>
      BrowseCriteria.decode(_preferences.getString('$_scope.filters.$slug'));

  JobSearchCriteria jobFor(String slug) =>
      decodeJobCriteria(_preferences.getString('$_scope.job.$slug'));

  Future<void> saveFilters(String slug, BrowseCriteria value) {
    if (!value.isActive) return _preferences.remove('$_scope.filters.$slug');
    return _preferences.setString(
      '$_scope.filters.$slug',
      jsonEncode(value.encode()),
    );
  }

  Future<void> saveJob(String slug, JobSearchCriteria value) {
    if (!value.isActive) return _preferences.remove('$_scope.job.$slug');
    return _preferences.setString(
      '$_scope.job.$slug',
      jsonEncode(value.encode()),
    );
  }

  Future<void> clear(String slug) async {
    await _preferences.remove('$_scope.filters.$slug');
    await _preferences.remove('$_scope.job.$slug');
  }
}

JobSearchCriteria decodeJobCriteria(String? raw) {
  if (raw == null || raw.isEmpty) return JobSearchCriteria.empty;
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return JobSearchCriteria.empty;
  String? text(String key) {
    final value = decoded[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  num? number(String key) => num.tryParse('${decoded[key]}');
  return JobSearchCriteria(
    classification: text('classification'),
    employmentType: text('employmentType'),
    workMode: text('workMode'),
    qualification: text('qualification'),
    experience: text('experience'),
    experienceMin: number('experienceMin'),
    availability: text('availability'),
    skill: text('skill'),
    applicationStatus: text('applicationStatus'),
    salaryMin: number('salaryMin'),
    salaryMax: number('salaryMax'),
    vacancy: decoded['vacancy'] != false,
  );
}
