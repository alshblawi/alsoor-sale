import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../data/verification_repository.dart';

/// Consent, private document upload, and the applicant's request status.
class VerificationRequestScreen extends StatefulWidget {
  const VerificationRequestScreen({super.key, this.pickImage});

  /// Test seam. Production leaves this null and uses the gallery picker.
  static Future<Uint8List?> Function()? debugImagePicker;

  /// Test seam for the commercial-license file. Production uses the file picker.
  static Future<Uint8List?> Function()? debugLicensePicker;

  final Future<Uint8List?> Function()? pickImage;

  @override
  State<VerificationRequestScreen> createState() =>
      _VerificationRequestScreenState();
}

class _VerificationRequestScreenState extends State<VerificationRequestScreen> {
  VerificationRequestRecord? _request;
  Uint8List? _identity;
  Uint8List? _selfie;
  Uint8List? _licenseFile;
  String? _registeredLicense;
  var _consent = false;
  var _loading = true;
  var _busy = false;
  var _progress = 0.0;
  String? _error;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    try {
      final scope = AppScope.of(context);
      final repository = scope.verificationRepository;
      final company = scope.authController.profile?.accountType == 'company';
      final request = await repository.current();
      final license = company
          ? await repository.registeredLicenseNumber()
          : null;
      if (!mounted) return;
      setState(() {
        _request = request;
        _registeredLicense = license;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      final failure = error is AccountFailure
          ? error
          : AccountFailure.from(error);
      setState(() {
        _error = accountFailureMessage(context.l10n, failure);
        _loading = false;
      });
    }
  }

  bool get _needsUpload =>
      _request != null && _request!.status == 'pending' && !_request!.submitted;

  bool get _showStatus {
    final request = _request;
    if (request == null) return false;
    if (request.status == 'pending' && !request.submitted) return false;
    return true;
  }

  Future<void> _agree() async {
    final l10n = context.l10n;
    final account = AppScope.of(context).authController.account;
    if (account?.emailConfirmed != true) {
      setState(() => _error = l10n.verificationEmailRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await AppScope.of(
        context,
      ).verificationRepository.start(consent: true);
      if (!mounted) return;
      setState(() {
        _request = VerificationRequestRecord(
          id: id,
          status: 'pending',
          submitted: false,
        );
        _busy = false;
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final duplicate =
          error.message?.contains('duplicate_pending') == true ||
          error.code == '23505';
      setState(() {
        _busy = false;
        _error = duplicate
            ? l10n.verificationDuplicate
            : accountFailureMessage(l10n, error);
      });
      if (duplicate) await _load();
    }
  }

  bool get _company =>
      AppScope.of(context).authController.profile?.accountType == 'company';

  Future<Uint8List?> _pick() async {
    final override =
        widget.pickImage ?? VerificationRequestScreen.debugImagePicker;
    if (override != null) return override();
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  Future<Uint8List?> _captureSelfie() async {
    final override =
        widget.pickImage ?? VerificationRequestScreen.debugImagePicker;
    if (override != null) return override();
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (file == null) return null;
      return file.readAsBytes();
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.verificationCameraUnavailable);
      }
      return null;
    }
  }

  Future<Uint8List?> _pickLicense() async {
    final override = VerificationRequestScreen.debugLicensePicker;
    if (override != null) return override();
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'license',
          extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: [
            'application/pdf',
            'image/jpeg',
            'image/png',
            'image/webp',
          ],
        ),
      ],
    );
    if (file == null) return null;
    return file.readAsBytes();
  }

  Future<void> _choose(bool identity) async {
    final l10n = context.l10n;
    try {
      final bytes = identity ? await _pick() : await _captureSelfie();
      if (bytes == null || !mounted) return;
      if (bytes.length > verificationMaxBytes) {
        setState(() => _error = l10n.verificationFileSize);
        return;
      }
      if (verificationImageMime(bytes) == null) {
        setState(() => _error = l10n.verificationFileType);
        return;
      }
      setState(() {
        if (identity) {
          _identity = bytes;
        } else {
          _selfie = bytes;
        }
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.verificationUploadFailed);
    }
  }

  Future<void> _chooseLicense() async {
    final l10n = context.l10n;
    try {
      final bytes = await _pickLicense();
      if (bytes == null || !mounted) return;
      if (verificationDocumentMime(bytes) == null) {
        setState(() => _error = l10n.verificationFileType);
        return;
      }
      setState(() {
        _licenseFile = bytes;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.verificationUploadFailed);
    }
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final request = _request;
    final identity = _identity;
    final selfie = _selfie;
    final userId = AppScope.of(context).authController.account?.id;
    final license = _licenseFile;
    final licenseNumber = _registeredLicense;
    if (request == null ||
        identity == null ||
        selfie == null ||
        userId == null) {
      return;
    }
    if (_company && (license == null || licenseNumber == null)) return;
    final repository = AppScope.of(context).verificationRepository;
    setState(() {
      _busy = true;
      _progress = 0;
      _error = null;
    });
    try {
      final identityPath = await repository.upload(
        userId: userId,
        requestId: request.id,
        kind: 'identity',
        bytes: identity,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      final selfiePath = await repository.upload(
        userId: userId,
        requestId: request.id,
        kind: 'selfie',
        bytes: selfie,
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
      );
      String? licensePath;
      if (license != null) {
        licensePath = await repository.upload(
          userId: userId,
          requestId: request.id,
          kind: 'license',
          bytes: license,
          onProgress: (value) {
            if (mounted) setState(() => _progress = value);
          },
        );
      }
      await repository.complete(
        requestId: request.id,
        identityPath: identityPath,
        selfiePath: selfiePath,
        licensePath: licensePath,
        licenseNumber: licenseNumber,
      );
      if (!mounted) return;
      setState(() {
        _request = VerificationRequestRecord(
          id: request.id,
          status: 'pending',
          submitted: true,
          submittedAt: DateTime.now(),
        );
        _busy = false;
        _progress = 1;
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final code = '${error.code ?? ''} ${error.message ?? ''}';
      setState(() {
        _busy = false;
        _error = code.contains('verification_file_size')
            ? l10n.verificationFileSize
            : code.contains('verification_file_type') ||
                  code.contains('verification_file_rejected')
            ? l10n.verificationFileType
            : code.contains('license_mismatch')
            ? l10n.verificationLicenseMismatch
            : code.contains('company_license_required')
            ? l10n.verificationLicenseMissing
            : code.contains('duplicate_pending')
            ? l10n.verificationDuplicate
            : l10n.verificationUploadFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final verified =
        AppScope.of(context).authController.profile?.isVerified == true;
    return SignedInGate(
      title: l10n.verificationConsentTitle,
      message: l10n.accountVerificationAuth,
      icon: Icons.verified_user_outlined,
      returnPath: AppRoutes.verificationRequest,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : verified || (_showStatus && _request != null) || _needsUpload
          ? ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      _error!,
                      key: const Key('verification-error'),
                      style: TextStyle(color: context.palette.error),
                    ),
                  ),
                if (verified || (_showStatus && _request != null))
                  _Status(
                    request: _request,
                    verified: verified,
                    onResubmit: () => setState(() {
                      _request = null;
                      _consent = false;
                      _identity = null;
                      _selfie = null;
                      _licenseFile = null;
                      _error = null;
                    }),
                  )
                else if (_needsUpload)
                  _Upload(
                    identity: _identity,
                    selfie: _selfie,
                    licenseFile: _company ? _licenseFile : null,
                    licenseNumber: _company ? _registeredLicense : null,
                    company: _company,
                    failed: _error != null,
                    busy: _busy,
                    progress: _progress,
                    onIdentity: () => _choose(true),
                    onSelfie: () => _choose(false),
                    onLicense: _chooseLicense,
                    onSubmit:
                        _identity != null &&
                            _selfie != null &&
                            !_busy &&
                            (!_company ||
                                (_licenseFile != null &&
                                    (_registeredLicense?.isNotEmpty ?? false)))
                        ? _submit
                        : null,
                  )
                else
                  const SizedBox.shrink(),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.md,
                      AppSpacing.md,
                      0,
                    ),
                    child: Text(
                      _error!,
                      key: const Key('verification-error'),
                      style: TextStyle(color: context.palette.error),
                    ),
                  ),
                Expanded(
                  child: _Consent(
                    checked: _consent,
                    busy: _busy,
                    onChanged: (value) => setState(() => _consent = value),
                    onContinue: _consent && !_busy ? _agree : null,
                  ),
                ),
              ],
            ),
    );
  }
}

class _Consent extends StatelessWidget {
  const _Consent({
    required this.checked,
    required this.busy,
    required this.onChanged,
    required this.onContinue,
  });

  final bool checked;
  final bool busy;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final conditions = [
      l10n.verificationConditionEmail,
      l10n.verificationConditionOwner,
      l10n.verificationConditionDocument,
      l10n.verificationConditionSelfie,
      l10n.verificationConditionMatch,
      l10n.verificationConditionAccount,
      l10n.verificationConditionFalse,
      l10n.verificationConditionMeaning,
      l10n.verificationConditionMore,
      l10n.verificationConditionRevoke,
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            children: [
              for (var index = 0; index < conditions.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text('${index + 1}. ${conditions[index]}'),
                ),
              Text(
                l10n.verificationPrivacyTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.verificationPrivacyBody),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md + bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ConsentToggle(
                checked: checked,
                busy: busy,
                onChanged: onChanged,
              ),
              FilledButton(
                key: const Key('verification-continue'),
                onPressed: onContinue,
                child: Text(l10n.verificationAgree),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConsentToggle extends StatelessWidget {
  const _ConsentToggle({
    required this.checked,
    required this.busy,
    required this.onChanged,
  });

  final bool checked;
  final bool busy;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.verificationConsentOn,
              textAlign: TextAlign.start,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Switch(
            key: const Key('verification-consent'),
            value: checked,
            onChanged: busy ? null : onChanged,
          ),
        ],
      ),
    );
  }
}

class _Upload extends StatelessWidget {
  const _Upload({
    required this.identity,
    required this.selfie,
    required this.licenseFile,
    required this.licenseNumber,
    required this.company,
    required this.failed,
    required this.busy,
    required this.progress,
    required this.onIdentity,
    required this.onSelfie,
    required this.onLicense,
    required this.onSubmit,
  });

  final Uint8List? identity;
  final Uint8List? selfie;
  final Uint8List? licenseFile;
  final String? licenseNumber;
  final bool company;
  final bool failed;
  final bool busy;
  final double progress;
  final VoidCallback onIdentity;
  final VoidCallback onSelfie;
  final VoidCallback onLicense;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.verificationUploadTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        _PhotoSlot(
          label: l10n.verificationIdentityLabel,
          bytes: identity,
          buttonKey: const Key('verification-identity'),
          onPressed: busy ? null : onIdentity,
        ),
        const SizedBox(height: AppSpacing.md),
        _PhotoSlot(
          label: l10n.verificationSelfieLabel,
          bytes: selfie,
          buttonKey: const Key('verification-selfie'),
          onPressed: busy ? null : onSelfie,
        ),
        if (company) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.companyLicense,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            licenseNumber ?? l10n.verificationLicenseMissing,
            key: const Key('verification-license-number'),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.companyLicensePublicNotice),
          const SizedBox(height: AppSpacing.sm),
          _PhotoSlot(
            label: l10n.verificationLicenseLabel,
            bytes: _isPdf(licenseFile) ? null : licenseFile,
            fileLabel: _isPdf(licenseFile) ? 'PDF' : null,
            document: true,
            buttonKey: const Key('verification-license'),
            onPressed: busy ? null : onLicense,
          ),
        ],
        if (busy) ...[
          const SizedBox(height: AppSpacing.md),
          LinearProgressIndicator(
            key: const Key('verification-progress'),
            value: progress == 0 ? null : progress,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          key: const Key('verification-submit'),
          onPressed: onSubmit,
          child: Text(
            failed ? l10n.verificationRetry : l10n.verificationSubmit,
          ),
        ),
      ],
    );
  }
}

