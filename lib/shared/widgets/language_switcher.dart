import 'package:flutter/material.dart';

import '../../core/di/app_scope.dart';
import '../../core/localization/l10n.dart';
import '../../core/theme/app_tokens.dart';

/// Segmented English / Arabic switch bound to the app's [LocaleController].
class LanguageSwitcher extends StatelessWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).localeController;
    final current = Localizations.localeOf(context).languageCode;
    final l10n = context.l10n;

    return SegmentedButton<String>(
      key: const Key('language-selector'),
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
        ButtonSegment(value: 'ar', label: Text(l10n.languageArabic)),
      ],
      selected: {current},
      onSelectionChanged: (selection) {
        final code = selection.first;
        controller.setLocale(Locale(code));
        AppScope.of(context).authController.syncPreferredLanguage(code);
      },
    );
  }
}

/// Compact app-bar action that opens a language picker sheet.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.changeLanguage,
      icon: const Icon(Icons.translate_rounded),
      onPressed: () => showLanguageSheet(context),
    );
  }
}

Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.changeLanguage,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            const LanguageSwitcher(),
          ],
        ),
      ),
    ),
  );
}
