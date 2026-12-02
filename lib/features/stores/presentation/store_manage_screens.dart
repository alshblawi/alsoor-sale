import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/presentation/menu_page.dart';
import '../data/store_repository.dart';
import '../domain/store_models.dart';
import '../domain/store_money.dart';
import '../domain/store_pricing.dart';
import '../domain/store_website.dart';
import 'store_widgets.dart';

class StoreDashboardScreen extends StatefulWidget {
  const StoreDashboardScreen({super.key});

  @override
  State<StoreDashboardScreen> createState() => _StoreDashboardScreenState();
}

class _StoreDashboardScreenState extends State<StoreDashboardScreen> {
  Future<_DashboardData>? _data;
  final _selected = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _data ??= _load();
  }

  Future<_DashboardData> _load() async {
    final repository = AppScope.of(context).storeRepository;
    final store = await repository.mine();
    if (store == null) return const _DashboardData.empty();
    final results = await Future.wait([
      repository.summary(store.id),
      repository.products(storeId: store.id, ownerView: true),
      repository.orders(storeId: store.id),
      repository.offers(store.id),
      repository.audit(store.id),
    ]);
    return _DashboardData(
      store: store,
      summary: results[0] as StoreSummary,
      products: results[1] as List<StoreProduct>,
      orders: results[2] as List<StoreOrder>,
      offers: results[3] as List<StoreOffer>,
      audit: results[4] as List<StoreAuditEntry>,
    );
  }

  Future<void> _bulk(String action) async {
    if (_selected.isEmpty) return;
    await AppScope.of(
      context,
    ).storeRepository.bulk(productIds: _selected.toList(), action: action);
    if (!mounted) return;
    setState(() {
      _selected.clear();
      _data = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.storeDashboard,
      message: l10n.storeNoStore,
      icon: Icons.storefront_outlined,
      returnPath: AppRoutes.storeDashboard,
      child: FutureBuilder<_DashboardData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return StoreEmpty(message: storeFailureText(l10n, snapshot.error!));
          }
          final data = snapshot.data;
          final store = data?.store;
          if (store == null) return StoreEmpty(message: l10n.storeNoStore);
          final summary = data!.summary!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _DashboardHeader(store: store),
              const SizedBox(height: AppSpacing.md),
              if (store.isExternal) ...[
                _Metric(label: l10n.storeViews, value: '${summary.views}'),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.storeWebsiteVisitsNotTracked),
                const SizedBox(height: AppSpacing.sm),
                Text(store.websiteUrl ?? l10n.storeWebsiteMissing),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton(
                      onPressed: () => openStoreWebsite(context, store),
                      child: Text(l10n.storeVisitWebsite),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push(AppRoutes.storeBranding),
                      child: Text(l10n.storeBranding),
                    ),
                  ],
                ),
              ] else ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _Metric(
                      label: l10n.storeProductsLabel,
                      value: '${summary.products}',
                    ),
                    _Metric(label: l10n.storeViews, value: '${summary.views}'),
                    _Metric(
                      label: l10n.storeOrders,
                      value:
                          '${summary.pending + summary.confirmed + summary.completed + summary.cancelled}',
                    ),
                    _Metric(
                      label: l10n.storeCompleted,
                      value: '${summary.completed}',
                      note: '${filsToKwd(summary.completedRequestFils)} KWD',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.storeCompletedNotRevenue),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${l10n.storePending}: ${summary.pending} · ${l10n.storeConfirmed}: ${summary.confirmed} · ${l10n.storeCancelled}: ${summary.cancelled}',
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton(
                      onPressed: () =>
                          context.push(AppRoutes.storeProductEditor()),
                      child: Text(l10n.storeAddProduct),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push(AppRoutes.storeOfferEditor),
                      child: Text(l10n.storeAddOffer),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push(AppRoutes.storeBranding),
                      child: Text(l10n.storeBranding),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          context.push(AppRoutes.storePath(store.slug)),
                      child: Text(l10n.storePreview),
                    ),
                  ],
                ),
              ],
              if (!store.isExternal) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.storeInventory,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_selected.isNotEmpty)
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      TextButton(
                        onPressed: () => _bulk('archive'),
                        child: Text(l10n.storeArchive),
                      ),
                      TextButton(
                        onPressed: () => _bulk('available'),
                        child: Text(l10n.storeOpen),
                      ),
                      TextButton(
                        onPressed: () => _bulk('unavailable'),
                        child: Text(l10n.storeUnavailable),
                      ),
                      TextButton(
                        onPressed: () => _bulk('feature'),
                        child: Text(l10n.storeFeature),
                      ),
                      TextButton(
                        onPressed: () => _bulk('delete'),
                        child: Text(l10n.storeDelete),
                      ),
                    ],
                  ),
                if (data.products.isEmpty)
                  StoreEmpty(message: l10n.storeEmptyProducts)
                else
                  for (final product in data.products)
                    CheckboxListTile(
                      key: Key('store-manage-${product.id}'),
                      value: _selected.contains(product.id),
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          _selected.add(product.id);
                        } else {
                          _selected.remove(product.id);
                        }
                      }),
                      title: Text(product.title),
                      subtitle: Text(
                        '${filsToKwd(product.priceFils)} KWD · ${product.stockQty} · ${product.status}',
                      ),
                      secondary: IconButton(
                        onPressed: () => context.push(
                          AppRoutes.storeProductEditor(product.id),
                        ),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.storeOrders,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (data.orders.isEmpty)
                  StoreEmpty(message: l10n.storeEmptyOrders)
                else
                  for (final order in data.orders)
                    _OrderTile(
                      order: order,
                      onChanged: () {
                        setState(() => _data = _load());
                      },
                    ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.storePromotions,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(l10n.storeExpiredHidden),
                if (data.offers.where((offer) => offer.isCurrent).isEmpty)
                  StoreEmpty(message: l10n.storeEmptyOffers)
                else
                  for (final offer in data.offers.where(
                    (offer) => offer.isCurrent,
                  ))
                    ListTile(
                      title: Text(offer.title),
                      subtitle: Text(offer.template),
                    ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.storeAudit,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final entry in data.audit)
                  ListTile(
                    title: Text(entry.action),
                    subtitle: Text(entry.createdAt.toLocal().toString()),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onChanged});

  final StoreOrder order;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final next = [
      for (final status in ['confirmed', 'cancelled', 'completed'])
        if (canMoveStoreOrder(order.status, status) && status != order.status)
          status,
    ];
    return ListTile(
      title: Text(order.productTitle ?? order.productId),
      subtitle: Text(
        '${storeStatusText(l10n, order.status)} · ${order.quantity} × ${filsToKwd(order.unitPriceFils)} KWD\n${l10n.storeNoPayment}',
      ),
      isThreeLine: true,
      trailing: next.isEmpty
          ? null
          : PopupMenuButton<String>(
              onSelected: (status) async {
                await AppScope.of(context).storeRepository.setOrderStatus(
                  orderId: order.id,
                  status: status,
                );
                onChanged();
              },
              itemBuilder: (context) => [
                for (final status in next)
                  PopupMenuItem(
                    value: status,
                    child: Text(storeStatusText(l10n, status)),
                  ),
              ],
            ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.store,
    required this.summary,
    required this.products,
    required this.orders,
    required this.offers,
    required this.audit,
  });

  const _DashboardData.empty()
    : store = null,
      summary = null,
      products = const [],
      orders = const [],
      offers = const [],
      audit = const [];

  final DigitalStore? store;
  final StoreSummary? summary;
  final List<StoreProduct> products;
  final List<StoreOrder> orders;
  final List<StoreOffer> offers;
  final List<StoreAuditEntry> audit;
}

