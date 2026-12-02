import 'package:supabase_flutter/supabase_flutter.dart';

enum ListingFailureKind {
  notConfigured,
  notAuthenticated,
  duplicate,
  limitReached,
  locationMismatch,
  categoryUnavailable,
  missingAttribute,
  rateLimited,
  accountRestricted,
  network,
  imageRejected,
  mediaRejected,
  contactRequired,
  coreLocked,
  notRenewable,
  invalidMedia,
  unknown,
}

class ListingFailure implements Exception {
  const ListingFailure(this.kind, {this.code, this.message});

  final ListingFailureKind kind;
  final String? code;
  final String? message;

  factory ListingFailure.from(Object error) {
    if (error is ListingFailure) return error;
    if (error is PostgrestException) return _fromPostgrest(error);
    if (error is StorageException) return _fromStorage(error);
    if (error is AuthException) {
      return ListingFailure(
        ListingFailureKind.notAuthenticated,
        code: error.code,
        message: error.message,
      );
    }
    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Failed host lookup') ||
        text.contains('NetworkException')) {
      return ListingFailure(ListingFailureKind.network, message: text);
    }
    return ListingFailure(ListingFailureKind.unknown, message: text);
  }

  static ListingFailure _fromPostgrest(PostgrestException error) {
    final blob = '${error.code} ${error.message} ${error.details} ${error.hint}'
        .toLowerCase();
    final kind = _kindFor(blob);
    return ListingFailure(kind, code: error.code, message: error.message);
  }

  static ListingFailure _fromStorage(StorageException error) {
    final blob = '${error.statusCode} ${error.message} ${error.error}'
        .toLowerCase();
    final rejected =
        blob.contains('413') ||
        blob.contains('payload') ||
        blob.contains('mime') ||
        blob.contains('file size') ||
        blob.contains('invalid');
    if (!rejected) {
      return ListingFailure(
        ListingFailureKind.unknown,
        code: error.statusCode,
        message: error.message,
      );
    }
    final video =
        blob.contains('video') ||
        blob.contains('mp4') ||
        blob.contains('quicktime');
    final kind = video
        ? ListingFailureKind.mediaRejected
        : ListingFailureKind.imageRejected;
    return ListingFailure(kind, code: error.statusCode, message: error.message);
  }

  static ListingFailureKind _kindFor(String blob) {
    if (blob.contains('duplicate_listing')) return ListingFailureKind.duplicate;
    if (blob.contains('active_listing_limit_reached')) {
      return ListingFailureKind.limitReached;
    }
    if (blob.contains('city_not_in_country') ||
        blob.contains('district_not_in_city')) {
      return ListingFailureKind.locationMismatch;
    }
    if (blob.contains('category_not_available')) {
      return ListingFailureKind.categoryUnavailable;
    }
    if (blob.contains('missing_required_attribute') ||
        blob.contains('invalid_attributes')) {
      return ListingFailureKind.missingAttribute;
    }
    if (blob.contains('video_too_long')) {
      return ListingFailureKind.invalidMedia;
    }
    if (blob.contains('listing_image_limit_reached') ||
        blob.contains('listing_video_limit_reached') ||
        blob.contains('storage_object_missing')) {
      return ListingFailureKind.mediaRejected;
    }
    if (blob.contains('rate_limit_exceeded')) {
      return ListingFailureKind.rateLimited;
    }
    if (blob.contains('account_restricted')) {
      return ListingFailureKind.accountRestricted;
    }
    if (blob.contains('listing_contact_required') ||
        blob.contains('listings_contact_phone')) {
      return ListingFailureKind.contactRequired;
    }
    if (blob.contains('listing_core_fields_locked')) {
      return ListingFailureKind.coreLocked;
    }
    if (blob.contains('listing_not_renewable') ||
        blob.contains('renewal_not_yet_available') ||
        blob.contains('listing_expired')) {
      return ListingFailureKind.notRenewable;
    }
    if (blob.contains('invalid_media_order') ||
        blob.contains('listing_locked')) {
      return ListingFailureKind.invalidMedia;
    }
    if (blob.contains('socketexception') || blob.contains('failed host')) {
      return ListingFailureKind.network;
    }
    return ListingFailureKind.unknown;
  }

  @override
  String toString() => 'ListingFailure($kind, code: $code)';
}
