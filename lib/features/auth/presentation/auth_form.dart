import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/fade_slide_in.dart';
import '../../../shared/widgets/language_switcher.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: AppBackButton(),
        actions: [LanguageButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: context.contentPadding.copyWith(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxxl + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: MaxWidthBox(
            maxWidth: 480,
            child: FadeSlideIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.label,
    this.validator,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.suffix,
    this.helperText,
    this.hintText,
    this.textCapitalization = TextCapitalization.none,
    this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffix;
  final String? helperText;
  final String? hintText;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onSubmitted;

  bool get _email => keyboardType == TextInputType.emailAddress;

  bool get _password =>
      obscureText ||
      autofillHints?.contains(AutofillHints.password) == true ||
      autofillHints?.contains(AutofillHints.newPassword) == true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final dark = theme.brightness == Brightness.dark;
    final fill = dark ? palette.surface : Colors.white;
    final border = dark ? palette.silver200 : const Color(0xFFE6E6E6);
    final placeholder = palette.textSecondary;

    OutlineInputBorder edge(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: AppRadii.mdAll,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.start,
          style: theme.textTheme.titleSmall?.copyWith(
            color: palette.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextFormField(
          key: fieldKey,
          controller: controller,
          validator: validator,
          obscureText: obscureText,
          keyboardType: _password
              ? TextInputType.visiblePassword
              : keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          textCapitalization: _email || _password
              ? TextCapitalization.none
              : textCapitalization,
          onFieldSubmitted: onSubmitted,
          autocorrect: !_email && !_password,
          enableSuggestions: !_email && !_password,
          smartDashesType: _email || _password
              ? SmartDashesType.disabled
              : SmartDashesType.enabled,
          smartQuotesType: _email || _password
              ? SmartQuotesType.disabled
              : SmartQuotesType.enabled,
          textDirection: _email ? TextDirection.ltr : null,
          textAlign: _email ? TextAlign.left : TextAlign.start,
          cursorColor: palette.accent,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: palette.textPrimary,
            height: 1.25,
          ),
          decoration: InputDecoration(
            hintText: hintText ?? (_email ? 'name@example.com' : null),
            helperText: helperText,
            helperMaxLines: 3,
            errorMaxLines: 3,
            filled: true,
            fillColor: fill,
            isDense: true,
            floatingLabelBehavior: FloatingLabelBehavior.never,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            hintStyle: theme.textTheme.bodyLarge?.copyWith(color: placeholder),
            helperStyle: theme.textTheme.bodySmall?.copyWith(
              color: palette.textSecondary,
              height: 1.35,
            ),
            errorStyle: theme.textTheme.bodySmall?.copyWith(
              color: palette.error,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
            suffixIcon: suffix,
            suffixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            border: edge(border),
            enabledBorder: edge(border),
            disabledBorder: edge(border),
            focusedBorder: edge(palette.accent, 2),
            errorBorder: edge(palette.error, 1.5),
            focusedErrorBorder: edge(palette.error, 2),
          ),
        ),
      ],
    );
  }
}

class AuthErrorText extends StatelessWidget {
  const AuthErrorText({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: context.palette.error,
          height: 1.4,
        ),
      ),
    );
  }
}

class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            )
          : Text(label),
    );
  }
}

class PasswordVisibilityButton extends StatelessWidget {
  const PasswordVisibilityButton({
    super.key,
    required this.visible,
    required this.onPressed,
  });

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return IconButton(
      tooltip: visible ? l10n.authHidePassword : l10n.authShowPassword,
      onPressed: onPressed,
      color: visible ? palette.accent : palette.textSecondary,
      icon: Icon(
        visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 22,
      ),
    );
  }
}
