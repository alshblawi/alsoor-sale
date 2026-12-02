import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_field.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_failure.dart';

Future<void> confirmDeleteAccount(
  BuildContext context,
  AuthController auth,
) async {
  final password = await showDialog<String>(
    context: context,
    builder: (context) => const _DeleteAccountDialog(),
  );
  if (password == null || password.trim().isEmpty || !context.mounted) return;
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final progress = OverlayEntry(
    builder: (context) => const ColoredBox(
      color: Color(0x66000000),
      child: Center(
        child: CircularProgressIndicator(key: Key('delete-account-progress')),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(progress);
  void closeProgress() {
    // `mounted` stays false until the entry's widget is built. A deletion
    // that finishes in that gap must still leave the overlay, or the
    // spinner is inserted on the next frame and never goes away.
    try {
      progress.remove();
    } on AssertionError {
      // Already removed from the overlay.
    }
  }

  try {
    await auth.deleteAccount(password: password);
    closeProgress();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.accountDeleteSucceeded)),
    );
  } on AuthFailure catch (error) {
    closeProgress();
    final message = switch (error.message) {
      'owns_company' => l10n.accountDeleteOwnsCompany,
      'account_is_admin' => l10n.accountDeleteIsAdmin,
      'invalid_credentials' => l10n.authInvalidCredentials,
      _ => l10n.accountDeleteFailed,
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  } catch (_) {
    closeProgress();
    messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleteFailed)));
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  var _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final palette = context.palette;
    final notes = [
      l10n.accountDeleteNoteListings,
      l10n.accountDeleteNoteCompany,
      l10n.accountDeleteNoteMessages,
      l10n.accountDeleteNoteBlocked,
    ];
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.error.withValues(alpha: 0.12),
                      borderRadius: AppRadii.mdAll,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Icon(
                        Icons.person_remove_outlined,
                        color: palette.error,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.accountDeleteTitle,
                      textAlign: TextAlign.start,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.accountDeleteBody,
                textAlign: TextAlign.start,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final note in notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.textTertiary,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 4),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          note,
                          textAlign: TextAlign.start,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const Key('delete-account-password'),
                controller: _password,
                obscureText: _obscure,
                textAlign: TextAlign.start,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (value) => Navigator.of(context).pop(value),
                decoration:
                    appFieldDecoration(
                      context,
                      labelText: l10n.accountDeletePassword,
                    ).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        tooltip: _obscure
                            ? l10n.authShowPassword
                            : l10n.authHidePassword,
                      ),
                    ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        l10n.authCancel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: FilledButton(
                      key: const Key('delete-account-confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.error,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: () =>
                          Navigator.of(context).pop(_password.text),
                      child: Text(
                        l10n.accountDelete,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
