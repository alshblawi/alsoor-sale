import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../application/compare_tray.dart';
import '../domain/ad.dart';
import 'listing_price_label.dart';

class CompareListingButton extends StatelessWidget {
  const CompareListingButton({super.key, required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final remote = scope.remoteConfig?.config;
    if (remote != null &&
        !remote.featureEnabled('compare', Theme.of(context).platform)) {
      return const SizedBox.shrink();
    }
    final tray = scope.compareTray;
    if (tray == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: tray,
      builder: (context, _) {
        final selected = tray.contains(ad.id);
        return Wrap(
          spacing: AppSpacing.xs,
          children: [
            OutlinedButton(
              onPressed: () {
                final block = tray.toggle(ad);
                if (block == null || !context.mounted) return;
                final message = switch (block) {
                  CompareBlock.differentCategory => l10n.compareCategory,
                  CompareBlock.full => l10n.compareFull,
                };
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(message)));
              },
              child: Text(selected ? l10n.compareRemove : l10n.compareAdd),
            ),
            if (tray.ads.length >= 2)
              TextButton(
                onPressed: () => context.push(AppRoutes.compare),
                child: Text(l10n.compareOpen),
              ),
          ],
        );
      },
    );
  }
}

class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tray = AppScope.of(context).compareTray;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.compareTitle, textAlign: TextAlign.center),
      ),
      body: tray == null
          ? const SizedBox.shrink()
          : ListenableBuilder(
              listenable: tray,
              builder: (context, _) {
                if (tray.ads.length < 2) {
                  return Center(
                    child: EmptyState(
                      icon: Icons.compare_arrows_rounded,
                      title: l10n.compareTitle,
                      message: l10n.compareEmpty,
                    ),
                  );
                }
                return _Table(ads: tray.ads);
              },
            ),
    );
  }
}

class _ComparePhoto extends StatelessWidget {
  const _ComparePhoto({required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    final url = ad.imageUrl;
    final placeholder = ColoredBox(
      key: Key('compare-image-missing-${ad.id}'),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.image_outlined)),
    );
    return ClipRRect(
      key: Key('compare-image-${ad.id}'),
      borderRadius: AppRadii.mdAll,
      child: AspectRatio(
        aspectRatio: 1,
        child: url == null
            ? placeholder
            : Image.network(
                url,
                key: Key('compare-photo-${ad.id}'),
                fit: BoxFit.cover,
                cacheWidth: 360,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.ads});

  final List<Ad> ads;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final labels = <String, String>{};
    for (final ad in ads) {
      for (final spec in ad.specs) {
        labels.putIfAbsent(spec.labelEn, () => spec.labelFor(language));
      }
    }
    final rows = <(String, List<String>)>[
      (l10n.comparePrice, [for (final ad in ads) listingPriceLabel(l10n, ad)]),
      (l10n.compareCity, [for (final ad in ads) ad.cityFor(language)]),
      if (ads.any((ad) => ad.condition != null))
        (l10n.compareCondition, [for (final ad in ads) ad.condition ?? '—']),
      for (final entry in labels.entries)
        (
          entry.value,
          [
            for (final ad in ads)
              ad.specs
                      .where((spec) => spec.labelEn == entry.key)
                      .map((spec) => spec.valueFor(language))
                      .firstOrNull ??
                  '—',
          ],
        ),
    ];
    return ListView(
      padding: context.contentPadding,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 120),
            for (final ad in ads)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: _ComparePhoto(ad: ad),
                ),
              ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 120),
            for (final ad in ads)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Text(
                    ad.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ),
          ],
        ),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 120, child: Text(row.$1)),
                for (final value in row.$2)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Text(value.isEmpty ? '—' : value),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
