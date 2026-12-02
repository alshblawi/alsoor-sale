import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../domain/store_models.dart';
import '../domain/store_money.dart';
import '../domain/store_pricing.dart';
import '../domain/store_website.dart';
import 'store_widgets.dart';

class StoreDirectoryScreen extends StatefulWidget {
  const StoreDirectoryScreen({super.key});

  @override
  State<StoreDirectoryScreen> createState() => _StoreDirectoryScreenState();
}

class _StoreDirectoryScreenState extends State<StoreDirectoryScreen> {
  final _query = TextEditingController();
  Future<List<DigitalStore>>? _stores;

  @override
  void initState() {
    super.initState();
    StoreDirectoryRefresh.tick.addListener(_reload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stores ??= _load();
  }

  @override
  void dispose() {
    StoreDirectoryRefresh.tick.removeListener(_reload);
    _query.dispose();
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _stores = _load());
  }

  @override
  void activate() {
    super.activate();
    if (_stores != null) _reload();
  }

  Future<List<DigitalStore>> _load() {
    return AppScope.of(context).storeRepository.listPublic(query: _query.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final palette = context.palette;
    final page = dark ? palette.background : const Color(0xFFFFFFFF);
    final bar = dark ? palette.surface : const Color(0xFFFFFFFF);
    final ink = dark ? palette.textPrimary : const Color(0xFF000000);
    final field = dark ? palette.surface : Colors.white;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlay(theme.brightness),
      child: Scaffold(
        backgroundColor: page,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: bar,
          foregroundColor: ink,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: AppTheme.overlay(theme.brightness),
          leading: const AppBackButton(),
          title: Text(l10n.categoryDigitalStores, style: TextStyle(color: ink)),
          iconTheme: IconThemeData(color: ink),
        ),
        body: FutureBuilder<List<DigitalStore>>(
          future: _stores,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(child: CircularProgressIndicator(color: ink));
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StoreEmpty(
                      message: storeFailureText(l10n, snapshot.error!),
                    ),
                    TextButton(
                      key: const Key('store-directory-retry'),
                      onPressed: () => setState(() => _stores = _load()),
                      child: Text(l10n.storeRetry),
                    ),
                  ],
                ),
              );
            }
            final query = _query.text.trim().toLowerCase();
            final stores =
                (snapshot.data ?? const <DigitalStore>[])
                    .where((store) => store.isDirectoryEntry)
                    .where(
                      (store) =>
                          query.isEmpty ||
                          store.name.toLowerCase().contains(query),
                    )
                    .toList()
                  ..sort(compareStoresByDisplayOrder);
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              children: [
                Text(
                  l10n.storeSearch,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  key: const Key('store-directory-search'),
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  style: theme.textTheme.bodyLarge?.copyWith(color: ink),
                  cursorColor: ink,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: field,
                    hintText: l10n.storeSearch,
                    hintStyle: TextStyle(
                      color: dark
                          ? palette.textSecondary
                          : const Color(0xFF5C6B86),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: dark
                            ? palette.hairline
                            : const Color(0xFFE6E6E6),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: ink),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                if (stores.isEmpty)
                  StoreEmpty(message: l10n.storeDirectoryEmpty)
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 390 ? 4 : 2;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: stores.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 0.78,
                        ),
                        itemBuilder: (context, index) {
                          final store = stores[index];
                          return _StoreTile(
                            store: store,
                            logoUrl: AppScope.of(
                              context,
                            ).storeRepository.imageUrl(store.logoPath),
                          );
                        },
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StoreTile extends StatelessWidget {
  const _StoreTile({required this.store, required this.logoUrl});

  final DigitalStore store;
  final String logoUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final palette = context.palette;
    final ink = dark ? palette.textPrimary : const Color(0xFF000000);
    final line = dark ? palette.hairline : const Color(0xFFE6E6E6);
    return InkWell(
      key: Key('store-card-${store.slug}'),
      onTap: () => openStoreWebsite(context, store),
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _StoreLogo(store: store, logoUrl: logoUrl),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            store.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  const _StoreLogo({required this.store, required this.logoUrl});

  final DigitalStore store;
  final String logoUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: StoreMark(name: store.name, color: storeColor(store.themeColor)),
    );
    return StoreFrameImage(
      image: logoUrl.isEmpty ? null : NetworkImage(logoUrl),
      fallback: fallback,
    );
  }
}

