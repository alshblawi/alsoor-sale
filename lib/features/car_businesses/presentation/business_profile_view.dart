import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../ads/presentation/listing_photo_viewer.dart';
import '../domain/business_car_display.dart';
import '../domain/car_business.dart';

/// Business identity stays in the header. The description uses the full
/// width so a long paragraph wraps instead of sitting beside the logo.
class BusinessProfileHeader extends StatelessWidget {
  const BusinessProfileHeader({
    super.key,
    required this.business,
    required this.official,
  });

  final CarBusiness business;
  final String official;

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final name = business.publicName(english ? 'en' : 'ar');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BusinessLogo(url: business.logoUrl),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    key: const Key('business-profile-name'),
                    softWrap: true,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (business.kind == CarBusinessKind.agency &&
                      business.isPublic)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        official,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: context.palette.accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (publicBusinessCarText(business.description).isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            publicBusinessCarText(business.description),
            key: const Key('business-profile-description'),
            softWrap: true,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.5,
            ),
          ),
        ],
        if ((business.location ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text((business.location ?? '').trim(), softWrap: true),
        ],
        _BusinessPhone(phone: business.phone),
      ],
    );
  }
}

class _BusinessLogo extends StatelessWidget {
  const _BusinessLogo({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: Container(
        width: 84,
        height: 84,
        color: palette.surface,
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: palette.silver200),
          borderRadius: BorderRadius.circular(21),
        ),
        child: url == null
            ? Icon(Icons.storefront_outlined, color: palette.textSecondary)
            : Image.network(
                url!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  Icons.storefront_outlined,
                  color: palette.textSecondary,
                ),
              ),
      ),
    );
  }
}

class _BusinessPhone extends StatelessWidget {
  const _BusinessPhone({required this.phone});

  final String? phone;

  @override
  Widget build(BuildContext context) {
    final local = localCarBusinessPhone(phone);
    final dial = dialCarBusinessPhone(phone);
    final whatsApp = whatsAppCarBusinessPhone(phone);
    if (local == null || dial == null || whatsApp == null) {
      return const SizedBox.shrink();
    }
    final english = Localizations.localeOf(context).languageCode == 'en';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            local,
            key: const Key('business-profile-phone'),
            textDirection: TextDirection.ltr,
          ),
          TextButton(
            key: const Key('business-profile-call'),
            onPressed: () => launchUrl(
              Uri.parse('tel:$dial'),
              mode: LaunchMode.externalApplication,
            ),
            child: Text(english ? 'Call' : 'اتصال'),
          ),
          TextButton(
            key: const Key('business-profile-whatsapp'),
            onPressed: () => launchUrl(
              Uri.parse('https://wa.me/$whatsApp'),
              mode: LaunchMode.externalApplication,
            ),
            child: Text(english ? 'WhatsApp' : 'واتساب'),
          ),
        ],
      ),
    );
  }
}

class BusinessCarGrid extends StatelessWidget {
  const BusinessCarGrid({
    super.key,
    required this.cars,
    required this.onOpen,
  });

  final List<CarBusinessListing> cars;
  final ValueChanged<CarBusinessListing> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 3 : 2;
        const spacing = AppSpacing.sm;
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        final tileHeight = tileWidth / businessCarImageAspect + 128;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cars.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            mainAxisExtent: tileHeight,
          ),
          itemBuilder: (context, index) {
            final car = cars[index];
            return BusinessCarAdCard(
              car: car,
              onTap: () => onOpen(car),
            );
          },
        );
      },
    );
  }
}

class BusinessCarAdCard extends StatelessWidget {
  const BusinessCarAdCard({
    super.key,
    required this.car,
    required this.onTap,
  });

  final CarBusinessListing car;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final price = formatBusinessCarPrice(car.priceKwd);
    final missing = english ? 'Price not specified' : 'السعر غير محدد';
    final description = publicBusinessCarText(car.description);
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: palette.surface,
      elevation: 0,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        key: Key('business-car-card-${car.id}'),
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(
              color: dark ? palette.silver200 : const Color(0xFFE6E6E6),
            ),
            boxShadow: AppShadows.subtle,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: businessCarImageAspect,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadii.lg),
                  ),
                  child: _VehiclePhoto(url: car.imageUrl),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car.title,
                      key: Key('business-car-title-${car.id}'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      price ?? missing,
                      key: Key('business-car-price-${car.id}'),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        key: Key('business-car-description-${car.id}'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vehicle photo, or a neutral car mark. Never the business logo.
class _VehiclePhoto extends StatelessWidget {
  const _VehiclePhoto({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      key: const Key('business-car-placeholder'),
      color: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF141417)
          : const Color(0xFFF7F7F8),
      child: Center(
        child: Icon(
          Icons.directions_car_outlined,
          size: 36,
          color: context.palette.textSecondary,
        ),
      ),
    );
    final photo = url?.trim() ?? '';
    if (photo.isEmpty || photo.contains('/car-businesses/')) return placeholder;
    return NetworkListingImage(
      url: photo,
      fit: BoxFit.cover,
      cacheWidth: listingCacheWidth(context, 240),
      filterQuality: FilterQuality.low,
      fallback: placeholder,
      deferFallback: true,
      showWatermark: false,
    );
  }
}

const double businessCarImageAspect = 1.15;
