// Published advertisements do not expire because of their age.
//
// The database stores 9999-12-31T00:00:00Z on active and reserved rows so the
// published iOS app, which hides a listing with no future timestamp, keeps
// showing them. A missing timestamp means the same thing.

bool listingExpiryIsPermanent(DateTime? expiresAt) {
  if (expiresAt == null) return true;
  return expiresAt.toUtc().year >= 9999;
}

/// Active while the listing is published. A stored date does not end it.
bool listingActiveAt({required DateTime? expiresAt, required DateTime now}) {
  if (listingExpiryIsPermanent(expiresAt)) return true;
  return now.toUtc().isBefore(expiresAt!.toUtc());
}
