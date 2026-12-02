import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/notifications/push_service.dart';
import '../../auth/application/auth_controller.dart';
import '../../listings/domain/listing_models.dart';
import '../../splash/presentation/splash_view.dart';
import '../application/browse_country.dart';

/// Browsing stays on Kuwait. An account with no country is given the
/// Kuwait record. Existing profile countries are not rewritten.
/// Location services are not used.
class StartupPermissions extends StatefulWidget {
  const StartupPermissions({super.key});

  @override
  State<StartupPermissions> createState() => _StartupPermissionsState();
}

class _StartupPermissionsState extends State<StartupPermissions> {
  var _started = false;
  var _asking = false;
  AuthController? _auth;

  @override
  void initState() {
    super.initState();
    if (LaunchSequence.splashFinished.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    } else {
      LaunchSequence.splashFinished.addListener(_onSplash);
    }
  }

  void _onSplash() {
    if (!LaunchSequence.splashFinished.value) return;
    LaunchSequence.splashFinished.removeListener(_onSplash);
    _run();
  }

  @override
  void dispose() {
    LaunchSequence.splashFinished.removeListener(_onSplash);
    _auth?.removeListener(_onAuth);
    super.dispose();
  }

  Future<void> _run() async {
    if (_started || !mounted) return;
    _started = true;
    final scope = AppScope.of(context);
    final browse = scope.browseCountry;
    if (browse == null) return;
    _auth = scope.authController;
    _auth!.addListener(_onAuth);
    await PushService.ready;
    if (!mounted) return;
    await _selectCode(browse, 'KW');
    await _syncAccount();
  }

  void _onAuth() {
    unawaited(_syncAccount());
  }

  Future<void> _selectCode(BrowseCountryController browse, String code) async {
    final countries = await _countries();
    if (!mounted) return;
    for (final country in countries) {
      if (country.code.trim().toUpperCase() == code) {
        await browse.select(country);
        return;
      }
    }
  }

  Future<void> _syncAccount() async {
    if (!mounted || _asking) return;
    final scope = AppScope.of(context);
    final browse = scope.browseCountry;
    final auth = scope.authController;
    if (browse == null || !auth.isSignedIn || auth.profileLoading) return;
    final profile = auth.profile;
    if (profile == null) return;

    final countries = await _countries();
    if (!mounted || _asking) return;
    final countryId = profile.countryId;
    if (!mounted) return;
    if (countryId != null && countryId.isNotEmpty) return;
    ListingCountry? kuwait;
    for (final country in countries) {
      if (country.code.trim().toUpperCase() == 'KW') kuwait = country;
    }
    if (kuwait == null) return;
    _asking = true;
    try {
      await auth.updateCountry(countryId: kuwait.id);
      await browse.select(kuwait);
    } catch (_) {
      // The account keeps its current country until the next launch.
    } finally {
      _asking = false;
    }
  }

  Future<List<ListingCountry>> _countries() async {
    try {
      final rows = await AppScope.of(
        context,
      ).listingsRepository.fetchCountries();
      return [
        for (final country in rows)
          if (gccCountryCodes.contains(country.code.trim().toUpperCase()))
            country,
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