class StorefrontScreen extends StatefulWidget {
  const StorefrontScreen({super.key, required this.slug});

  final String slug;

  @override
  State<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends State<StorefrontScreen> {
  final _query = TextEditingController();
  String? _collectionId;
  Future<_StorefrontData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<_StorefrontData> _load() async {
    final repository = AppScope.of(context).storeRepository;
    final store = await repository.bySlug(widget.slug);
    if (store == null) return const _StorefrontData.empty();
    if (store.isExternal) {
      return _StorefrontData(
        store: store,
        collections: const [],
        products: const [],
        featured: const [],
        offers: const [],
      );
    }
    final results = await Future.wait([
      repository.collections(store.id),
      repository.products(
        storeId: store.id,
        query: _query.text,
        collectionId: _collectionId,
      ),
      repository.products(storeId: store.id, featuredOnly: true),
      repository.offers(store.id),
    ]);
    return _StorefrontData(
      store: store,
      collections: results[0] as List<StoreCollection>,
      products: results[1] as List<StoreProduct>,
      featured: results[2] as List<StoreProduct>,
      offers: results[3] as List<StoreOffer>,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<_StorefrontData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final store = data?.store;
        return Scaffold(
          backgroundColor: context.palette.background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const AppBackButton(),
            title: Text(store?.name ?? l10n.categoryDigitalStores),
          ),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : store == null
              ? StoreEmpty(message: l10n.storeDirectoryEmpty)
              : store.isExternal
              ? _ExternalStoreBody(store: store)
              : _StorefrontBody(
                  data: data!,
                  query: _query,
                  collectionId: _collectionId,
                  onSearch: () => setState(() => _data = _load()),
                  onCollection: (id) => setState(() {
                    _collectionId = id;
                    _data = _load();
                  }),
                ),
        );
      },
    );
  }
}

class _StorefrontData {
  const _StorefrontData({
    required this.store,
    required this.collections,
    required this.products,
    required this.featured,
    required this.offers,
  });

  const _StorefrontData.empty()
    : store = null,
      collections = const [],
      products = const [],
      featured = const [],
      offers = const [];

  final DigitalStore? store;
  final List<StoreCollection> collections;
  final List<StoreProduct> products;
  final List<StoreProduct> featured;
  final List<StoreOffer> offers;
}

class _ExternalStoreBody extends StatelessWidget {
  const _ExternalStoreBody({required this.store});

  final DigitalStore store;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = storeColor(store.themeColor);
    final repository = AppScope.of(context).storeRepository;
    final website = publicHttpsUrl(store.websiteUrl ?? '');
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        StoreBanner(
          color: color,
          imageUrl: repository.imageUrl(store.bannerPath),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            store.logoPath == null
                ? StoreMark(name: store.name, color: color)
                : ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.network(
                      repository.imageUrl(store.logoPath!),
                      width: 56,
                      height: 56,
                      fit: BoxFit.contain,
                    ),
                  ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(l10n.storeTypeExternal),
                ],
              ),
            ),
          ],
        ),
        if (store.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(store.description),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(l10n.storeExternalNote),
        const SizedBox(height: AppSpacing.md),
        if (website == null)
          Text(l10n.storeWebsiteMissing)
        else
          FilledButton(
            onPressed: () => openStoreWebsite(context, store),
            child: Text(l10n.storeVisitWebsite),
          ),
      ],
    );
  }
}

class _StorefrontBody extends StatelessWidget {
  const _StorefrontBody({
    required this.data,
    required this.query,
    required this.collectionId,
    required this.onSearch,
    required this.onCollection,
  });

