import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/config/supabase_config.dart';

String fakeJwt(Map<String, Object> claims) {
  String encode(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode(claims)}.sig';
}

void main() {
  const url = 'https://example-project.supabase.co';

  SupabaseConfigIssue? issueFor(String url, String key) =>
      SupabaseConfig(url: url, publishableKey: key).issue;

  test('targets the 4SALE PRO project but stays off without a key', () {
    final config = SupabaseConfig.fromEnvironment();
    expect(config.url, SupabaseConfig.defaultUrl);
    expect(config.url, 'https://dzbdaizfljhzjcsywcmm.supabase.co');
    expect(config.publishableKey, isEmpty);
    expect(config.issue, SupabaseConfigIssue.notProvided);
  });

  test('is valid with the default project URL and a key', () {
    const config = SupabaseConfig(
      url: SupabaseConfig.defaultUrl,
      publishableKey: 'sb_publishable_x',
    );
    expect(config.isValid, isTrue);
  });

  test('accepts publishable and legacy anon keys', () {
    expect(issueFor(url, 'sb_publishable_abc123'), isNull);
    expect(issueFor(url, fakeJwt({'role': 'anon'})), isNull);
    expect(
      SupabaseConfig(url: url, publishableKey: 'sb_publishable_x').isValid,
      isTrue,
    );
  });

  test('rejects missing values', () {
    expect(issueFor('', ''), SupabaseConfigIssue.notProvided);
    expect(
      issueFor(SupabaseConfig.defaultUrl, ''),
      SupabaseConfigIssue.notProvided,
    );
    expect(issueFor('', 'sb_publishable_x'), SupabaseConfigIssue.missingUrl);
    expect(issueFor(url, ''), SupabaseConfigIssue.missingKey);
  });

  test('requires https except for local development hosts', () {
    const key = 'sb_publishable_x';
    expect(issueFor('not a url', key), SupabaseConfigIssue.invalidUrl);
    expect(issueFor('ftp://example.com', key), SupabaseConfigIssue.invalidUrl);
    expect(
      issueFor('http://example.supabase.co', key),
      SupabaseConfigIssue.invalidUrl,
    );
    expect(issueFor('http://127.0.0.1:54321', key), isNull);
    expect(issueFor('http://10.0.2.2:54321', key), isNull);
  });

  test('rejects secret and service_role keys', () {
    expect(
      issueFor(url, 'sb_secret_abc123'),
      SupabaseConfigIssue.forbiddenSecretKey,
    );
    expect(
      issueFor(url, fakeJwt({'role': 'service_role'})),
      SupabaseConfigIssue.forbiddenSecretKey,
    );
  });

  test('toString never exposes the key', () {
    const config = SupabaseConfig(url: url, publishableKey: 'sb_publishable_x');
    expect(config.toString(), isNot(contains('sb_publishable_x')));
  });
}