class StoreBrandingScreen extends StatefulWidget {
  const StoreBrandingScreen({super.key});

  @override
  State<StoreBrandingScreen> createState() => _StoreBrandingScreenState();
}

class _StoreBrandingScreenState extends State<StoreBrandingScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _slug = TextEditingController();
  final _website = TextEditingController();
  DigitalStore? _store;
  var _color = storeThemeChoices.first;
  var _open = true;
  var _busy = false;
  String? _message;
  Uint8List? _bannerPreview;
  double _alignX = 0.5;
  double _alignY = 0.5;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_store != null) return;
    AppScope.of(context).storeRepository.mine().then((store) {
      if (!mounted || store == null) return;
      _name.text = store.name;
      _description.text = store.description;
      _phone.text = store.phone ?? '';
      _email.text = store.email ?? '';
      _slug.text = store.slug;
      _website.text = store.websiteUrl ?? '';
      setState(() {
        _store = store;
        _color = store.themeColor;
        _open = store.isOpen;
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _phone.dispose();
    _email.dispose();
    _slug.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source, {required bool banner}) async {
    final file = await ImagePicker().pickImage(source: source);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (!banner) {
      await _upload(
        bytes,
        'logo-${DateTime.now().microsecondsSinceEpoch}.jpg',
        false,
      );
      return;
    }
    setState(() => _bannerPreview = bytes);
  }

  Future<void> _upload(Uint8List bytes, String name, bool banner) async {
    final store = _store;
    if (store == null) return;
    final repository = AppScope.of(context).storeRepository;
    final saved = context.l10n.storeSave;
    setState(() => _busy = true);
    try {
      final path = '${store.id}/$name';
      await repository.uploadStoreFile(
        storeId: store.id,
        objectName: path,
        bytes: bytes,
        mimeType: name.endsWith('.png') ? 'image/png' : 'image/jpeg',
        video: false,
      );
      final next = DigitalStore(
        id: store.id,
        ownerId: store.ownerId,
        slug: _slug.text.trim(),
        name: _name.text.trim(),
        description: _description.text.trim(),
        themeColor: _color,
        contactNote: store.contactNote,
        status: store.status,
        isOpen: _open,
        logoPath: banner ? store.logoPath : path,
        bannerPath: banner ? path : store.bannerPath,
        phone: _blank(_phone.text),
        email: _blank(_email.text),
        storeType: store.storeType,
        websiteUrl: _savedWebsite(store),
      );
      await repository.saveBranding(next);
      if (!mounted) return;
      setState(() {
        _store = next;
        _bannerPreview = null;
        _message = saved;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message = storeFailureText(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _savedWebsite(DigitalStore store) {
    final raw = _website.text.trim();
    if (raw.isEmpty) return null;
    return publicHttpsUrl(raw) ?? store.websiteUrl;
  }

  Future<void> _save() async {
    final store = _store;
    if (store == null || _busy) return;
    final rawWebsite = _website.text.trim();
    final website = rawWebsite.isEmpty ? null : publicHttpsUrl(rawWebsite);
    if (store.isExternal && website == null) {
      setState(() => _message = context.l10n.storeWebsiteInvalid);
      return;
    }
    if (rawWebsite.isNotEmpty && website == null) {
      setState(() => _message = context.l10n.storeWebsiteInvalid);
      return;
    }
    setState(() => _busy = true);
    try {
      final next = DigitalStore(
        id: store.id,
        ownerId: store.ownerId,
        slug: _slug.text.trim(),
        name: _name.text.trim(),
        description: _description.text.trim(),
        themeColor: _color,
        contactNote: store.contactNote,
        status: store.status,
        isOpen: _open,
        logoPath: store.logoPath,
        bannerPath: store.bannerPath,
        phone: _blank(_phone.text),
        email: _blank(_email.text),
        storeType: store.storeType,
        websiteUrl: website,
      );
      await AppScope.of(context).storeRepository.saveBranding(next);
      if (!mounted) return;
      setState(() {
        _store = next;
        _message = context.l10n.storeSave;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _message = storeFailureText(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final store = _store;
    return MenuPage(
      title: l10n.storeBranding,
      body: store == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                StoreBanner(
                  color: storeColor(_color),
                  imageUrl: _bannerPreview == null
                      ? AppScope.of(
                          context,
                        ).storeRepository.imageUrl(store.bannerPath)
                      : null,
                ),
                if (_bannerPreview != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AspectRatio(
                    aspectRatio: 3,
                    child: ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        alignment: Alignment(_alignX * 2 - 1, _alignY * 2 - 1),
                        child: Image.memory(_bannerPreview!),
                      ),
                    ),
                  ),
                  Slider(
                    value: _alignX,
                    onChanged: (value) => setState(() => _alignX = value),
                  ),
                  Slider(
                    value: _alignY,
                    onChanged: (value) => setState(() => _alignY = value),
                  ),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            final cropped = await cropBannerBytes(
                              _bannerPreview!,
                              alignX: _alignX,
                              alignY: _alignY,
                            );
                            await _upload(
                              cropped,
                              'banner-${DateTime.now().microsecondsSinceEpoch}.png',
                              true,
                            );
                          },
                    child: Text(l10n.storeCrop),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    if (store.logoPath == null)
                      StoreMark(name: store.name, color: storeColor(_color))
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.network(
                          AppScope.of(
                            context,
                          ).storeRepository.imageUrl(store.logoPath),
                          width: 56,
                          height: 56,
                          fit: BoxFit.contain,
                        ),
                      ),
                    const SizedBox(width: AppSpacing.md),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _pick(ImageSource.gallery, banner: false),
                      child: Text(l10n.storeLogo),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.storeTypeLabel),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  store.isExternal
                      ? l10n.storeTypeExternal
                      : l10n.storeTypeInternal,
                ),
                if (store.isExternal) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _website,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: l10n.storeWebsiteUrl,
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.storeName,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _description,
                  decoration: InputDecoration(
                    labelText: l10n.storeDescription,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _slug,
                  decoration: InputDecoration(
                    labelText: l10n.storeSlug,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.storePhone,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.storeEmail,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
                SwitchListTile(
                  value: _open,
                  onChanged: (value) => setState(() => _open = value),
                  title: Text(l10n.storeAvailability),
                ),
                Text(l10n.storeTheme),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final hex in storeThemeChoices)
                      ChoiceChip(
                        label: Text(hex),
                        selected: _color.toLowerCase() == hex.toLowerCase(),
                        onSelected: (_) => setState(() => _color = hex),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _pick(ImageSource.gallery, banner: true),
                  child: Text(l10n.storeBanner),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(l10n.storeSave),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () =>
                      context.push(AppRoutes.storePath(store.slug)),
                  child: Text(l10n.storePreview),
                ),
                if (_message != null) Text(_message!),
              ],
            ),
    );
  }
}

String? _blank(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

class StoreProductEditorScreen extends StatefulWidget {
  const StoreProductEditorScreen({super.key, this.productId});

  final String? productId;

  @override
  State<StoreProductEditorScreen> createState() =>
      _StoreProductEditorScreenState();
}

class _StoreProductEditorScreenState extends State<StoreProductEditorScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController(text: '0');
  final _variants = TextEditingController();
  DigitalStore? _store;
  var _status = 'available';
  var _featured = false;
  var _busy = false;
  var _resolved = false;
  String? _message;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolved) return;
    final repository = AppScope.of(context).storeRepository;
    repository.mine().then((store) async {
      if (!mounted) return;
      if (store == null || store.isExternal) {
        setState(() {
          _store = store;
          _resolved = true;
        });
        return;
      }
      StoreProduct? product;
      if (widget.productId != null) {
        product = await repository.product(widget.productId!);
      }
      if (!mounted) return;
      if (product != null) {
        _title.text = product.title;
        _description.text = product.description;
        _price.text = filsToKwd(product.priceFils);
        _stock.text = '${product.stockQty}';
        _status = product.status;
        _featured = product.featured;
        _variants.text = [
          for (final variant in product.variants)
            '${variant.name}, ${variant.stockQty}',
        ].join('\n');
      }
      setState(() {
        _store = store;
        _resolved = true;
      });
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _variants.dispose();
    super.dispose();
  }

  List<StoreVariantDraft> _parseVariants() {
    final drafts = <StoreVariantDraft>[];
    for (final line in _variants.text.split('\n')) {
      final text = line.trim();
      if (text.isEmpty) continue;
      final parts = text.split(',');
      final name = parts.first.trim();
      final stock = parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 0 : 0;
      if (name.isEmpty) continue;
      drafts.add(StoreVariantDraft(name: name, stockQty: stock));
    }
    return drafts;
  }

  Future<void> _save() async {
    final store = _store;
    final price = kwdToFils(_price.text);
    final stock = int.tryParse(_stock.text.trim());
    if (store == null ||
        store.isExternal ||
        price == null ||
        stock == null ||
        stock < 0 ||
        _busy) {
      setState(() => _message = context.l10n.storeFailure);
      return;
    }
    if (_parseVariants().any((variant) => variant.stockQty < 0)) {
      setState(() => _message = context.l10n.storeFailure);
      return;
    }
    final repository = AppScope.of(context).storeRepository;
    setState(() => _busy = true);
    try {
      final id = await repository.saveProduct(
        id: widget.productId,
        storeId: store.id,
        title: _title.text.trim(),
        description: _description.text.trim(),
        priceFils: price,
        stockQty: stock,
        status: _status,
        featured: _featured,
        variants: _parseVariants(),
      );
      final images = await ImagePicker().pickMultiImage();
      for (final image in images) {
        final bytes = await image.readAsBytes();
        final path =
            '${store.id}/$id/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await repository.uploadStoreFile(
          storeId: store.id,
          objectName: path,
          bytes: bytes,
          mimeType: 'image/jpeg',
          video: false,
        );
        await repository.addMedia(
          storeId: store.id,
          productId: id,
          kind: 'image',
          path: path,
          mimeType: 'image/jpeg',
          sizeBytes: bytes.length,
        );
      }
      if (!mounted) return;
      context.pop();
    } catch (error) {
      if (mounted) {
        setState(() => _message = storeFailureText(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_resolved) {
      return MenuPage(
        title: l10n.storeAddProduct,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_store?.isExternal == true || _store == null) {
      return MenuPage(
        title: l10n.storeAddProduct,
        body: StoreEmpty(
          message: _store == null ? l10n.storeNoStore : l10n.storeExternalNote,
        ),
      );
    }
    return MenuPage(
      title: l10n.storeAddProduct,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.storeName,
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
          ),
          TextField(
            controller: _description,
            decoration: InputDecoration(labelText: l10n.storeDescription),
            maxLines: 4,
          ),
          TextField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l10n.storePrice),
          ),
          TextField(
            controller: _stock,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.storeStock),
          ),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: InputDecoration(labelText: l10n.storeSettings),
            items: [
              DropdownMenuItem(value: 'available', child: Text(l10n.storeOpen)),
              DropdownMenuItem(
                value: 'unavailable',
                child: Text(l10n.storeUnavailable),
              ),
              DropdownMenuItem(
                value: 'archived',
                child: Text(l10n.storeArchive),
              ),
            ],
            onChanged: (value) =>
                setState(() => _status = value ?? 'available'),
          ),
          SwitchListTile(
            value: _featured,
            onChanged: (value) => setState(() => _featured = value),
            title: Text(l10n.storeFeatured),
          ),
          TextField(
            controller: _variants,
            maxLines: 4,
            decoration: InputDecoration(labelText: l10n.storeVariants),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.storeSave),
          ),
          Text(l10n.storeMedia),
          if (_message != null) Text(_message!),
        ],
      ),
    );
  }
}

