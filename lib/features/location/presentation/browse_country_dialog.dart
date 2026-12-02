import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../listings/domain/listing_models.dart';
import '../application/country_detection.dart';

/// Manual GCC country choice. The system location dialog is separate.
class BrowseCountryDialog extends StatelessWidget {
  const BrowseCountryDialog({
    super.key,
    required this.countries,
    required this.prompt,
    this.onOpenSettings,
  });

  final List<ListingCountry> countries;
  final BrowseCountryPrompt prompt;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final message = switch (prompt) {
      BrowseCountryPrompt.outsideGcc => l10n.browseCountryOutside,
      BrowseCountryPrompt.permissionOff => l10n.browseCountryPermission,
      BrowseCountryPrompt.unavailable => l10n.browseCountryMessage,
    };
    return AlertDialog(
      key: const Key('browse-country-dialog'),
      scrollable: true,
      title: Text(l10n.browseCountryTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          if (onOpenSettings != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('browse-country-settings'),
                onPressed: onOpenSettings,
                child: Text(l10n.browseCountryOpenSettings),
              ),
            ),
          ],
          for (final country in countries)
            ListTile(
              key: Key('browse-country-${country.code}'),
              title: Text(country.labelFor(language)),
              onTap: () => Navigator.of(context).pop(country),
            ),
        ],
      ),
    );
  }
}

/// Required GCC choice for an account that does not have a country yet.
class AccountCountryDialog extends StatelessWidget {
  const AccountCountryDialog({super.key, required this.countries});

  final List<ListingCountry> countries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    return AlertDialog(
      key: const Key('account-country-dialog'),
      scrollable: true,
      title: Text(l10n.browseCountryTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.accountCountryMessage),
          for (final country in countries)
            ListTile(
              key: Key('account-country-${country.code}'),
              title: Text(country.labelFor(language)),
              onTap: () => Navigator.of(context).pop(country),
            ),
        ],
      ),
    );
  }
}
