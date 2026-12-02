import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../application/country_detection.dart';

/// Core Location on iOS and the platform location service on Android.
///
/// [requestWhenInUse] is the only permission request. It maps to
/// `requestWhenInUseAuthorization` when the app declares When In Use and
/// does not declare Always. One [Geolocator.getCurrentPosition] call is used.
/// There is no position stream and no background update.
class GeolocatorCountrySource implements DeviceCountrySource {
  GeolocatorCountrySource({Geocoding? geocoding})
    : _geocoding = geocoding ?? Geocoding();

  final Geocoding _geocoding;

  @override
  Future<DeviceLocationAccess> currentAccess() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return DeviceLocationAccess.servicesDisabled;
      }
      return _beforeRequest(await Geolocator.checkPermission());
    } catch (_) {
      return DeviceLocationAccess.unavailable;
    }
  }

  @override
  Future<DeviceLocationAccess> requestWhenInUse() async {
    try {
      return _afterRequest(await Geolocator.requestPermission());
    } catch (_) {
      return DeviceLocationAccess.unavailable;
    }
  }

  @override
  Future<({double latitude, double longitude})?> currentPoint() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> countryCode(double latitude, double longitude) async {
    String? geocoded;
    try {
      final marks = await _geocoding.placemarkFromCoordinates(
        latitude,
        longitude,
      );
      for (final mark in marks) {
        final code = mark.isoCountryCode?.trim().toUpperCase();
        if (code != null && code.length == 2) {
          geocoded = code;
          break;
        }
      }
    } catch (_) {
      geocoded = null;
    }
    return browseCountryCode(
      geocodedCode: geocoded,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

DeviceLocationAccess _beforeRequest(LocationPermission permission) {
  switch (permission) {
    case LocationPermission.whileInUse:
    case LocationPermission.always:
      return DeviceLocationAccess.whenInUse;
    case LocationPermission.deniedForever:
      return DeviceLocationAccess.restricted;
    case LocationPermission.denied:
      return DeviceLocationAccess.notDetermined;
    case LocationPermission.unableToDetermine:
      return DeviceLocationAccess.unavailable;
  }
}

DeviceLocationAccess _afterRequest(LocationPermission permission) {
  switch (permission) {
    case LocationPermission.whileInUse:
    case LocationPermission.always:
      return DeviceLocationAccess.whenInUse;
    case LocationPermission.deniedForever:
      return DeviceLocationAccess.restricted;
    case LocationPermission.denied:
      return DeviceLocationAccess.denied;
    case LocationPermission.unableToDetermine:
      return DeviceLocationAccess.unavailable;
  }
}

/// Opens the system Settings app. Location services open the location page.
Future<void> openDeviceLocationSettings(DeviceSettingsTarget target) {
  switch (target) {
    case DeviceSettingsTarget.application:
      return Geolocator.openAppSettings();
    case DeviceSettingsTarget.locationServices:
      return Geolocator.openLocationSettings();
    case DeviceSettingsTarget.none:
      return Future<void>.value();
  }
}
