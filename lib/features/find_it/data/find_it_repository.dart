import 'dart:async';

import '../domain/find_it_models.dart';

/// Buyer requests and the offers sellers attach to them.
///
/// Writes go through the Find It For Me RPCs. Reads of images and category
/// names use the authenticated select grants.
abstract interface class FindItRepository {
  Future<BuyerRequest> createRequest(BuyerRequestDraft draft);

  Future<List<BuyerRequest>> listMyRequests({
    BuyerRequestStatus? status,
    int limit = 20,
    int offset = 0,
  });

  Future<BuyerRequest> getRequest(String requestId);

  Future<List<BuyerRequest>> listMatchingRequests({
    int limit = 20,
    int offset = 0,
  });

  Future<BuyerRequest> updateRequest(BuyerRequestUpdate update);

  Future<BuyerRequest> closeRequest(String requestId);

  Future<BuyerRequestOffer> createOffer(BuyerOfferDraft draft);

  Future<List<BuyerRequestOffer>> listOffers(String requestId);

  Future<BuyerRequestOffer> acceptOffer(String offerId);

  Future<BuyerRequestOffer> rejectOffer(String offerId);

  Future<BuyerRequestOffer> withdrawOffer(String offerId);

  Future<FindItImage> addRequestImage({
    required String requestId,
    required FindItImageUpload image,
    int sortOrder = 0,
  });

  Future<void> removeRequestImage(String imageId);

  Future<FindItImage> addOfferImage({
    required String offerId,
    required FindItImageUpload image,
    int sortOrder = 0,
  });

  Future<void> removeOfferImage(String imageId);

  /// Emits when a request or offer changes. Callers reload through the RPCs.
  Stream<void> watchChanges();
}

class UnavailableFindItRepository implements FindItRepository {
  const UnavailableFindItRepository();

  @override
  Future<BuyerRequest> createRequest(BuyerRequestDraft draft) => _refuse();

  @override
  Future<List<BuyerRequest>> listMyRequests({
    BuyerRequestStatus? status,
    int limit = 20,
    int offset = 0,
  }) => _refuse();

  @override
  Future<BuyerRequest> getRequest(String requestId) => _refuse();

  @override
  Future<List<BuyerRequest>> listMatchingRequests({
    int limit = 20,
    int offset = 0,
  }) => _refuse();

  @override
  Future<BuyerRequest> updateRequest(BuyerRequestUpdate update) => _refuse();

  @override
  Future<BuyerRequest> closeRequest(String requestId) => _refuse();

  @override
  Future<BuyerRequestOffer> createOffer(BuyerOfferDraft draft) => _refuse();

  @override
  Future<List<BuyerRequestOffer>> listOffers(String requestId) => _refuse();

  @override
  Future<BuyerRequestOffer> acceptOffer(String offerId) => _refuse();

  @override
  Future<BuyerRequestOffer> rejectOffer(String offerId) => _refuse();

  @override
  Future<BuyerRequestOffer> withdrawOffer(String offerId) => _refuse();

  @override
  Future<FindItImage> addRequestImage({
    required String requestId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) => _refuse();

  @override
  Future<void> removeRequestImage(String imageId) => _refuse();

  @override
  Future<FindItImage> addOfferImage({
    required String offerId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) => _refuse();

  @override
  Future<void> removeOfferImage(String imageId) => _refuse();

  @override
  Stream<void> watchChanges() => const Stream.empty();

  Future<T> _refuse<T>() async {
    throw const FindItFailure(FindItFailureKind.notConfigured);
  }
}
