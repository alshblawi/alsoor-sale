import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/data/supabase_account_repository.dart';
import '../../account/domain/account_failure.dart';
import '../../account/domain/account_models.dart';
import '../../account/presentation/account_messages.dart';
import 'auth_form.dart';

/// Collects the trade name, license, country, and a private document.
///
/// The company stays pending until an administrator approves it.
class CompanySetupScreen extends StatefulWidget {
  const CompanySetupScreen({super.key});

  @override
  State<CompanySetupScreen> createState() => _CompanySetupScreenState();
}

class _CompanySetupScreenState extends State<CompanySetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _license = TextEditingController();
  final _authority = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  DateTime? _expires;
  String? _countryId;
  String? _categoryId;
  Uint8List? _document;
  String? _documentName;
  List<CompanyCategoryChoice> _categories = const [];
  var _loading = true;
  var _busy = false;
  var _started = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _license.dispose();
    _authority.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final scope = AppScope.of(context);
      final countries = await scope.listingsRepository.fetchCountries();
      final account = scope.accountRepository;
      final categories = account is SupabaseAccountRepository
          ? await account.companyCategories()
          : const <CompanyCategoryChoice>[];
      if (!mounted) return;
      String? kuwaitId;
      for (final country in countries) {
        if (country.code.trim().toUpperCase() == 'KW') kuwaitId = country.id;
      }
      setState(() {
        _categories = categories;
        _countryId = kuwaitId;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _pickDocument() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    setState(() {
      _document = bytes;
      _documentName = image.name;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final countryId = _countryId;
    final expires = _expires;
    final l10n = context.l10n;
    if (countryId == null) {
      setState(() => _error = l10n.companyCountryRequired);
      return;
    }
    if (expires == null) {
      setState(() => _error = l10n.companyExpiry);
      return;
    }
    if (_document == null) {
      setState(() => _error = l10n.companyDocument);
      return;
    }
    final account = AppScope.of(context).accountRepository;
    if (account is! SupabaseAccountRepository) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await account.saveCompany(
        tradeName: _name.text,
        description: _description.text,
        countryId: countryId,
        categoryId: _categoryId,
        licenseNumber: _license.text,
        authority: _authority.text,
        expiresOn: expires,
        phone: _phone.text,
        email: _email.text,
        documentBytes: _document,
        documentName: _documentName,
        documentMime: _document == null
            ? null
            : (_documentName?.toLowerCase().endsWith('.png') == true
                  ? 'image/png'
                  : 'image/jpeg'),
      );
      if (!mounted) return;
      await AppScope.of(context).authController.refreshProfile();
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    return AuthPage(
      title: l10n.companySetupTitle,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.companyPending),
                  const SizedBox(height: AppSpacing.md),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(color: context.palette.error),
                    ),
                  AuthField(
                    fieldKey: const Key('company-name'),
                    controller: _name,
                    label: l10n.companyTradeName,
                    validator: (value) => (value ?? '').trim().length < 2
                        ? l10n.companyNameRequired
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthField(
                    fieldKey: const Key('company-description'),
                    controller: _description,
                    label: l10n.companyDescription,
                  ),
                  if (_categories.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      key: const Key('company-category'),
                      initialValue: _categoryId,
                      decoration: InputDecoration(
                        labelText: l10n.companyCategory,
                      ),
                      items: [
                        for (final category in _categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.label(language)),
                          ),
                      ],
                      onChanged: (value) => setState(() => _categoryId = value),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.companyLicensePublicNotice,
                    key: const Key('company-license-public'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AuthField(
                    fieldKey: const Key('company-license'),
                    controller: _license,
                    label: l10n.companyLicense,
                    validator: (value) {
                      final license = (value ?? '').trim();
                      final valid = license.isNotEmpty && license.length <= 60;
                      return valid ? null : l10n.companyLicenseRequired;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthField(
                    fieldKey: const Key('company-authority'),
                    controller: _authority,
                    label: l10n.companyAuthority,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? l10n.companyAuthority
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthField(
                    fieldKey: const Key('company-phone'),
                    controller: _phone,
                    label: l10n.companyPhone,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      final phone = (value ?? '').trim();
                      final valid = RegExp(
                        r'^\+[1-9][0-9]{6,14}$',
                      ).hasMatch(phone);
                      return valid ? null : l10n.companyPhoneInvalid;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AuthField(
                    fieldKey: const Key('company-email'),
                    controller: _email,
                    label: l10n.companyEmail,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final email = (value ?? '').trim();
                      final valid = RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(email);
                      return valid ? null : l10n.companyEmailInvalid;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    key: const Key('company-expiry'),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                        initialDate:
                            _expires ??
                            DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => _expires = picked);
                    },
                    child: Text(
                      _expires == null
                          ? l10n.companyExpiry
                          : '${l10n.companyExpiry}: ${_expires!.year}-${_expires!.month}-${_expires!.day}',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    key: const Key('company-document'),
                    onPressed: _pickDocument,
                    child: Text(
                      _documentName == null
                          ? l10n.companyDocument
                          : _documentName!,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AuthSubmitButton(
                    key: const Key('company-save'),
                    label: l10n.profileSave,
                    busy: _busy,
                    onPressed: _busy ? null : _save,
                  ),
                ],
              ),
            ),
    );
  }
}
