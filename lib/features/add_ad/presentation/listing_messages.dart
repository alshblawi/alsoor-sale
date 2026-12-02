import '../../../core/localization/l10n.dart';
import '../../listings/domain/listing_failure.dart';
import '../../listings/domain/listing_input.dart';
import 'required_fields.dart';

extension ListingFieldMessage on AppLocalizations {
  String listingFieldMessage(ListingFieldIssue issue) {
    return switch (issue) {
      ListingFieldIssue.categoryRequired => addAdCategoryRequired,
      ListingFieldIssue.titleInvalid => addAdTitleInvalid,
      ListingFieldIssue.descriptionInvalid => addAdDescriptionInvalid,
      ListingFieldIssue.priceInvalid => addAdPriceInvalid,
      ListingFieldIssue.countryRequired => fieldHighlight,
      ListingFieldIssue.locationRequired => fieldHighlight,
      ListingFieldIssue.imageRequired => addAdImageRequired,
      ListingFieldIssue.imageTooLarge => addAdImageTooLarge,
      ListingFieldIssue.imageType => addAdImageType,
      ListingFieldIssue.imageUnavailable => addAdPhotoUnavailable,
      ListingFieldIssue.tooManyPhotos => addAdTooManyPhotos,
      ListingFieldIssue.videoTooLarge => addAdVideoTooLarge,
      ListingFieldIssue.videoType => addAdVideoType,
      ListingFieldIssue.videoTooLong => addAdVideoTooLong,
      ListingFieldIssue.videoUnavailable => addAdVideoUnavailable,
      ListingFieldIssue.permissionDenied => addAdPermissionDenied,
      ListingFieldIssue.attributeRequired => fieldHighlight,
      ListingFieldIssue.attributeInvalid => addAdAttributeInvalid,
      ListingFieldIssue.phoneInvalid => addAdPhoneInvalid,
      ListingFieldIssue.phoneConsent => addAdPhoneConsentError,
      ListingFieldIssue.originMismatch => addAdOriginMismatch,
    };
  }
}

extension ListingFailureMessage on AppLocalizations {
  String listingFailureMessage(ListingFailure failure) {
    return switch (failure.kind) {
      ListingFailureKind.notConfigured => addAdNotConfigured,
      ListingFailureKind.notAuthenticated => addAdNotSignedIn,
      ListingFailureKind.duplicate => addAdDuplicate,
      ListingFailureKind.limitReached => addAdLimit,
      ListingFailureKind.locationMismatch => addAdLocationMismatch,
      ListingFailureKind.categoryUnavailable => addAdCategoryUnavailable,
      ListingFailureKind.missingAttribute => addAdMissingAttribute,
      ListingFailureKind.rateLimited => addAdRateLimited,
      ListingFailureKind.accountRestricted => addAdRestricted,
      ListingFailureKind.network => addAdNetwork,
      ListingFailureKind.imageRejected => addAdImageRejected,
      ListingFailureKind.mediaRejected => addAdMediaRejected,
      ListingFailureKind.contactRequired => addAdContactRequired,
      ListingFailureKind.coreLocked => addAdCoreLocked,
      ListingFailureKind.notRenewable => myAdsNotRenewable,
      ListingFailureKind.invalidMedia => myAdsMediaInvalid,
      ListingFailureKind.unknown => addAdFailed,
    };
  }
}
