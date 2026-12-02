import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../ads/domain/listing_specs.dart';
import '../../ads/presentation/listing_watermark.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../domain/listing_preview.dart';
import 'listing_map_section.dart';

/// Full-screen preview of the form that is still on the previous route.
///
/// Nothing here creates a listing, uploads media, or reads Supabase.
class ListingPreviewScreen extends StatelessWidget {
  const ListingPreviewScreen({super.key, required this.data});

  final ListingPreviewData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final price = _price(l10n);
    final facts = _facts(l10n);
    return Scaffold(
      key: const Key('listing-preview-screen'),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.addAdPreview),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: OutlinedButton(
            key: const Key('listing-preview-back'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.previewBackToEdit),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: context.contentPadding.copyWith(bottom: AppSpacing.xxxl),
              sliver: SliverToBoxAdapter(
                child: MaxWidthBox(
                  maxWidth: 720,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Gallery(data: data),
                      const SizedBox(height: AppSpacing.lg),
                      if (price != null) ...[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            price,
                            key: const Key('listing-preview-price'),
                            maxLines: 1,
                            softWrap: false,
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                              color: theme.brightness == Brightness.dark
                                  ? const Color(0xFFFFFFFF)
                                  : const Color(0xFF000000),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      if (data.title != null)
                        Text(
                          data.title!,
                          key: const Key('listing-preview-title'),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        _FactCard(rows: facts),
                      ],
                      if (data.description != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          data.description!,
                          key: const Key('listing-preview-description'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.5,
                          ),
                        ),
                      ],
                      if (data.specs.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _SpecGroups(specs: data.specs),
                      ],
                      if (data.contactPhone != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _FactCard(
                          rows: [
                            (l10n.addAdSectionContact, data.contactPhone!),
                          ],
                        ),
                      ],
                      if (data.inspectionName != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          '${l10n.vehicleInspection} · ${data.inspectionName}',
                          key: const Key('listing-preview-inspection'),
                        ),
                      ],
                      if (data.pin != null) ...[
                        const SizedBox(height: AppSpacing.xl),
                        ListingMapSection(pin: data.pin, interactive: false),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _price(AppLocalizations l10n) {
    if (data.onBid) {
      final amount = data.amount;
      final currency = data.currency;
      if (amount == null || currency == null) return l10n.listingOnBid;
      return '${l10n.listingOnBid} · ${l10n.listingCurrentOffer} $amount $currency';
    }
    final amount = data.amount;
    final currency = data.currency;
    if (amount == null || currency == null) return l10n.listingPriceOnRequest;
    return '$amount $currency';
  }

  List<(String, String)> _facts(AppLocalizations l10n) {
    return [
      if (data.category != null) (l10n.addAdStepCategory, data.category!),
      if (data.subcategory != null)
        (l10n.addAdFieldSubcategory, data.subcategory!),
      if (data.country != null) (l10n.addAdFieldCountry, data.country!),
      if (data.city != null) (l10n.addAdFieldLocation, data.city!),
      if (data.district != null) (l10n.filterArea, data.district!),
      if (data.currency != null && data.amount != null)
        (l10n.previewCurrency, data.currency!),
      if (data.plateCovered) (l10n.platePrivacyHide, l10n.previewPlateApplied),
      if (data.video != null)
        (
          l10n.listingVideoLabel,
          data.video!.durationSeconds == null
              ? l10n.previewVideoReady
              : '${data.video!.durationSeconds!.toStringAsFixed(data.video!.durationSeconds! >= 10 ? 0 : 1)}s',
        ),
    ];
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.data});

  final ListingPreviewData data;

  @override
  Widget build(BuildContext context) {
    if (data.images.isEmpty && data.video == null) {
      return SizedBox(
        height: 220,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: context.palette.heroGradient),
          child: Center(
            child: Text(
              data.categoryEmoji,
              textAlign: TextAlign.center,
              style: const TextStyle(inherit: false, fontSize: 48, height: 1),
            ),
          ),
        ),
      );
    }
    final count = data.images.length + (data.video == null ? 0 : 1);
    return SizedBox(
      height: 280,
      child: PageView.builder(
        itemCount: count,
        itemBuilder: (context, index) {
          if (index >= data.images.length) {
            return const _VideoSlide();
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: context.palette.surface,
                child: Image.memory(
                  data.images[index].bytes,
                  key: Key('listing-preview-image-$index'),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) =>
                      Center(child: Text(data.categoryEmoji)),
                ),
              ),
              const ListingImageWatermark(),
            ],
          );
        },
      ),
    );
  }
}

class _VideoSlide extends StatelessWidget {
  const _VideoSlide();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.surface,
      child: Center(
        child: Icon(
          Icons.play_circle_outline,
          key: const Key('listing-preview-video'),
          size: 56,
          color: context.palette.textSecondary,
        ),
      ),
    );
  }
}

class _FactCard extends StatelessWidget {
  const _FactCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            for (var index = 0; index < rows.length; index++) ...[
              if (index > 0)
                Divider(height: 16, thickness: 0.5, color: palette.hairline),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      rows[index].$1,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 3,
                    child: Text(
                      rows[index].$2,
                      key: Key('listing-preview-fact-${rows[index].$1}'),
                      textAlign: TextAlign.start,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SpecGroups extends StatelessWidget {
  const _SpecGroups({required this.specs});

  final List<ListingSpec> specs;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final l10n = context.l10n;
    final palette = context.palette;
    final theme = Theme.of(context);
    final groups = <String, List<ListingSpec>>{};
    for (final spec in specs) {
      groups.putIfAbsent(spec.group, () => []).add(spec);
    }
    return Column(
      key: const Key('listing-preview-specs'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in groups.entries) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: AppRadii.lgAll,
              border: Border.all(color: palette.silver100),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _specTitle(l10n, entry.key),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  for (final spec in entry.value)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: Text(spec.labelFor(language))),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              spec.valueFor(language),
                              key: Key('listing-preview-spec-${spec.labelEn}'),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

String _specTitle(AppLocalizations l10n, String group) {
  return switch (group) {
    specGroupOverview => l10n.listingSpecsOverview,
    vehicleSpecAppearance => l10n.vehicleSectionAppearance,
    vehicleSpecMechanical => l10n.vehicleSectionMechanical,
    vehicleSpecEquipment => l10n.vehicleSectionEquipment,
    vehicleSpecSale => l10n.vehicleSectionSale,
    _ => l10n.listingSpecsDetails,
  };
}