  final _StorefrontData data;
  final TextEditingController query;
  final String? collectionId;
  final VoidCallback onSearch;
  final ValueChanged<String?> onCollection;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = data.store!;
    final color = storeColor(store.themeColor);
    final repository = AppScope.of(context).storeRepository;
    final terms = offerTerms(data.offers);
    final now = DateTime.now();
    final arrivals = [
      for (final product in data.products)
        if (now.difference(product.createdAt).inDays <= 14) product,
    ];
    final liveOffers = [
      for (final offer in data.offers)
        if (offer.isCurrent) offer,
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        StoreBanner(
          color: color,
          imageUrl: repository.imageUrl(store.bannerPath),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            StoreMark(name: store.name, color: color),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(store.isOpen ? l10n.storeOpen : l10n.storeClosed),
                ],
              ),
            ),
          ],
        ),
        if (store.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(store.description),
        ],
        const SizedBox(height: AppSpacing.sm),
        FilledButton(
          key: const Key('store-contact'),
          style: FilledButton.styleFrom(backgroundColor: color),
          onPressed: () async {
            try {
              final id = await AppScope.of(
                context,
              ).chatRepository.startDirectChat(userId: store.ownerId);
              if (context.mounted) context.push(AppRoutes.conversationPath(id));
            } catch (error) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(storeFailureText(l10n, error))),
              );
            }
          },
          child: Text(l10n.storeContact),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: query,
          decoration: InputDecoration(labelText: l10n.storeSearch),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => onSearch(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: Text(l10n.storeAll),
              selected: collectionId == null,
              onSelected: (_) => onCollection(null),
            ),
            for (final collection in data.collections)
              ChoiceChip(
                label: Text(collection.name),
                selected: collectionId == collection.id,
                onSelected: (_) => onCollection(collection.id),
              ),
          ],
        ),
        if (liveOffers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.storeCurrentOffers,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final offer in liveOffers)
            ListTile(title: Text(offer.title), subtitle: Text(offer.body)),
        ],
        if (data.featured.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.storeFeatured,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          _ProductGrid(
            store: store,
            products: data.featured,
            terms: terms,
            now: now,
          ),
        ],
        if (arrivals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.storeNewArrivals,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          _ProductGrid(
            store: store,
            products: arrivals,
            terms: terms,
            now: now,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.storeProductsLabel,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (data.products.isEmpty)
          StoreEmpty(message: l10n.storeEmptyProducts)
        else
          _ProductGrid(
            store: store,
            products: data.products,
            terms: terms,
            now: now,
          ),
      ],
    );
  }
}

class _ProductGrid extends StatelessWidget {
  const _ProductGrid({
    required this.store,
    required this.products,
    required this.terms,
    required this.now,
  });

  final DigitalStore store;
  final List<StoreProduct> products;
  final List<StoreOfferTerms> terms;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 220,
        crossAxisSpacing: AppSpacing.sm,
        mainAxisSpacing: AppSpacing.sm,
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        final price = storePriceFils(
          baseFils: product.priceFils,
          productId: product.id,
          offers: terms,
          now: now,
        );
        return InkWell(
          key: Key('store-product-${product.id}'),
          onTap: () =>
              context.push(AppRoutes.storeProductPath(store.slug, product.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: StoreBanner(
                  color: storeColor(store.themeColor),
                  imageUrl: product.media.isEmpty
                      ? null
                      : AppScope.of(context).storeRepository.imageUrl(
                          product.media.first.kind == 'image'
                              ? product.media.first.path
                              : null,
                        ),
                ),
              ),
              Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              StorePriceLabel(baseFils: product.priceFils, currentFils: price),
              if (product.status != 'available')
                Text(context.l10n.storeUnavailable),
            ],
          ),
        );
      },
    );
  }
}

class StoreProductScreen extends StatefulWidget {
  const StoreProductScreen({
    super.key,
    required this.slug,
    required this.productId,
  });

  final String slug;
  final String productId;

  @override
  State<StoreProductScreen> createState() => _StoreProductScreenState();
}

class _StoreProductScreenState extends State<StoreProductScreen> {
  final _note = TextEditingController();
  var _quantity = 1;
  String? _variantId;
  String? _requestKey;
  var _busy = false;
  String? _message;
  Future<_ProductData>? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<_ProductData> _load() async {
    final repository = AppScope.of(context).storeRepository;
    final product = await repository.product(widget.productId);
    if (product == null) return const _ProductData.empty();
    final store = await repository.bySlug(widget.slug);
    final offers = await repository.offers(product.storeId);
    await repository.recordView(product.id);
    return _ProductData(store: store, product: product, offers: offers);
  }

