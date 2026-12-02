import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../data/listing_insights.dart';
import '../domain/ad.dart';
import 'widgets/ad_card.dart';
import 'widgets/listing_grid.dart';

/// Same-subcategory listings under the details. Hidden when there are none.
class SimilarListingsSection extends StatefulWidget {
  const SimilarListingsSection({super.key, required this.ad});

  final Ad ad;

  @override
  State<SimilarListingsSection> createState() => _SimilarListingsSectionState();
}

class _SimilarListingsSectionState extends State<SimilarListingsSection> {
  Future<List<Ad>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<Ad>> _load() {
    final repository = AppScope.of(context).adsRepository;
    if (repository is! ListingInsights) return Future.value(const []);
    final insights = repository as ListingInsights;
    return insights.relatedListings(widget.ad).catchError((Object _) {
      return const <Ad>[];
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Ad>>(
      future: _future,
      builder: (context, snapshot) {
        final ads = snapshot.data;
        if (ads == null || ads.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.xl),
            Text(
              context.l10n.similarListings,
              key: const Key('similar-listings-title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            AdaptiveListingGrid(
              key: const Key('similar-listings'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ads.length,
              itemBuilder: (context, index) {
                final ad = ads[index];
                return AdCard(
                  ad: ad,
                  width: double.infinity,
                  onTap: () => context.push(AppRoutes.listingPath(ad.id)),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
