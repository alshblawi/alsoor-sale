import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_field.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../domain/listing_input.dart';

/// National number and the consent required before publishing.
///
/// The dial code stays with the listing. New listings use +965, and an
/// existing number keeps the code it was saved with. There is no dial menu.
class ListingPhoneField extends StatelessWidget {
  const ListingPhoneField({
    super.key,
    required this.dialCode,
    required this.national,
    required this.consent,
    required this.onConsent,
    this.enabled = true,
  });

  final String dialCode;
  final TextEditingController national;
  final bool consent;
  final ValueChanged<bool> onConsent;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppFieldCaption(label: l10n.addAdPhoneHint, requiredField: false),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          key: const Key('phone-field'),
          controller: national,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            const EnglishDigitFormatter(),
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: appFieldDecoration(context).copyWith(counterText: ''),
          maxLength: GccPhone.lengths[dialCode] ?? 9,
          validator: (value) {
            final issue = GccPhone.phoneFormIssue(
              dialCode: dialCode,
              national: value ?? '',
              consent: true,
            );
            return issue == null ? null : l10n.listingFieldMessage(issue);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        FormField<bool>(
          key: const Key('phone-consent'),
          initialValue: consent,
          validator: (value) {
            final issue = GccPhone.phoneFormIssue(
              dialCode: dialCode,
              national: national.text,
              consent: value ?? false,
            );
            if (issue == ListingFieldIssue.phoneConsent) {
              return l10n.listingFieldMessage(ListingFieldIssue.phoneConsent);
            }
            return null;
          },
          builder: (field) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? context.palette.silver50
                        : const Color(0xFFF3F6FB),
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(color: context.palette.silver200),
                  ),
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    value: consent,
                    onChanged: enabled
                        ? (value) {
                            onConsent(value);
                            field.didChange(value);
                          }
                        : null,
                    title: Text(
                      l10n.addAdPhoneConsent,
                      textAlign: TextAlign.start,
                    ),
                  ),
                ),
                if (field.errorText != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.sm,
                    ),
                    child: Text(
                      field.errorText!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