  Future<void> _request(StoreProduct product) async {
    if (_busy) return;
    final key = _requestKey ??=
        'order-${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await AppScope.of(context).storeRepository.placeOrder(
        productId: product.id,
        variantId: _variantId,
        quantity: _quantity,
        note: _note.text.trim(),
        idempotencyKey: key,
      );
      if (!mounted) return;
      setState(() {
        _requestKey = null;
        _message =
            '${context.l10n.storeRequestSent} ${filsToKwd(result.unitPriceFils)} KWD';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = storeFailureText(context.l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<_ProductData>(
      future: _data,
      builder: (context, snapshot) {
        final product = snapshot.data?.product;
        final store = snapshot.data?.store;
        if (store != null && store.isExternal) {
          return Scaffold(
            backgroundColor: context.palette.background,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: const AppBackButton(),
              title: Text(store.name),
            ),
            body: _ExternalStoreBody(store: store),
          );
        }
        return Scaffold(
          backgroundColor: context.palette.background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const AppBackButton(),
            title: Text(product?.title ?? l10n.storeProductsLabel),
          ),
          body: snapshot.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : product == null
              ? StoreEmpty(message: l10n.storeEmptyProducts)
              : _ProductBody(
                  data: snapshot.data!,
                  quantity: _quantity,
                  variantId: _variantId,
                  note: _note,
                  busy: _busy,
                  message: _message,
                  onQuantity: (value) => setState(() => _quantity = value),
                  onVariant: (value) => setState(() => _variantId = value),
                  onRequest: () => _request(product),
                ),
        );
      },
    );
  }
}

class _ProductData {
  const _ProductData({
    required this.store,
    required this.product,
    required this.offers,
  });

  const _ProductData.empty() : store = null, product = null, offers = const [];

  final DigitalStore? store;
  final StoreProduct? product;
  final List<StoreOffer> offers;
}

class _ProductBody extends StatelessWidget {
  const _ProductBody({
    required this.data,
    required this.quantity,
    required this.variantId,
    required this.note,
    required this.busy,
    required this.message,
    required this.onQuantity,
    required this.onVariant,
    required this.onRequest,
  });

  final _ProductData data;
  final int quantity;
  final String? variantId;
  final TextEditingController note;
  final bool busy;
  final String? message;
  final ValueChanged<int> onQuantity;
  final ValueChanged<String?> onVariant;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final product = data.product!;
    final store = data.store;
    final variant = product.variants
        .where((item) => item.id == variantId)
        .firstOrNull;
    final base = variant?.priceFils ?? product.priceFils;
    final price = storePriceFils(
      baseFils: base,
      productId: product.id,
      offers: offerTerms(data.offers),
      now: DateTime.now(),
    );
    final stock = product.stockFor(variantId);
    final canRequest =
        store != null &&
        store.isOpen &&
        product.status == 'available' &&
        stock >= quantity &&
        (!product.hasVariants || variantId != null);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (store != null)
          StoreBanner(
            color: storeColor(store.themeColor),
            imageUrl: product.media.isEmpty
                ? repositoryImage(context, store.bannerPath)
                : repositoryImage(
                    context,
                    product.media.first.kind == 'image'
                        ? product.media.first.path
                        : null,
                  ),
          ),
        const SizedBox(height: AppSpacing.md),
        Text(product.title, style: Theme.of(context).textTheme.headlineSmall),
        StorePriceLabel(baseFils: base, currentFils: price),
        if (product.description.isNotEmpty) Text(product.description),
        Text(stock > 0 ? '${l10n.storeStock}: $stock' : l10n.storeOutOfStock),
        if (product.hasVariants)
          DropdownButtonFormField<String>(
            initialValue: variantId,
            decoration: InputDecoration(labelText: l10n.storeVariants),
            items: [
              for (final item in product.variants)
                DropdownMenuItem(value: item.id, child: Text(item.name)),
            ],
            onChanged: onVariant,
          ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Text(l10n.storeQuantity),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              onPressed: quantity > 1 ? () => onQuantity(quantity - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            Text('$quantity'),
            IconButton(
              onPressed: quantity < 99 ? () => onQuantity(quantity + 1) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        TextField(
          controller: note,
          decoration: InputDecoration(labelText: l10n.storeNote),
          maxLength: 1000,
        ),
        Text(l10n.storePaymentNotice),
        const SizedBox(height: AppSpacing.sm),
        FilledButton(
          key: const Key('store-request'),
          onPressed: busy || !canRequest ? null : onRequest,
          child: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.storeRequest),
        ),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(message!),
        ],
      ],
    );
  }
}

String? repositoryImage(BuildContext context, String? path) {
  final url = AppScope.of(context).storeRepository.imageUrl(path);
  return url.isEmpty ? null : url;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (!iterator.moveNext()) return null;
    return iterator.current;
  }
}
