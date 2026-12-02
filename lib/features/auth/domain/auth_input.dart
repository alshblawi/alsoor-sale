/// Client-side checks for registration passwords and profile names.
///
/// A password may be letters, numbers, or both. Supabase Auth rejects
/// passwords shorter than 6 characters. Existing passwords are not rewritten.
enum AuthInputIssue {
  nameRequired,
  nameTooLong,
  emailRequired,
  emailInvalid,
  passwordRequired,
  passwordTooShort,
  passwordComplexity,
  passwordMismatch,
}

abstract final class AuthInput {
  static const int minimumPasswordLength = 6;
  static const int maxNameLength = 80;

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static AuthInputIssue? fullName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return AuthInputIssue.nameRequired;
    if (trimmed.runes.length > maxNameLength) {
      return AuthInputIssue.nameTooLong;
    }
    return null;
  }

  static AuthInputIssue? email(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return AuthInputIssue.emailRequired;
    if (!_email.hasMatch(trimmed)) return AuthInputIssue.emailInvalid;
    return null;
  }

  /// Empty check only. Sign-in does not re-apply the registration rule, so
  /// an existing password can still be used.
  static AuthInputIssue? signInPassword(String value) {
    if (value.isEmpty) return AuthInputIssue.passwordRequired;
    return null;
  }

  /// Letters, numbers, or both. No character-type or exact-length rule.
  static AuthInputIssue? newPassword(String value) {
    if (value.isEmpty) return AuthInputIssue.passwordRequired;
    if (value.length < minimumPasswordLength) {
      return AuthInputIssue.passwordTooShort;
    }
    return null;
  }

  static AuthInputIssue? confirmPassword(String password, String confirm) {
    if (confirm.isEmpty || password != confirm) {
      return AuthInputIssue.passwordMismatch;
    }
    return null;
  }
}