bool _isPdf(Uint8List? bytes) {
  if (bytes == null || bytes.length < 5) return false;
  return bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46 &&
      bytes[4] == 0x2D;
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.label,
    required this.bytes,
    required this.buttonKey,
    required this.onPressed,
    this.fileLabel,
    this.document = false,
  });

  final String label;
  final Uint8List? bytes;
  final String? fileLabel;
  final bool document;
  final Key buttonKey;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        if (fileLabel != null)
          Text(fileLabel!, key: const Key('verification-license-file'))
        else if (bytes != null)
          ClipRRect(
            borderRadius: AppRadii.mdAll,
            child: Image.memory(bytes!, height: 180, fit: BoxFit.cover),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: buttonKey,
            onPressed: onPressed,
            child: Text(
              bytes == null && fileLabel == null
                  ? (document
                        ? l10n.verificationChooseFile
                        : l10n.verificationChoosePhoto)
                  : l10n.verificationReplace,
            ),
          ),
        ),
      ],
    );
  }
}

class _VerificationReceivedCard extends StatelessWidget {
  const _VerificationReceivedCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 40,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  context.l10n.verificationReceived,
                  key: const Key('verification-status'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({
    required this.request,
    required this.verified,
    required this.onResubmit,
  });

  final VerificationRequestRecord? request;
  final bool verified;
  final VoidCallback onResubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = request?.status;
    final reviewing =
        !verified &&
        request?.closure != 'expired' &&
        status != 'rejected' &&
        status != 'resubmission_required' &&
        status != 'approved';
    if (reviewing) {
      return const _VerificationReceivedCard();
    }
    final title = verified
        ? l10n.verificationStatusVerified
        : request?.closure == 'expired'
        ? l10n.verificationStatusExpired
        : switch (status) {
            'rejected' => l10n.verificationStatusRejected,
            'resubmission_required' => l10n.verificationStatusResubmit,
            'approved' => l10n.verificationStatusRevoked,
            _ => l10n.verificationStatusReview,
          };
    final canResubmit =
        !verified &&
        (status == 'rejected' ||
            status == 'resubmission_required' ||
            status == 'approved');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          key: const Key('verification-status'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (!verified && (request?.reason?.isNotEmpty ?? false)) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(request!.reason!, key: const Key('verification-reason')),
        ],
        if (canResubmit) ...[
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('verification-resubmit'),
            onPressed: onResubmit,
            child: Text(l10n.verificationResubmit),
          ),
        ],
      ],
    );
  }
}
