import '../../../core/localization/l10n.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_input.dart';

extension AuthInputMessage on AppLocalizations {
  String authInputMessage(AuthInputIssue issue) {
    return switch (issue) {
      AuthInputIssue.nameRequired => authNameRequired,
      AuthInputIssue.nameTooLong => authNameTooLong,
      AuthInputIssue.emailRequired => authEmailRequired,
      AuthInputIssue.emailInvalid => authEmailInvalid,
      AuthInputIssue.passwordRequired => authPasswordRequired,
      AuthInputIssue.passwordTooShort => authPasswordTooShort,
      AuthInputIssue.passwordComplexity => authPasswordComplexity,
      AuthInputIssue.passwordMismatch => authPasswordMismatch,
    };
  }
}

extension AuthFailureMessage on AppLocalizations {
  String authFailureMessage(AuthFailure failure) {
    return switch (failure.kind) {
      AuthFailureKind.notConfigured => authNotConfigured,
      AuthFailureKind.invalidCredentials => authInvalidCredentials,
      AuthFailureKind.emailNotConfirmed => authEmailNotConfirmed,
      AuthFailureKind.emailAlreadyInUse => authEmailInUse,
      AuthFailureKind.weakPassword => authWeakPassword,
      AuthFailureKind.rateLimited => authRateLimited,
      AuthFailureKind.network => authNetwork,
      AuthFailureKind.sessionMissing => authSessionExpired,
      AuthFailureKind.samePassword => authSamePassword,
      AuthFailureKind.linkExpired => authLinkExpired,
      AuthFailureKind.otpInvalid => authOtpInvalid,
      AuthFailureKind.otpExpired => authOtpExpired,
      AuthFailureKind.otpUsed => authOtpUsed,
      AuthFailureKind.sameDeviceRequired => authSameDevice,
      AuthFailureKind.signupDisabled => authSignupDisabled,
      AuthFailureKind.accountRestricted => authAccountRestrictedMessage,
      AuthFailureKind.profileUnavailable => authProfileUnavailable,
      AuthFailureKind.legalConsentRequired => authLegalConsentRequired,
      AuthFailureKind.unknown => authGenericError,
    };
  }
}
