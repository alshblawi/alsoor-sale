import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/presentation/menu_page.dart';
import '../../account/presentation/whatsapp_contact.dart';
import '../domain/business_registration.dart';
import '../domain/car_business.dart';

class BusinessRegistrationScreen extends StatelessWidget {
  const BusinessRegistrationScreen({
    super.key,
    required this.kind,
    required this.signedIn,
    this.userNumber,
  });

  final CarBusinessKind kind;
  final bool signedIn;
  final String? userNumber;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final copy = BusinessRegistrationCopy.of(kind, language);
    final draft = businessRegistrationDraft(
      userNumber: signedIn ? userNumber : null,
      request: copy.whatsAppRequest,
    );
    return MenuPage(
      title: copy.title,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            copy.description,
            key: Key('business-registration-${kind.name}'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            copy.stepsTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var index = 0; index < copy.steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text('${index + 1}. ${copy.steps[index]}'),
            ),
          if (!signedIn) ...[
            const SizedBox(height: AppSpacing.md),
            Text(copy.signedOut, key: const Key('business-registration-signed-out')),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('business-registration-live-support'),
            onPressed: () => context.push(AppRoutes.liveSupport),
            child: Text(copy.liveSupport, textAlign: TextAlign.center),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            key: const Key('business-registration-whatsapp'),
            onPressed: () => AlsoorWhatsApp.openDraft(draft),
            child: Text(copy.whatsApp, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}
