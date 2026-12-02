import 'package:flutter/material.dart';

import '../domain/car_business.dart';
import '../../profile/presentation/business_glass_button.dart';

String ownedBusinessesTitle(String languageCode) =>
    languageCode == 'en' ? 'My businesses' : 'إدارة أنشطتي';

/// Every business the signed-in person owns, each opened on its own.
class OwnedBusinessesSection extends StatelessWidget {
  const OwnedBusinessesSection({
    super.key,
    required this.businesses,
    required this.onOpen,
    this.loading = false,
    this.error = false,
    this.buttonKeyPrefix = 'owned-business',
  });

  final List<CarBusiness> businesses;
  final ValueChanged<CarBusiness> onOpen;
  final bool loading;
  final bool error;
  final String buttonKeyPrefix;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final english = language == 'en';
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(key: Key('owned-business-loading')),
      );
    }
    if (error) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          english
              ? 'Businesses could not be loaded.'
              : 'تعذر تحميل الأنشطة.',
          textAlign: TextAlign.center,
        ),
      );
    }
    if (businesses.isEmpty) return const SizedBox.shrink();
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            ownedBusinessesTitle(language),
            key: const Key('owned-businesses-title'),
            textAlign: TextAlign.center,
            style: titleStyle,
          ),
        ),
        for (final business in businesses)
          Column(
            key: Key('$buttonKeyPrefix-${business.id}'),
            children: [
              if (business.logoUrl != null && business.logoUrl!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      business.logoUrl!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              Text(
                business.publicName(language),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                business.kindLabel(language),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              BusinessGlassButton(
                label: business.managementTitle(language),
                onPressed: () => onOpen(business),
              ),
            ],
          ),
      ],
    );
  }
}
