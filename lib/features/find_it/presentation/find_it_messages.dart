import '../../../core/localization/l10n.dart';
import '../domain/find_it_models.dart';

extension FindItMessages on AppLocalizations {
  String findItFailureMessage(FindItFailure failure) {
    return switch (failure.kind) {
      FindItFailureKind.notConfigured => findItUnavailable,
      FindItFailureKind.notAuthenticated => findItSignInRequired,
      FindItFailureKind.invalidRequest => findItInvalidRequest,
      FindItFailureKind.invalidBudget => findItInvalidBudget,
      FindItFailureKind.invalidPrice => findItInvalidPrice,
      FindItFailureKind.invalidExpires => findItInvalidExpires,
      FindItFailureKind.invalidCategory => findItInvalidCategory,
      FindItFailureKind.invalidListing => findItInvalidListing,
      FindItFailureKind.closed => findItRequestClosed,
      FindItFailureKind.expired => findItRequestExpired,
      FindItFailureKind.notFound => findItNotFound,
      FindItFailureKind.notEligible => findItNotEligible,
      FindItFailureKind.ownRequest => findItOwnRequest,
      FindItFailureKind.offerPending => findItOfferPending,
      FindItFailureKind.imageLimit => findItImageLimit,
      FindItFailureKind.imageRejected => findItImageRejected,
      FindItFailureKind.rateLimited => findItRateLimited,
      FindItFailureKind.blocked => findItBlocked,
      FindItFailureKind.restricted => findItRestricted,
      FindItFailureKind.network => findItNetwork,
      FindItFailureKind.serverMissing => findItServerMissing,
      FindItFailureKind.unknown => findItUnknown,
    };
  }

  String findItRequestStatusLabel(BuyerRequestStatus status) {
    return switch (status) {
      BuyerRequestStatus.open => findItStatusOpen,
      BuyerRequestStatus.closed => findItStatusClosed,
      BuyerRequestStatus.expired => findItStatusExpired,
    };
  }

  String findItOfferStatusLabel(BuyerRequestOfferStatus status) {
    return switch (status) {
      BuyerRequestOfferStatus.pending => findItStatusPending,
      BuyerRequestOfferStatus.accepted => findItStatusAccepted,
      BuyerRequestOfferStatus.rejected => findItStatusRejected,
      BuyerRequestOfferStatus.withdrawn => findItStatusWithdrawn,
    };
  }

  String findItConditionLabel(String? condition) {
    return switch (condition) {
      'new' => findItConditionNew,
      'like_new' => findItConditionLikeNew,
      'used' => findItConditionUsed,
      'refurbished' => findItConditionRefurbished,
      'for_parts' => findItConditionForParts,
      'scrap' => findItConditionScrap,
      _ => findItConditionAny,
    };
  }

  String findItMoney(num value) => findItBudgetAmount(formatFindItKwd(value));
}
