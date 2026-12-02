import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../domain/legal_documents.dart';
import 'menu_page.dart';
import 'website_qr_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.menuAboutTitle,
      body: Column(
        children: [Expanded(child: _AboutBody(text: l10n.menuAboutBody))],
      ),
    );
  }
}

class _AboutBody extends StatelessWidget {
  const _AboutBody({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final year = DateTime.now().year;
    final blocks = [
      for (final block in text.split('\n\n'))
        if (block.trim().isNotEmpty) block.trim(),
    ];
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: context.contentPadding.copyWith(
        top: AppSpacing.lg,
        bottom: AppSpacing.xxxl,
      ),
      children: [
        MaxWidthBox(
          maxWidth: 680,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final block in blocks) ...[
                _AboutBlock(text: block, style: style),
                const SizedBox(height: AppSpacing.lg),
              ],
              SizedBox(
                width: double.infinity,
                child: Text(
                  arabic
                      ? '© $year السور | ALSOOR. جميع الحقوق محفوظة.'
                      : '© $year ALSOOR. All rights reserved.',
                  textAlign: TextAlign.center,
                  textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutBlock extends StatelessWidget {
  const _AboutBlock({required this.text, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final split = text.split('\n');
    final heading = split.length > 1 ? split.first.trim() : null;
    final body = split.length > 1 ? split.skip(1).join('\n').trim() : text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (heading != null) ...[
          Text(
            heading,
            textAlign: TextAlign.start,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              height: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(body, textAlign: TextAlign.start, style: style),
      ],
    );
  }
}

enum LegalDocument { terms, privacy }

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.document});

  final LegalDocument document;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final terms = document == LegalDocument.terms;
    return MenuPage(
      title: terms ? l10n.menuTerms : l10n.menuPrivacy,
      body: Directionality(
        textDirection: TextDirection.ltr,
        child: _Document(
          text: terms ? LegalDocuments.terms : LegalDocuments.privacy,
        ),
      ),
    );
  }
}

class WebQrScreen extends StatelessWidget {
  const WebQrScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(title: l10n.menuWebQr, body: const WebsiteQrCard());
  }
}

class _Document extends StatelessWidget {
  const _Document({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: context.contentPadding.copyWith(
        top: AppSpacing.lg,
        bottom: AppSpacing.xxxl,
      ),
      children: [
        MaxWidthBox(
          maxWidth: 680,
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}