class StoreOfferEditorScreen extends StatefulWidget {
  const StoreOfferEditorScreen({super.key});

  @override
  State<StoreOfferEditorScreen> createState() => _StoreOfferEditorScreenState();
}

class _StoreOfferEditorScreenState extends State<StoreOfferEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _amount = TextEditingController();
  DigitalStore? _store;
  List<StoreProduct> _products = const [];
  final _selected = <String>{};
  var _template = 'percent';
  var _percent = 10;
  final _days = 7;
  var _color = storeThemeChoices.first;
  var _busy = false;
  var _resolved = false;
  String? _message;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolved) return;
    final repository = AppScope.of(context).storeRepository;
    repository.mine().then((store) async {
      if (!mounted) return;
      if (store == null || store.isExternal) {
        setState(() {
          _store = store;
          _resolved = true;
        });
        return;
      }
      final products = await repository.products(
        storeId: store.id,
        ownerView: true,
      );
      if (!mounted) return;
      setState(() {
        _store = store;
        _products = products;
        _resolved = true;
      });
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = _store;
    if (store == null || store.isExternal || _busy || _selected.isEmpty) return;
    final fixed = _template == 'fixed' || _template == 'limited_time'
        ? kwdToFils(_amount.text)
        : null;
    if ((_template == 'fixed') && fixed == null) {
      setState(() => _message = context.l10n.storeFailure);
      return;
    }
    setState(() => _busy = true);
    try {
      final usesPercent = _template != 'fixed' && fixed == null;
      await AppScope.of(context).storeRepository.saveOffer(
        storeId: store.id,
        template: _template,
        title: _title.text.trim(),
        body: _body.text.trim(),
        color: _color,
        percentOff: usesPercent ? _percent : null,
        amountOffFils: usesPercent ? null : fixed,
        endsAt: _template == 'limited_time' || _template == 'seasonal'
            ? DateTime.now().add(Duration(days: _days))
            : null,
        productIds: _selected.toList(),
      );
      if (mounted) context.pop();
    } catch (error) {
      if (mounted) {
        setState(() => _message = storeFailureText(context.l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!_resolved) {
      return MenuPage(
        title: l10n.storeAddOffer,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_store?.isExternal == true || _store == null) {
      return MenuPage(
        title: l10n.storeAddOffer,
        body: StoreEmpty(
          message: _store == null ? l10n.storeNoStore : l10n.storeExternalNote,
        ),
      );
    }
    return MenuPage(
      title: l10n.storeAddOffer,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _template,
            items: [
              DropdownMenuItem(
                value: 'percent',
                child: Text(l10n.storeOfferPercent),
              ),
              DropdownMenuItem(
                value: 'fixed',
                child: Text(l10n.storeOfferFixed),
              ),
              DropdownMenuItem(
                value: 'limited_time',
                child: Text(l10n.storeOfferLimited),
              ),
              DropdownMenuItem(
                value: 'featured',
                child: Text(l10n.storeOfferFeatured),
              ),
              DropdownMenuItem(
                value: 'new_arrival',
                child: Text(l10n.storeOfferNew),
              ),
              DropdownMenuItem(
                value: 'seasonal',
                child: Text(l10n.storeOfferSeasonal),
              ),
            ],
            onChanged: (value) =>
                setState(() => _template = value ?? 'percent'),
          ),
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.storeName),
          ),
          TextField(
            controller: _body,
            decoration: InputDecoration(labelText: l10n.storeDescription),
          ),
          if (_template == 'fixed' || _template == 'limited_time')
            TextField(
              controller: _amount,
              decoration: InputDecoration(labelText: l10n.storePrice),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            )
          else
            Slider(
              value: _percent.toDouble(),
              min: 1,
              max: 90,
              divisions: 89,
              label: '$_percent%',
              onChanged: (value) => setState(() => _percent = value.round()),
            ),
          Text(l10n.storeExpiredHidden),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final hex in storeThemeChoices)
                ChoiceChip(
                  label: Text(hex),
                  selected: _color == hex,
                  onSelected: (_) => setState(() => _color = hex),
                ),
            ],
          ),
          for (final product in _products)
            CheckboxListTile(
              value: _selected.contains(product.id),
              onChanged: (checked) => setState(() {
                if (checked == true) {
                  _selected.add(product.id);
                } else {
                  _selected.remove(product.id);
                }
              }),
              title: Text(product.title),
            ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(l10n.storeSave),
          ),
          if (_message != null) Text(_message!),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.store});

  final DigitalStore store;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final color = storeColor(store.themeColor);
    final logo = AppScope.of(context).storeRepository.imageUrl(store.logoPath);
    final status = store.status == 'active'
        ? (store.isOpen ? l10n.storeOpen : l10n.storeClosed)
        : store.status;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (store.logoPath == null)
          StoreMark(name: store.name, color: color, size: 64)
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Image.network(
              logo,
              width: 64,
              height: 64,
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
              const SizedBox(height: 4),
              Text(status, style: Theme.of(context).textTheme.bodyMedium),
              Text(
                store.isExternal
                    ? l10n.storeTypeExternal
                    : l10n.storeTypeInternal,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, this.note});

  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: 160,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(note!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
