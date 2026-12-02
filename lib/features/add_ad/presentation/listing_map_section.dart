import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../listings/domain/listing_models.dart';
import '../data/address_search.dart';
import 'map_tiles.dart';

/// Gulf center used until the seller drops a pin or shares GPS.
const LatLng _defaultCenter = LatLng(29.3759, 47.9774);

/// Interactive map for choosing an optional listing pin.
class ListingMapSection extends StatefulWidget {
  const ListingMapSection({
    super.key,
    required this.pin,
    required this.interactive,
    this.onChanged,
    this.onClear,
  });

  final ListingPin? pin;
  final bool interactive;
  final ValueChanged<ListingPin>? onChanged;
  final VoidCallback? onClear;

  @override
  State<ListingMapSection> createState() => _ListingMapSectionState();
}

class _ListingMapSectionState extends State<ListingMapSection> {
  final _address = TextEditingController();
  final _addresses = NominatimAddressSearch();
  Timer? _searchTimer;
  var _locating = false;
  var _searching = false;
  var _denied = false;
  var _unavailable = false;
  var _searchFailed = false;
  var _noResults = false;
  var _updatingAddress = false;
  var _skipReverse = false;
  var _queryGeneration = 0;
  LatLng? _cameraTarget;
  var _cameraToken = 0;

  @override
  void dispose() {
    _searchTimer?.cancel();
    _addresses.close();
    _address.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ListingMapSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.interactive) return;
    final pin = widget.pin;
    final previous = oldWidget.pin;
    if (pin == null) {
      if (previous != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.pin == null) _setAddressText('');
        });
      }
      return;
    }
    if (_skipReverse) {
      _skipReverse = false;
      return;
    }
    if (previous == null ||
        previous.latitude != pin.latitude ||
        previous.longitude != pin.longitude) {
      unawaited(_reverse(pin));
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _denied = false;
      _unavailable = false;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _unavailable = true);
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      _moveTo(position.latitude, position.longitude);
    } on PermissionDeniedException {
      if (mounted) setState(() => _denied = true);
    } catch (_) {
      if (mounted) setState(() => _unavailable = true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _setPin(double latitude, double longitude) {
    _moveTo(latitude, longitude);
  }

  void _moveTo(double latitude, double longitude) {
    setState(() {
      _cameraTarget = LatLng(latitude, longitude);
      _cameraToken += 1;
    });
    widget.onChanged?.call(
      ListingPin(latitude: latitude, longitude: longitude),
    );
  }

  void _scheduleSearch(String value) {
    _searchTimer?.cancel();
    final generation = ++_queryGeneration;
    final query = value.trim();
    if (query.length < 3) {
      setState(() {
        _searching = false;
        _searchFailed = false;
        _noResults = false;
        _suggestions = [];
      });
      return;
    }
    final languageCode = Localizations.localeOf(context).languageCode;
    _searchTimer = Timer(const Duration(seconds: 1), () {
      unawaited(_search(query, generation, languageCode));
    });
  }

  List<AddressSuggestion> _suggestions = [];

  Future<void> _search(
    String query,
    int generation,
    String languageCode,
  ) async {
    setState(() {
      _searching = true;
      _searchFailed = false;
      _noResults = false;
    });
    try {
      final results = await _addresses.search(
        query,
        languageCode: languageCode,
      );
      if (!mounted || generation != _queryGeneration) return;
      setState(() {
        _suggestions = results;
        _noResults = results.isEmpty;
      });
    } catch (error) {
      if (kDebugMode) debugPrint('forsale address search: $error');
      if (!mounted || generation != _queryGeneration) return;
      setState(() {
        _suggestions = [];
        _searchFailed = true;
      });
    } finally {
      if (mounted && generation == _queryGeneration) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _reverse(ListingPin pin) async {
    final generation = ++_queryGeneration;
    final languageCode = Localizations.localeOf(context).languageCode;
    try {
      final result = await _addresses.reverse(
        pin.latitude,
        pin.longitude,
        languageCode: languageCode,
      );
      if (!mounted || generation != _queryGeneration || result == null) return;
      _setAddressText(result.label);
    } catch (error) {
      if (kDebugMode) debugPrint('forsale address reverse: $error');
    }
  }

  Future<void> _openDirections() async {
    final pin = widget.pin;
    if (pin == null || widget.interactive) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${pin.latitude},${pin.longitude}',
      'travelmode': 'driving',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.listingDirectionsFailed)),
    );
  }

  void _select(AddressSuggestion suggestion) {
    _searchTimer?.cancel();
    _queryGeneration += 1;
    _skipReverse = true;
    _setAddressText(suggestion.label);
    FocusScope.of(context).unfocus();
    _moveTo(suggestion.latitude, suggestion.longitude);
  }

  void _setAddressText(String value) {
    _updatingAddress = true;
    _address.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _updatingAddress = false;
    setState(() {
      _suggestions = [];
      _noResults = false;
      _searchFailed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pin = widget.pin;
    final center = pin == null
        ? _defaultCenter
        : LatLng(pin.latitude, pin.longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.addAdMapTitle, style: Theme.of(context).textTheme.titleSmall),
        if (widget.interactive) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.addAdMapHelper,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        if (widget.interactive) ...[
          TextField(
            key: const Key('address-search'),
            controller: _address,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: l10n.addAdAddressLabel,
              hintText: l10n.addAdAddressHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            onChanged: (value) {
              if (_updatingAddress) return;
              _scheduleSearch(value);
            },
          ),
          if (_suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: AppRadii.mdAll,
                  border: Border.all(color: context.palette.silver100),
                ),
                child: Column(
                  children: [
                    for (final suggestion in _suggestions)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(suggestion.label),
                        onTap: () => _select(suggestion),
                      ),
                  ],
                ),
              ),
            ),
          if (_noResults || _searchFailed) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              _searchFailed
                  ? l10n.addAdAddressFailed
                  : l10n.addAdAddressNoResults,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: _searchFailed
                    ? context.palette.error
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
        GestureDetector(
          onTap: !widget.interactive && pin != null ? _openDirections : null,
          child: AbsorbPointer(
            absorbing: !widget.interactive,
            child: ClipRRect(
              borderRadius: AppRadii.mdAll,
              child: SizedBox(
                key: const Key('listing-map'),
                height: 220,
                child: showMapTiles
                    ? _LiveMap(
                        center: center,
                        zoom: pin == null ? 11 : 15,
                        interactive: widget.interactive,
                        showPin: pin != null,
                        onTap: widget.interactive ? _setPin : null,
                        follow: _cameraTarget,
                        followToken: _cameraToken,
                      )
                    : _MapPlaceholder(
                        hasPin: pin != null,
                        onTap: widget.interactive
                            ? () => _setPin(
                                _defaultCenter.latitude,
                                _defaultCenter.longitude,
                              )
                            : null,
                      ),
              ),
            ),
          ),
        ),
        if (!widget.interactive && pin != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: _openDirections,
              icon: const Icon(Icons.directions_rounded),
              label: Text(l10n.listingDirections),
            ),
          ),
        ],
        if (widget.interactive) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              OutlinedButton.icon(
                key: const Key('current-location'),
                onPressed: !widget.interactive || _locating
                    ? null
                    : _useCurrentLocation,
                icon: _locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded),
                label: Text(l10n.addAdUseLocation),
              ),
              if (pin != null)
                TextButton(
                  onPressed: widget.onClear,
                  child: Text(l10n.addAdClearPin),
                ),
            ],
          ),
        ],
        if (_denied || _unavailable) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            _denied ? l10n.addAdLocationDenied : l10n.addAdLocationUnavailable,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.palette.error),
          ),
          if (_denied)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: Geolocator.openAppSettings,
                child: Text(l10n.addAdOpenSettings),
              ),
            ),
        ],
      ],
    );
  }
}

