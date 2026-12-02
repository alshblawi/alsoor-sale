import '../../../core/localization/l10n.dart';
import '../domain/account_failure.dart';
import '../domain/account_models.dart';

String accountFailureMessage(AppLocalizations l10n, AccountFailure failure) {
  return switch (failure.kind) {
    AccountFailureKind.notConfigured => l10n.menuAccountNotConfigured,
    AccountFailureKind.notAuthenticated => l10n.menuAccountNotSignedIn,
    AccountFailureKind.invalid => l10n.menuAccountInvalid,
    AccountFailureKind.rateLimited => l10n.menuAccountRateLimited,
    AccountFailureKind.closed => l10n.menuAccountClosed,
    AccountFailureKind.notFound => l10n.menuAccountNotFound,
    AccountFailureKind.network => l10n.menuAccountNetwork,
    AccountFailureKind.unknown => l10n.menuAccountUnknown,
  };
}

String listingStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'draft' => l10n.menuStatusDraft,
    'active' => l10n.menuStatusActive,
    'reserved' => l10n.menuStatusReserved,
    'sold' => l10n.menuStatusSold,
    'expired' => l10n.menuStatusExpired,
    'suspended' => l10n.menuStatusSuspended,
    'removed' => l10n.menuStatusRemoved,
    _ => status,
  };
}

String supportCategoryLabel(AppLocalizations l10n, String category) {
  return switch (category) {
    'account' => l10n.supportCategoryAccount,
    'listing' => l10n.supportCategoryListing,
    'company' => l10n.supportCategoryCompany,
    'chat' => l10n.supportCategoryChat,
    'jobs' => l10n.supportCategoryJobs,
    'safety' => l10n.supportCategorySafety,
    'technical' => l10n.supportCategoryTechnical,
    'advertising' => l10n.supportCategoryAdvertising,
    _ => l10n.supportCategoryOther,
  };
}

String ticketStatusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'open' => l10n.menuSupportStatusOpen,
    'in_progress' => l10n.menuSupportStatusInProgress,
    'pending_user' => l10n.menuSupportStatusPending,
    'resolved' => l10n.menuSupportStatusResolved,
    'closed' => l10n.menuSupportStatusClosed,
    _ => status,
  };
}

String supportFieldMessage(AppLocalizations l10n, SupportFieldError error) {
  return switch (error) {
    SupportFieldError.subject => l10n.menuSupportSubjectInvalid,
    SupportFieldError.message => l10n.menuSupportMessageInvalid,
  };
}
