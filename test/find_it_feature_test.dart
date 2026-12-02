import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foursale_pro/features/auth/domain/auth_models.dart';
import 'package:foursale_pro/features/find_it/data/find_it_repository.dart';
import 'package:foursale_pro/features/find_it/data/supabase_find_it_repository.dart';
import 'package:foursale_pro/features/find_it/domain/find_it_models.dart';
import 'package:foursale_pro/routing/app_routes.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/pump_app.dart';
import 'helpers/scripted_auth_repository.dart';

void main() {
  test('buyer requests and offers parse server rows and KWD amounts', () {
    final request = BuyerRequest.fromMap({
      'id': 'req-1',
      'request_number': '42',
      'buyer_id': 'user-1',
      'title': 'Need a phone',
      'description': 'Any recent phone',
      'category_id': 'cat-1',
      'subcategory_id': 'sub-1',
      'max_budget_kwd': '90.5',
      'condition': 'used',
      'status': 'open',
      'expires_at': '2027-01-02T00:00:00Z',
      'closed_at': null,
      'created_at': '2026-11-01T00:00:00Z',
      'updated_at': '2026-11-01T00:00:00Z',
      'client_request_id': 'client-1',
    });
    final offer = BuyerRequestOffer.fromMap({
      'id': 'offer-1',
      'request_id': 'req-1',
      'seller_id': 'seller-1',
      'listing_id': 'listing-1',
      'price_kwd': 12.5,
      'title': 'iPhone 14',
      'description': 'Battery 96 percent',
      'message': 'Available today',
      'status': 'pending',
      'created_at': '2026-11-02T00:00:00Z',
      'updated_at': '2026-11-02T00:00:00Z',
    });
    final image = FindItImage.fromMap({
      'id': 'img-1',
      'request_id': 'req-1',
      'storage_path': '11111111-1111-4111-8111-111111111111/photo.jpg',
      'sort_order': '1',
    });

    expect(request.requestNumber, 42);
    expect(request.status, BuyerRequestStatus.open);
    expect(request.isOpen, isTrue);
    expect(request.budgetLabel, '90.500');
    expect(formatFindItKwd(12), '12');
    expect(formatFindItKwd(450.250), '450.250');
    expect(formatFindItKwd(1200), '1,200');
    expect(offer.priceLabel, '12.500');
    expect(offer.isPending, isTrue);
    expect(offer.status, BuyerRequestOfferStatus.pending);
    expect(image.sortOrder, 1);
    expect(
      BuyerRequest.fromMap({
        ...{
          'id': 'req-2',
          'request_number': 2,
          'buyer_id': 'user-1',
          'title': 'Closed',
          'description': 'Done',
          'category_id': 'cat-1',
          'status': 'closed',
          'expires_at': '2027-01-02T00:00:00Z',
          'created_at': '2026-11-01T00:00:00Z',
          'updated_at': '2026-11-01T00:00:00Z',
        },
      }).isOpen,
      isFalse,
    );
  });

  test('image paths start with the user id and RPC rows unwrap', () {
    const owner = '11111111-1111-4111-8111-111111111111';
    final path = buyerRequestStoragePath(
      ownerId: owner.toUpperCase(),
      mimeType: 'image/png',
      objectId: '22222222-2222-4222-8222-222222222222',
    );
    expect(path, '$owner/22222222-2222-4222-8222-222222222222.png');
    expect(
      () =>
          buyerRequestStoragePath(ownerId: 'not-a-user', mimeType: 'image/png'),
      throwsA(
        isA<FindItFailure>().having(
          (failure) => failure.kind,
          'kind',
          FindItFailureKind.imageRejected,
        ),
      ),
    );
    expect(findItRpcRows(null), isEmpty);
    expect(
      findItRpcRows([
        {'id': 'a'},
      ]).single['id'],
      'a',
    );
    expect(findItRpcRows({'id': 'b'}).single['id'], 'b');
  });

  test('repository errors keep the server reason', () {
    expect(
      findItFailureFrom(
        const PostgrestException(message: 'seller_not_eligible', code: '42501'),
      ).kind,
      FindItFailureKind.notEligible,
    );
    expect(
      findItFailureFrom(
        const PostgrestException(message: 'invalid_budget', code: '23514'),
      ).kind,
      FindItFailureKind.invalidBudget,
    );
    expect(
      findItFailureFrom(
        const PostgrestException(
          message: 'buyer_request_not_found',
          code: 'PT404',
        ),
      ).kind,
      FindItFailureKind.notFound,
    );
    expect(
      findItFailureFrom(
        const PostgrestException(
          message:
              'Could not find the function public.list_my_buyer_requests(p_limit, p_offset) in the schema cache',
          code: 'PGRST202',
        ),
      ).kind,
      FindItFailureKind.serverMissing,
    );
  });

  test('an unconfigured client refuses every Find It call', () async {
    const repository = UnavailableFindItRepository();
    expect(
      repository.listMyRequests(),
      throwsA(
        isA<FindItFailure>().having(
          (failure) => failure.kind,
          'kind',
          FindItFailureKind.notConfigured,
        ),
      ),
    );
    expect(repository.getRequest('req-1'), throwsA(isA<FindItFailure>()));
    expect(
      repository.createOffer(
        BuyerOfferDraft(requestId: 'req-1', priceKwd: 1, title: 'Phone'),
      ),
      throwsA(isA<FindItFailure>()),
    );
  });

  test('notifications and sign-in return open the request', () {
    expect(
      AppRoutes.noticePath(entityType: 'buyer_request', entityId: 'req-1'),
      '/find-it/request/req-1',
    );
    expect(
      AppRoutes.noticePath(entityType: 'delivery_request', entityId: 'req-1'),
      isNull,
    );
    expect(
      AppRoutes.authReturnPath(Uri.parse('/auth/sign-in?next=/delivery/mine')),
      isNull,
    );
    expect(
      AppRoutes.noticePath(entityType: 'listing', entityId: 'ad-1'),
      '/listing/ad-1',
    );
    expect(
      AppRoutes.authReturnPath(
        Uri.parse('/auth/sign-in?next=/find-it/request/req-1/offer'),
      ),
      '/find-it/request/req-1/offer',
    );
    expect(
      AppRoutes.authReturnPath(
        Uri.parse('/auth/sign-in?next=/find-it/request/req-1/nope'),
      ),
      isNull,
    );
  });

  testWidgets('my requests and matching requests render real rows', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final repository = _FakeFindItRepository(
      mine: [_request()],
      matching: const [],
    );

    await pumpApp(
      tester,
      authRepository: auth,
      findItRepository: repository,
      initialLocation: AppRoutes.findIt,
    );

    expect(find.byKey(const Key('find-it-home')), findsOneWidget);
    expect(find.text('Need a phone'), findsOneWidget);
    expect(find.text('90.500 KWD'), findsOneWidget);
    expect(find.byKey(const Key('find-it-request-req-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('find-it-tab-matching')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('find-it-empty-matching')), findsOneWidget);
    expect(find.text('No matching requests'), findsOneWidget);
  });

  testWidgets('a missing server function stays an error with retry', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      authRepository: auth,
      findItRepository: _FakeFindItRepository(
        failure: const FindItFailure(FindItFailureKind.serverMissing),
      ),
      initialLocation: AppRoutes.findIt,
    );

    expect(find.byKey(const Key('find-it-retry')), findsWidgets);
    expect(find.byKey(const Key('find-it-empty-mine')), findsNothing);
    expect(
      find.text('Find It For Me is not available on the server yet.'),
      findsWidgets,
    );
  });

  testWidgets('Arabic Find It keeps right-to-left text', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    await pumpApp(
      tester,
      preferences: const {'app.locale': 'ar'},
      authRepository: auth,
      findItRepository: _FakeFindItRepository(mine: [_request()]),
      initialLocation: AppRoutes.findIt,
    );

    expect(find.text('طلباتي'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('find-it-home')))),
      TextDirection.rtl,
    );
    expect(find.text('90.500 د.ك'), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in', (tester) async {
    await pumpApp(
      tester,
      findItRepository: _FakeFindItRepository(),
      initialLocation: AppRoutes.findIt,
    );
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Need a phone'), findsNothing);
  });

  testWidgets('an empty request is not published', (tester) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final repository = _FakeFindItRepository();
    await pumpApp(
      tester,
      authRepository: auth,
      findItRepository: repository,
      initialLocation: AppRoutes.findItCreate,
    );

    await tester.tap(find.byKey(const Key('find-it-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('find-it-title')), findsOneWidget);
    expect(find.text('Use 3 to 120 characters.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);
    expect(repository.createCalls, 0);
  });

  testWidgets('the buyer can accept an offer and compare prices', (
    tester,
  ) async {
    final auth = _session();
    addTearDown(auth.dispose);
    final repository = _FakeFindItRepository(
      request: _request(),
      offers: [
        _offer(id: 'offer-1', price: 10),
        _offer(id: 'offer-2', price: 12.5, title: 'Second phone'),
      ],
    );
    await pumpApp(
      tester,
      authRepository: auth,
      findItRepository: repository,
      initialLocation: AppRoutes.findItRequestPath('req-1'),
    );

    expect(find.byKey(const Key('find-it-detail')), findsOneWidget);
    expect(find.text('10 KWD'), findsOneWidget);
    expect(find.byKey(const Key('find-it-accept-offer-1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('find-it-accept-offer-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('find-it-confirm')));
    await tester.pumpAndSettle();

    expect(repository.acceptedId, 'offer-1');
    expect(find.text('Accepted'), findsWidgets);

    await tester.tap(find.byKey(const Key('find-it-compare')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('find-it-compare-screen')), findsOneWidget);
    expect(find.text('12.500 KWD'), findsOneWidget);
    expect(find.text('10 KWD'), findsOneWidget);
  });
}

BuyerRequest _request() {
  return BuyerRequest(
    id: 'req-1',
    requestNumber: 7,
    buyerId: 'user-1',
    title: 'Need a phone',
    description: 'Any recent phone in Kuwait',
    categoryId: 'cat-electronics',
    categorySlug: 'electronics',
    categoryNameEn: 'Electronics',
    categoryNameAr: 'إلكترونيات',
    maxBudgetKwd: 90.5,
    condition: 'used',
    status: BuyerRequestStatus.open,
    expiresAt: DateTime.utc(2027, 1, 2),
    createdAt: DateTime.utc(2026, 11, 1),
    updatedAt: DateTime.utc(2026, 11, 1),
  );
}

BuyerRequestOffer _offer({
  required String id,
  required num price,
  String title = 'iPhone 14',
}) {
  return BuyerRequestOffer(
    id: id,
    requestId: 'req-1',
    sellerId: 'seller-2',
    priceKwd: price,
    title: title,
    description: 'Ready to hand over',
    status: BuyerRequestOfferStatus.pending,
    createdAt: DateTime.utc(2026, 11, 2),
    updatedAt: DateTime.utc(2026, 11, 2),
    sellerName: 'Noura',
  );
}

RestoredSessionRepository _session() {
  return RestoredSessionRepository(
    profile: const UserProfile(
      id: 'user-1',
      displayName: 'Ada Lovelace',
      username: 'ada',
      preferredLanguage: 'en',
      status: 'active',
      suspendedUntil: null,
    ),
  );
}

class _FakeFindItRepository implements FindItRepository {
  _FakeFindItRepository({
    this.mine = const [],
    this.matching = const [],
    this.request,
    this.failure,
    List<BuyerRequestOffer>? offers,
  }) : offers = [...?offers];

  final List<BuyerRequest> mine;
  final List<BuyerRequest> matching;
  final BuyerRequest? request;
  final FindItFailure? failure;
  List<BuyerRequestOffer> offers;
  var createCalls = 0;
  String? acceptedId;

  @override
  Future<BuyerRequest> createRequest(BuyerRequestDraft draft) async {
    createCalls += 1;
    return _request();
  }

  @override
  Future<List<BuyerRequest>> listMyRequests({
    BuyerRequestStatus? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final error = failure;
    if (error != null) throw error;
    final filtered = [
      for (final item in mine)
        if (status == null || item.status == status) item,
    ];
    return filtered.skip(offset).take(limit).toList();
  }

  @override
  Future<BuyerRequest> getRequest(String requestId) async {
    final found = request;
    if (found == null || found.id != requestId) {
      throw const FindItFailure(FindItFailureKind.notFound);
    }
    return found;
  }

  @override
  Future<List<BuyerRequest>> listMatchingRequests({
    int limit = 20,
    int offset = 0,
  }) async {
    final error = failure;
    if (error != null) throw error;
    return matching.skip(offset).take(limit).toList();
  }

  @override
  Stream<void> watchChanges() => const Stream.empty();

  @override
  Future<BuyerRequest> updateRequest(BuyerRequestUpdate update) async {
    return request ?? _request();
  }

  @override
  Future<BuyerRequest> closeRequest(String requestId) async => _request();

  @override
  Future<BuyerRequestOffer> createOffer(BuyerOfferDraft draft) async {
    return offers.first;
  }

  @override
  Future<List<BuyerRequestOffer>> listOffers(String requestId) async => offers;

  @override
  Future<BuyerRequestOffer> acceptOffer(String offerId) async {
    acceptedId = offerId;
    offers = [
      for (final offer in offers)
        if (offer.id == offerId)
          offer.copyWith(status: BuyerRequestOfferStatus.accepted)
        else
          offer,
    ];
    return offers.firstWhere((offer) => offer.id == offerId);
  }

  @override
  Future<BuyerRequestOffer> rejectOffer(String offerId) async => offers.first;

  @override
  Future<BuyerRequestOffer> withdrawOffer(String offerId) async => offers.first;

  @override
  Future<FindItImage> addRequestImage({
    required String requestId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) async {
    return FindItImage(id: 'img', storagePath: 'path', sortOrder: sortOrder);
  }

  @override
  Future<void> removeRequestImage(String imageId) async {}

  @override
  Future<FindItImage> addOfferImage({
    required String offerId,
    required FindItImageUpload image,
    int sortOrder = 0,
  }) async {
    return FindItImage(id: 'img', storagePath: 'path', sortOrder: sortOrder);
  }

  @override
  Future<void> removeOfferImage(String imageId) async {}
}
