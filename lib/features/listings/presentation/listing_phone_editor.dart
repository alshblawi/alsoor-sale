import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../domain/listing_failure.dart';
import '../domain/listing_input.dart';
import 'listing_phone_field.dart';

/// Owner-only replacement of the number published with one listing.
Future<void> showListingPhoneEditor(
  BuildContext context, {
  required String listingId,
  required String? currentPhone,
  required Future<void> Function() onSaved,
}) {
  final split = currentPhone == null ? null : GccPhone.split(currentPhone);
  return showDialog<void>(
    context: context,
    builder: (context) => _PhoneEditor(
      listingId: listingId,
      dialCode: split?.dial ?? '+965',
      national: split?.national ?? '',
      onSaved: onSaved,
    ),
  );
}

class _PhoneEditor extends StatefulWidget {
  const _PhoneEditor({
    required this.listingId,
    required this.dialCode,
    required this.national,
    required this.onSaved,
  });

  final String listingId;
  final String dialCode;
  final String national;
  final Future<void> Function() onSaved;

  @override
  State<_PhoneEditor> createState() => _PhoneEditorState();
}

class _PhoneEditorState extends State<_PhoneEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _national;
  late String _dialCode;
  var _consent = false;
  var _saving = false;
  ListingFailure? _failure;

  @override
  void initState() {
    super.initState();
    _national = TextEditingController(text: widget.national);
    _dialCode = widget.dialCode;
    _consent = widget.national.trim().isNotEmpty;
  }

  @override
  void dispose() {
    _national.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = GccPhone.e164(_dialCode, _national.text);
    if (phone == null) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await AppScope.of(context).listingsRepository.updateContact(
        listingId: widget.listingId,
        contactPhone: phone,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final saved = context.l10n.myAdsPhoneSaved;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(saved)));
      await widget.onSaved();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = ListingFailure.from(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.myAdsPhoneTitle),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListingPhoneField(
                dialCode: _dialCode,
                national: _national,
                consent: _consent,
                enabled: !_saving,
                onConsent: (value) => setState(() => _consent = value),
              ),
              if (_failure != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.listingFailureMessage(_failure!),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.listingClose),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? l10n.addAdPublishing : l10n.myAdsUpdatePhone),
        ),
      ],
    );
  }
}
