import 'package:shared_preferences/shared_preferences.dart';

import '../../listings/domain/listing_models.dart';
import 'browse_country.dart';

/// What the device can do for a single When In Use reading.
enum DeviceLocationAccess {
  /// The system dialog has not been answered. It may be shown once.
  notDetermined,

  /// When In Use, or an older Always grant. Enough for one country reading.
  whenInUse,

  /// The person denied the dialog. Do not show it again.
  denied,

  /// Restricted, or permanently denied. Do not show the dialog again.
  restricted,

  /// The device location switch is off.
  servicesDisabled,

  /// The platform could not answer. The app stays usable.
  unavailable,
}

/// Where the Settings button should send the person.
enum DeviceSettingsTarget { none, application, locationServices }

/// Copy for the manual country dialog. This is not a permission dialog.
enum BrowseCountryPrompt { unavailable, outsideGcc, permissionOff }

enum BrowseCountryOutcome { skip, selectDetected, chooseManually }

class BrowseCountryResolution {
  const BrowseCountryResolution._({
    required this.outcome,
    this.isoCode,
    this.prompt = BrowseCountryPrompt.unavailable,
    this.settings = DeviceSettingsTarget.none,
  });

  const BrowseCountryResolution.skip()
    : this._(outcome: BrowseCountryOutcome.skip);

  const BrowseCountryResolution.detected(String isoCode)
    : this._(outcome: BrowseCountryOutcome.selectDetected, isoCode: isoCode);

  const BrowseCountryResolution.manual({
    required BrowseCountryPrompt prompt,
    DeviceSettingsTarget settings = DeviceSettingsTarget.none,
  }) : this._(
         outcome: BrowseCountryOutcome.chooseManually,
         prompt: prompt,
         settings: settings,
       );

  final BrowseCountryOutcome outcome;
  final String? isoCode;
  final BrowseCountryPrompt prompt;
  final DeviceSettingsTarget settings;

  bool get offerSettings => settings != DeviceSettingsTarget.none;
}

/// One When In Use fix and its country. Implementations must not persist
/// the coordinates.
abstract class DeviceCountrySource {
  Future<DeviceLocationAccess> currentAccess();

  /// Shows the native When In Use dialog. Never requests background access.
  Future<DeviceLocationAccess> requestWhenInUse();

  Future<({double latitude, double longitude})?> currentPoint();

  /// ISO 3166-1 alpha-2, upper case, from reverse geocoding.
  Future<String?> countryCode(double latitude, double longitude);
}

/// Prefers the reverse-geocoded country. A local GCC box is used only when
/// the geocoder returns nothing, and the coordinates are not kept.
String? browseCountryCode({
  String? geocodedCode,
  required double latitude,
  required double longitude,
}) {
  final code = geocodedCode?.trim().toUpperCase();
  if (code != null && code.length == 2) return code;
  return gccCountryCodeForPoint(latitude, longitude);
}

ListingCountry? countryForCode(List<ListingCountry> countries, String code) {
  final upper = code.trim().toUpperCase();
  for (final country in countries) {
    if (country.code.trim().toUpperCase() == upper) return country;
  }
  return null;
}

/// Decides the first-launch country step. A saved country is never replaced.
/// Web does not read the device location.
Future<BrowseCountryResolution> resolveBrowseCountry({
  required bool web,
  required bool hasSavedCountry,
  required bool alreadyAsked,
  DeviceCountrySource? source,
}) async {
  if (hasSavedCountry || alreadyAsked) {
    return const BrowseCountryResolution.skip();
  }
  if (web || source == null) {
    return const BrowseCountryResolution.manual(
      prompt: BrowseCountryPrompt.unavailable,
    );
  }

  var access = await source.currentAccess();
  if (access == DeviceLocationAccess.notDetermined) {
    access = await source.requestWhenInUse();
  }
  if (access == DeviceLocationAccess.whenInUse) {
    final point = await source.currentPoint();
    if (point == null) {
      return const BrowseCountryResolution.manual(
        prompt: BrowseCountryPrompt.unavailable,
      );
    }
    final code = await source.countryCode(point.latitude, point.longitude);
    final iso = browseCountryCode(
      geocodedCode: code,
      latitude: point.latitude,
      longitude: point.longitude,
    );
    if (iso != null && gccCountryCodes.contains(iso)) {
      return BrowseCountryResolution.detected(iso);
    }
    return const BrowseCountryResolution.manual(
      prompt: BrowseCountryPrompt.outsideGcc,
    );
  }
  return BrowseCountryResolution.manual(
    prompt: BrowseCountryPrompt.permissionOff,
    settings: access == DeviceLocationAccess.servicesDisabled
        ? DeviceSettingsTarget.locationServices
        : DeviceSettingsTarget.application,
  );
}

class BrowseCountryPromptRequest {
  const BrowseCountryPromptRequest({
    required this.countries,
    required this.prompt,
    required this.settings,
  });

  final List<ListingCountry> countries;
  final BrowseCountryPrompt prompt;
  final DeviceSettingsTarget settings;

  bool get offerSettings => settings != DeviceSettingsTarget.none;
}

/// Applies a resolution. Returns a dialog request when the person still
/// needs to choose. Coordinates are never written.
Future<BrowseCountryPromptRequest?> applyBrowseCountryResolution({
  required BrowseCountryResolution resolution,
  required BrowseCountryController browse,
  required SharedPreferences preferences,
  required List<ListingCountry> countries,
}) async {
  if (resolution.outcome == BrowseCountryOutcome.skip) return null;
  if (browse.countryId != null && browse.countryId!.isNotEmpty) return null;

  Future<void> rememberAttempt() {
    return preferences.setBool(BrowseCountryController.askedKey, true);
  }

  if (resolution.outcome == BrowseCountryOutcome.selectDetected) {
    final match = countryForCode(countries, resolution.isoCode ?? '');
    if (match != null) {
      await rememberAttempt();
      await browse.select(match);
      return null;
    }
  }

  await rememberAttempt();
  if (countries.isEmpty && !resolution.offerSettings) return null;
  return BrowseCountryPromptRequest(
    countries: countries,
    prompt: resolution.prompt,
    settings: resolution.settings,
  );
}
