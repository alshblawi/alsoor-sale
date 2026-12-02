import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../ads/domain/ad.dart';
import '../../categories/domain/ad_category.dart';
import '../../listings/presentation/price_range_fields.dart';
import '../domain/smart_query.dart';

const _centers = <String, LatLng>{
  'KW': LatLng(29.3759, 47.9774),
  'SA': LatLng(24.7136, 46.6753),
  'AE': LatLng(25.2048, 55.2708),
  'QA': LatLng(25.2854, 51.5310),
  'BH': LatLng(26.2235, 50.5876),
  'OM': LatLng(23.5880, 58.3829),
};

/// Public listing pins. The selected point is kept on this screen only.
class MapSearchScreen extends StatefulWidget {
  const MapSearchScreen({super.key});

  @override
  State<MapSearchScreen> createState() => _MapSearchScreenState();
}

class _MapSearchScreenState extends State<MapSearchScreen> {
  final _map = MapController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  LatLng _center = _centers['KW']!;
  String? _category;
  int? _radiusKm;
  List<Ad> _ads = const [];
  var _loading = false;
  var _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final code = AppScope.of(context).browseCountry?.countryCode;
    final center = _centers[code];
    if (center != null) _center = center;
    _load();
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repository = AppScope.of(context).adsRepository;
    if (repository is! SupabaseAdsRepository) return;
    setState(() => _loading = true);
    try {
      final ads = await repository.fetchMapListings(
        categorySlug: _category,
        minPrice: int.tryParse(_min.text.trim()),
        maxPrice: int.tryParse(_max.text.trim()),
      );
      if (!mounted) return;
      setState(() => _ads = ads);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Ad> get _visible {
    final radius = _radiusKm;
    if (radius == null) return _ads;
    return [
      for (final ad in _ads)
        if (ad.latitude != null &&
            ad.longitude != null &&
            distanceKm(
                  _center.latitude,
                  _center.longitude,
                  ad.latitude!,
                  ad.longitude!,
                ) <=
                radius)
          ad,
    ];
  }

  Future<void> _nearMe() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 8),
      ),
    );
    if (!mounted) return;
    final next = LatLng(position.latitude, position.longitude);
    setState(() => _center = next);
    _map.move(next, 12);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pins = _visible;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.mapSearch, textAlign: TextAlign.center),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PriceRangeFields(
                  minController: _min,
                  maxController: _max,
                  onSubmitted: (_) => _load(),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DropdownButton<String?>(
                      value: _category,
                      hint: Text(l10n.navCategories),
                      items: [
                        DropdownMenuItem(value: null, child: Text(l10n.mapAny)),
                        for (final category in AdCategory.classified)
                          DropdownMenuItem(
                            value: category.slug,
                            child: Text(category.label(l10n)),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _category = value);
                        _load();
                      },
                    ),
                    for (final radius in [null, 5, 25, 50])
                      ChoiceChip(
                        label: Text(
                          radius == null
                              ? l10n.mapAny
                              : '$radius ${l10n.mapKm}',
                        ),
                        selected: _radiusKm == radius,
                        onSelected: (_) => setState(() => _radiusKm = radius),
                      ),
                    TextButton(onPressed: _nearMe, child: Text(l10n.mapNearMe)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: pins.isEmpty && !_loading
                ? EmptyState(
                    icon: Icons.map_outlined,
                    title: l10n.mapSearch,
                    message: l10n.mapEmpty,
                  )
                : FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: 11,
                      onTap: (_, point) => setState(() => _center = point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        fallbackUrl:
                            'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.alsoor.app',
                        tileDisplay: const TileDisplay.instantaneous(),
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _center,
                            width: 18,
                            height: 18,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0xFF007AFF),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          for (final ad in pins)
                            if (ad.latitude != null && ad.longitude != null)
                              Marker(
                                point: LatLng(ad.latitude!, ad.longitude!),
                                width: 36,
                                height: 36,
                                child: IconButton(
                                  tooltip: ad.title,
                                  onPressed: () => context.push(
                                    AppRoutes.listingPath(ad.id),
                                  ),
                                  icon: const Icon(Icons.location_on),
                                ),
                              ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
