import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/home/data/remote_config.dart';

void main() {
  test('a failed refresh keeps the app on safe defaults', () async {
    final controller = RemoteConfigController(
      repository: _FailingRemoteConfig(),
    );
    await controller.refresh();
    expect(controller.config.maintenance, isFalse);
    expect(
      controller.config.featureEnabled('compare', TargetPlatform.iOS),
      isTrue,
    );
    expect(controller.config.categoryVisible('furniture'), isTrue);
    expect(controller.config.announcement('en'), isNull);
    expect(controller.config.homeSloganVisible, isTrue);
  });

  test('a failed refresh keeps the last homepage slogan value', () async {
    final repository = _SwitchingRemoteConfig(
      const RemoteConfig(disabledFeatures: {'home_slogan'}),
    );
    final controller = RemoteConfigController(repository: repository);
    await controller.refresh();
    expect(controller.config.homeSloganVisible, isFalse);
    repository.fail = true;
    await controller.refresh();
    expect(controller.config.homeSloganVisible, isFalse);
    expect(controller.config.maintenance, isFalse);
  });

  test('a loaded document hides only the listed features and categories', () async {
    final controller = RemoteConfigController(
      repository: _FixedRemoteConfig(
        const RemoteConfig(
          maintenance: true,
          maintenanceEn: 'Back soon',
          announcementEn: 'Holiday hours',
          hiddenCategorySlugs: {'jobs'},
          disabledFeatures: {'compare'},
          iosDisabledFeatures: {'stories'},
        ),
      ),
    );
    await controller.refresh();
    expect(controller.config.maintenanceText('en'), 'Back soon');
    expect(controller.config.announcement('en'), 'Holiday hours');
    expect(controller.config.categoryVisible('jobs'), isFalse);
    expect(controller.config.categoryVisible('furniture'), isTrue);
    expect(
      controller.config.featureEnabled('compare', TargetPlatform.android),
      isFalse,
    );
    expect(
      controller.config.featureEnabled('stories', TargetPlatform.iOS),
      isFalse,
    );
    expect(
      controller.config.featureEnabled('stories', TargetPlatform.android),
      isTrue,
    );
  });
}

class _FailingRemoteConfig implements RemoteConfigRepository {
  @override
  Future<RemoteConfig?> fetch() async => throw StateError('offline');

  @override
  Future<void> save(RemoteConfig config) async {}
}

class _SwitchingRemoteConfig implements RemoteConfigRepository {
  _SwitchingRemoteConfig(this.config);

  final RemoteConfig config;
  bool fail = false;

  @override
  Future<RemoteConfig?> fetch() async {
    if (fail) throw StateError('offline');
    return config;
  }

  @override
  Future<void> save(RemoteConfig config) async {}
}

class _FixedRemoteConfig implements RemoteConfigRepository {
  _FixedRemoteConfig(this.config);

  final RemoteConfig config;

  @override
  Future<RemoteConfig?> fetch() async => config;

  @override
  Future<void> save(RemoteConfig config) async {}
}
