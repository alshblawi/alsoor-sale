import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/core/data/query_cache.dart';

void main() {
  test('one key shares a single request until it finishes', () async {
    final cache = QueryCache<int>(freshFor: const Duration(seconds: 30));
    var loads = 0;
    final gate = Completer<void>();
    Future<int> load() {
      loads += 1;
      return gate.future.then((_) => 7);
    }

    final first = cache.fetch('feed', load);
    final second = cache.fetch('feed', load);
    expect(loads, 1);
    gate.complete();
    expect(await Future.wait([first, second]), [7, 7]);
    expect(loads, 1);
    expect(await cache.fetch('feed', load), 7);
    expect(loads, 1);
  });

  test('a stale value stays visible and the next fetch reloads', () async {
    final cache = QueryCache<int>(
      freshFor: const Duration(milliseconds: 1),
      keepFor: const Duration(minutes: 5),
    );
    var value = 1;
    await cache.fetch('row', () async => value);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(cache.peek('row'), 1);
    expect(cache.isFresh('row'), isFalse);
    value = 2;
    expect(await cache.fetch('row', () async => value), 2);
    expect(cache.peek('row'), 2);
  });
}