class _LiveMap extends StatefulWidget {
  const _LiveMap({
    required this.center,
    required this.zoom,
    required this.interactive,
    required this.showPin,
    required this.onTap,
    this.follow,
    this.followToken = 0,
  });

  final LatLng center;
  final double zoom;
  final bool interactive;
  final bool showPin;
  final void Function(double latitude, double longitude)? onTap;
  final LatLng? follow;
  final int followToken;

  @override
  State<_LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<_LiveMap> {
  final _controller = MapController();
  final _tiles = NetworkTileProvider(
    cachingProvider: const DisabledMapCachingProvider(),
    headers: {'User-Agent': 'forsale/1.0 (com.alsoor.app)'},
  );
  var _ready = false;
  var _appliedFollow = 0;

  @override
  void didUpdateWidget(covariant _LiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyFollow();
  }

  void _onReady() {
    _ready = true;
    _controller.move(widget.center, widget.zoom);
    _applyFollow();
  }

  void _applyFollow() {
    final target = widget.follow;
    if (!_ready || target == null || widget.followToken == _appliedFollow) {
      return;
    }
    _appliedFollow = widget.followToken;
    _controller.move(target, widget.zoom);
  }

  @override
  Widget build(BuildContext context) {
    final pinColor = context.palette.error;
    return RepaintBoundary(
      child: FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: widget.center,
          initialZoom: widget.zoom,
          backgroundColor: context.palette.silver50,
          interactionOptions: InteractionOptions(
            flags: widget.interactive
                ? InteractiveFlag.all
                : InteractiveFlag.none,
          ),
          onMapReady: _onReady,
          onTap: widget.onTap == null
              ? null
              : (_, point) => widget.onTap!(point.latitude, point.longitude),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            fallbackUrl:
                'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.alsoor.app',
            tileProvider: _tiles,
            // Fade-in starts at opacity 0. On iOS that animation often never
            // paints, so the map stays the empty background color.
            tileDisplay: const TileDisplay.instantaneous(),
            evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
          ),
          if (widget.showPin)
            MarkerLayer(
              markers: [
                Marker(
                  point: widget.center,
                  width: 36,
                  height: 36,
                  alignment: Alignment.topCenter,
                  child: Icon(Icons.location_on, size: 36, color: pinColor),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.hasPin, required this.onTap});

  final bool hasPin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.palette.silver50),
        child: Center(
          child: Icon(
            hasPin ? Icons.location_on : Icons.map_outlined,
            size: 36,
            color: hasPin ? context.palette.error : context.palette.silver300,
          ),
        ),
      ),
    );
  }
}
