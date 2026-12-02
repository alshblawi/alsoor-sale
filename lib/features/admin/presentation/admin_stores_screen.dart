import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/presentation/menu_page.dart';
import '../../stores/domain/store_models.dart';
import '../../stores/presentation/store_widgets.dart';

class _StoreStatusChoices extends StatelessWidget {
  const _StoreStatusChoices({
    required this.published,
    required this.enabled,
    required this.publishedKey,
    required this.hiddenKey,
    required this.onChanged,
  });

  final bool published;
  final bool enabled;
  final Key publishedKey;
  final Key hiddenKey;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _StatusButton(
            buttonKey: publishedKey,
            label: l10n.storePublished,
            selected: published,
            selectedColor: AppColors.controlActive,
            onPressed: enabled ? () => onChanged(true) : null,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatusButton(
            buttonKey: hiddenKey,
            label: l10n.storeHidden,
            selected: !published,
            selectedColor: AppColors.controlActive,
            onPressed: enabled ? () => onChanged(false) : null,
          ),
        ),
      ],
    );
  }
}

class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.buttonKey,
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onPressed,
  });

  final Key buttonKey;
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).colorScheme;
    return FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: selected
            ? selectedColor
            : palette.surfaceContainerHighest,
        foregroundColor: selected ? Colors.white : palette.onSurface,
        elevation: 0,
      ),
      child: Text(label),
    );
  }
}

class AdminStoresScreen extends StatefulWidget {
  const AdminStoresScreen({super.key});

  @override
  State<AdminStoresScreen> createState() => _AdminStoresScreenState();
}

class _AdminStoresScreenState extends State<AdminStoresScreen> {
  final _name = TextEditingController();
  final _website = TextEditingController();
  Future<List<DigitalStore>>? _stores;
  Future<List<StoreReport>>? _reports;
  String? _editingId;
  String? _logoPath;
  Uint8List? _logoBytes;
  String? _logoType;
  var _published = true;
  var _busy = false;
  var _formOpen = false;
  var _ordering = false;
  var _filter = 'all';
  var _message = '';
  var _notice = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = AppScope.of(context).storeRepository;
    _stores ??= repository.adminStores();
    _reports ??= repository.reports();
  }

  @override
  void dispose() {
    _name.dispose();
    _website.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.categoryDigitalStores,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          if (_ordering)
            ..._orderEditor(context, l10n)
          else if (_formOpen)
            ..._form(context, l10n)
          else
            ..._directory(context, l10n),
        ],
      ),
    );
  }

  List<Widget> _form(BuildContext context, AppLocalizations l10n) {
    final logoUrl = AppScope.of(context).storeRepository.imageUrl(_logoPath);
    return [
      TextButton.icon(
        onPressed: _busy ? null : () => setState(() => _formOpen = false),
        icon: const Icon(Icons.arrow_back),
        label: Text(l10n.categoryDigitalStores),
      ),
      Text(
        _editingId == null
            ? (Localizations.localeOf(context).languageCode == 'ar'
                  ? 'إضافة متجر'
                  : 'Add store')
            : l10n.myAdsEdit,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      Text(l10n.storeName, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      TextField(
        key: const Key('admin-store-name'),
        controller: _name,
        enabled: !_busy,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(isDense: true),
      ),
      const SizedBox(height: 10),
      Text(l10n.storeLogo, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      if (_logoBytes != null || logoUrl.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 72,
                height: 72,
                child: _logoBytes != null
                    ? Image.memory(_logoBytes!, fit: BoxFit.cover)
                    : Image.network(logoUrl, fit: BoxFit.cover),
              ),
            ),
          ),
        ),
      OutlinedButton(
        key: const Key('admin-store-logo'),
        onPressed: _busy ? null : _pickLogo,
        child: Text(
          _logoBytes != null || (_logoPath?.isNotEmpty ?? false)
              ? l10n.storeLogo
              : l10n.storeLogoRequired,
        ),
      ),
      const SizedBox(height: 10),
      Text(l10n.storeWebsiteUrl, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      TextField(
        key: const Key('admin-store-website'),
        controller: _website,
        enabled: !_busy,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: const InputDecoration(isDense: true, hintText: 'https://'),
      ),
      const SizedBox(height: 10),
      Text(
        l10n.storeStatusLabel,
        style: Theme.of(context).textTheme.labelLarge,
      ),
      const SizedBox(height: 4),
      _StoreStatusChoices(
        published: _published,
        enabled: !_busy,
        publishedKey: const Key('admin-store-published'),
        hiddenKey: const Key('admin-store-hidden'),
        onChanged: (value) => setState(() => _published = value),
      ),
      const SizedBox(height: 12),
      FilledButton(
        key: const Key('admin-store-save'),
        onPressed: _busy ? null : _save,
        child: Text(l10n.storeSave),
      ),
      if (_editingId != null) ...[
        TextButton(
          onPressed: _busy ? null : () => _retire(_editingId!),
          child: Text(l10n.storeRemoveDirectory),
        ),
      ],
      if (_message.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _message,
            key: const Key('admin-store-error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ];
  }

  List<Widget> _orderEditor(BuildContext context, AppLocalizations l10n) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return [
      TextButton.icon(
        onPressed: _busy ? null : () => setState(() => _ordering = false),
        icon: const Icon(Icons.arrow_back),
        label: Text(l10n.categoryDigitalStores),
      ),
      Text(
        arabic ? 'ترتيب المتاجر' : 'Store Order',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (_notice.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_notice),
        ),
      if (_message.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 8),
      FutureBuilder<List<DigitalStore>>(
        future: _stores,
        builder: (context, snapshot) {
          final stores = [...(snapshot.data ?? const <DigitalStore>[])]
            ..sort(compareStoresByDisplayOrder);
          if (stores.isEmpty) return Text(l10n.storeDirectoryEmpty);
          return Column(
            children: [
              for (var index = 0; index < stores.length; index++)
                _StoreOrderRow(
                  key: ValueKey('store-order-${stores[index].id}'),
                  store: stores[index],
                  position: index + 1,
                  total: stores.length,
                  logoUrl: AppScope.of(context).storeRepository.imageUrl(
                    stores[index].logoPath,
                  ),
                  busy: _busy,
                  onSave: (position) => _moveStore(stores[index], position),
                ),
            ],
          );
        },
      ),
    ];
  }

  Future<void> _moveStore(DigitalStore store, int position) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = '';
      _notice = '';
    });
    final repository = AppScope.of(context).storeRepository;
    try {
      await repository.setStorePosition(storeId: store.id, position: position);
      if (!mounted) return;
      StoreDirectoryRefresh.bump();
      setState(() {
        _busy = false;
        _notice = context.l10n.storeUpdated;
        _stores = repository.adminStores();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = storeFailureText(context.l10n, error);
      });
    }
  }

  List<Widget> _directory(BuildContext context, AppLocalizations l10n) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              l10n.categoryDigitalStores,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          FilledButton(
            key: const Key('admin-store-add'),
            onPressed: _busy ? null : _beginCreate,
            child: Text(arabic ? '+ إضافة متجر' : '+ Add store'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          key: const Key('admin-store-order-open'),
          onPressed: _busy
              ? null
              : () => setState(() {
                  _ordering = true;
                  _stores = AppScope.of(context).storeRepository.adminStores();
                }),
          child: Text(arabic ? 'ترتيب المتاجر' : 'Store Order'),
        ),
      ),
      if (_notice.isNotEmpty) ...[
        const SizedBox(height: 8),
        DecoratedBox(
          key: const Key('admin-store-notice'),
          decoration: BoxDecoration(
            color: const Color(0xFF1B7F3A),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              _notice,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
      if (_message.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _message,
            key: const Key('admin-store-error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        children: [
          for (final item in [
            ('all', arabic ? 'الكل' : 'All'),
            ('published', arabic ? 'المنشورة' : 'Published'),
            ('hidden', arabic ? 'المخفية' : 'Hidden'),
          ])
            ChoiceChip(
              key: Key('admin-store-filter-${item.$1}'),
              label: Text(item.$2),
              selected: _filter == item.$1,
              onSelected: (_) => setState(() => _filter = item.$1),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<DigitalStore>>(
        future: _stores,
        builder: (context, snapshot) {
          final stores = [
            for (final store in snapshot.data ?? const <DigitalStore>[])
              if (_matches(store)) store,
          ]..sort(compareStoresByDisplayOrder);
          if (stores.isEmpty) {
            return Text(l10n.storeDirectoryEmpty);
          }
          return Column(
            children: [
              for (final store in stores)
                _StoreCard(
                  store: store,
                  logoUrl: AppScope.of(
                    context,
                  ).storeRepository.imageUrl(store.logoPath),
                  busy: _busy,
                  onEdit: () => _edit(store),
                  onPublished: (value) => _setPublished(store, value),
                  onDelete: () => _delete(store),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      Text(l10n.storeReports, style: Theme.of(context).textTheme.titleSmall),
      FutureBuilder<List<StoreReport>>(
        future: _reports,
        builder: (context, snapshot) {
          final reports = snapshot.data ?? const <StoreReport>[];
          return Column(
            children: [
              for (final report in reports)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(report.reason),
                  subtitle: Text(report.status),
                  trailing: TextButton(
                    onPressed: () async {
                      await AppScope.of(context).storeRepository.reviewReport(
                        reportId: report.id,
                        status: 'reviewed',
                      );
                      if (!context.mounted) return;
                      setState(() {
                        _reports = AppScope.of(
                          context,
                        ).storeRepository.reports();
                      });
                    },
                    child: Text(l10n.storeReports),
                  ),
                ),
            ],
          );
        },
      ),
    ];
  }

  bool _matches(DigitalStore store) {
    final published = store.status == 'active';
    return switch (_filter) {
      'published' => published,
      'hidden' => !published,
      _ => true,
    };
  }

  void _beginCreate() {
    setState(() {
      _formOpen = true;
      _editingId = null;
      _name.clear();
      _website.clear();
      _published = true;
      _logoPath = null;
      _logoBytes = null;
      _logoType = null;
      _message = '';
      _notice = '';
    });
  }

  void _edit(DigitalStore store) {
    setState(() {
      _formOpen = true;
      _editingId = store.id;
      _name.text = store.name;
      _website.text = store.websiteUrl ?? '';
      _published = store.status == 'active';
      _logoPath = store.logoPath;
      _logoBytes = null;
      _logoType = null;
      _message = '';
      _notice = '';
    });
  }

  Future<void> _pickLogo() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    final type = _imageType(file);
    if (!mounted) return;
    final l10n = context.l10n;
    if (type == null || bytes.isEmpty || bytes.length > 8 * 1024 * 1024) {
      setState(() => _message = l10n.storeLogoInvalid);
      return;
    }
    final choice = await showStoreLogoChoice(context, bytes, contentType: type);
    if (!mounted || choice == null) return;
    setState(() {
      _logoBytes = choice.bytes;
      _logoType = choice.contentType;
      _message = '';
    });
  }

  String? _imageType(XFile file) {
    final mime = file.mimeType?.toLowerCase();
    if (mime == 'image/jpeg' || mime == 'image/png' || mime == 'image/webp') {
      return mime;
    }
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
    return null;
  }

  Future<void> _setPublished(DigitalStore store, bool published) async {
    if (_busy || (store.status == 'active') == published) return;
    setState(() {
      _busy = true;
      _message = '';
      _notice = '';
    });
    final repository = AppScope.of(context).storeRepository;
    try {
      await repository.saveExternalStore(
        id: store.id,
        name: store.name,
        websiteUrl: store.websiteUrl ?? '',
        published: published,
        displayOrder: store.displayOrder,
        logoPath: store.logoPath,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = context.l10n.storeUpdated;
        _stores = repository.adminStores();
        if (_editingId == store.id) _published = published;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = storeFailureText(context.l10n, error);
      });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    final l10n = context.l10n;
    if (_logoBytes == null && (_logoPath == null || _logoPath!.isEmpty)) {
      setState(() {
        _message = l10n.storeLogoRequired;
        _notice = '';
      });
      return;
    }
    final creating = _editingId == null;
    setState(() {
      _busy = true;
      _message = '';
      _notice = '';
    });
    final repository = AppScope.of(context).storeRepository;
    try {
      await repository.saveExternalStore(
        id: _editingId,
        name: _name.text,
        websiteUrl: _website.text,
        published: _published,
        displayOrder: 0,
        logoBytes: _logoBytes,
        logoContentType: _logoType,
        logoPath: _logoPath,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formOpen = false;
        _notice = creating ? l10n.storeCreated : l10n.storeUpdated;
        _stores = repository.adminStores();
        _editingId = null;
        _logoBytes = null;
        _logoPath = null;
        _published = true;
        _name.clear();
        _website.clear();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = storeFailureText(l10n, error);
      });
    }
  }

  Future<void> _delete(DigitalStore store) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          key: const Key('admin-store-delete-dialog'),
          title: Text(l10n.storeDeletePermanentTitle),
          content: Text(l10n.storeDeletePermanentBody),
          actions: [
            TextButton(
              key: const Key('admin-store-delete-cancel'),
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.authCancel),
            ),
            FilledButton(
              key: const Key('admin-store-delete-confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.storeDeletePermanentConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _message = '';
      _notice = '';
    });
    final repository = AppScope.of(context).storeRepository;
    try {
      await repository.deleteStore(store.id);
      if (!mounted) return;
      StoreDirectoryRefresh.bump();
      setState(() {
        _busy = false;
        _stores = repository.adminStores();
        if (_editingId == store.id) {
          _formOpen = false;
          _editingId = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = storeFailureText(context.l10n, error);
      });
    }
  }

  Future<void> _retire(String id) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = '';
    });
    final repository = AppScope.of(context).storeRepository;
    try {
      await repository.retireExternalStore(id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formOpen = false;
        _message = context.l10n.storeRemoveDirectory;
        _stores = repository.adminStores();
        _editingId = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = storeFailureText(context.l10n, error);
      });
    }
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.store,
    required this.logoUrl,
    required this.busy,
    required this.onEdit,
    required this.onPublished,
    required this.onDelete,
  });

  final DigitalStore store;
  final String logoUrl;
  final bool busy;
  final VoidCallback onEdit;
  final ValueChanged<bool> onPublished;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final published = store.status == 'active';
    final statusColor = published
        ? const Color(0xFF1B7F3A)
        : const Color(0xFFC62828);
    return Card(
      key: Key('admin-store-${store.slug}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: logoUrl.isEmpty
                        ? const ColoredBox(
                            color: Color(0xFFE6E6EB),
                            child: Icon(Icons.storefront_outlined),
                          )
                        : Image.network(logoUrl, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        store.websiteUrl ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                      ),
                      Text(
                        published ? l10n.storePublished : l10n.storeHidden,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : onEdit,
                  child: Text(l10n.myAdsEdit),
                ),
                TextButton(
                  key: Key(
                    published
                        ? 'admin-store-status-hidden-${store.id}'
                        : 'admin-store-status-published-${store.id}',
                  ),
                  onPressed: busy ? null : () => onPublished(!published),
                  child: Text(
                    published ? l10n.storeHidden : l10n.storePublished,
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: Key('admin-store-delete-${store.id}'),
                onPressed: busy ? null : onDelete,
                child: Text(l10n.storeDeletePermanent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StoreLogoChoice {
  const StoreLogoChoice({required this.bytes, required this.contentType});

  final Uint8List bytes;
  final String contentType;
}

/// Lets an administrator keep the selected file or crop a square from it.
/// Cancel leaves the saved logo unchanged.
Future<StoreLogoChoice?> showStoreLogoChoice(
  BuildContext context,
  Uint8List bytes, {
  required String contentType,
}) {
  return showDialog<StoreLogoChoice>(
    context: context,
    builder: (context) =>
        _StoreLogoChoiceDialog(bytes: bytes, contentType: contentType),
  );
}

class _StoreLogoChoiceDialog extends StatefulWidget {
  const _StoreLogoChoiceDialog({
    required this.bytes,
    required this.contentType,
  });

  final Uint8List bytes;
  final String contentType;

  @override
  State<_StoreLogoChoiceDialog> createState() => _StoreLogoChoiceDialogState();
}

class _StoreLogoChoiceDialogState extends State<_StoreLogoChoiceDialog> {
  var _scale = 1.0;
  var _alignX = 0.5;
  var _alignY = 0.5;
  var _busy = false;

  Future<void> _crop() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final cropped = await cropStoreLogoBytes(
        widget.bytes,
        scale: _scale,
        alignX: _alignX,
        alignY: _alignY,
      );
      if (!mounted) return;
      Navigator.pop(
        context,
        StoreLogoChoice(bytes: cropped, contentType: 'image/png'),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: const Key('admin-store-logo-crop'),
      title: Text(l10n.storeLogoCropTitle),
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 220,
                height: 220,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _alignX = (_alignX - details.delta.dx / 220).clamp(
                        0.0,
                        1.0,
                      );
                      _alignY = (_alignY - details.delta.dy / 220).clamp(
                        0.0,
                        1.0,
                      );
                    });
                  },
                  child: Transform.scale(
                    scale: _scale,
                    child: Image.memory(
                      widget.bytes,
                      fit: BoxFit.cover,
                      alignment: Alignment(_alignX * 2 - 1, _alignY * 2 - 1),
                    ),
                  ),
                ),
              ),
            ),
            Slider(
              key: const Key('admin-store-logo-zoom'),
              min: 1,
              max: 3,
              value: _scale,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _scale = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.authCancel),
        ),
        TextButton(
          key: const Key('admin-store-logo-original'),
          onPressed: _busy
              ? null
              : () => Navigator.pop(
                  context,
                  StoreLogoChoice(
                    bytes: widget.bytes,
                    contentType: widget.contentType,
                  ),
                ),
          child: Text(l10n.storeLogoUseOriginal),
        ),
        FilledButton(
          key: const Key('admin-store-logo-crop-apply'),
          onPressed: _busy ? null : _crop,
          child: Text(l10n.storeLogoCrop),
        ),
      ],
    );
  }
}

class _StoreOrderRow extends StatefulWidget {
  const _StoreOrderRow({
    super.key,
    required this.store,
    required this.position,
    required this.total,
    required this.logoUrl,
    required this.busy,
    required this.onSave,
  });

  final DigitalStore store;
  final int position;
  final int total;
  final String logoUrl;
  final bool busy;
  final Future<void> Function(int position) onSave;

  @override
  State<_StoreOrderRow> createState() => _StoreOrderRowState();
}

class _StoreOrderRowState extends State<_StoreOrderRow> {
  late final TextEditingController _position;

  @override
  void initState() {
    super.initState();
    _position = TextEditingController(text: '${widget.position}');
  }

  @override
  void didUpdateWidget(_StoreOrderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.position != widget.position &&
        _position.text == '${oldWidget.position}') {
      _position.text = '${widget.position}';
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 48,
              height: 48,
              child: widget.logoUrl.isEmpty
                  ? const ColoredBox(color: Color(0xFFE6E6E6))
                  : Image.network(widget.logoUrl, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  arabic
                      ? 'الموضع ${widget.position}'
                      : 'Position ${widget.position}',
                ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            child: TextField(
              key: Key('admin-store-position-${widget.store.id}'),
              controller: _position,
              enabled: !widget.busy,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              decoration: const InputDecoration(isDense: true),
            ),
          ),
          TextButton(
            key: Key('admin-store-position-save-${widget.store.id}'),
            onPressed: widget.busy
                ? null
                : () {
                    final position = int.tryParse(_position.text.trim());
                    if (position == null ||
                        position < 1 ||
                        position > widget.total) {
                      return;
                    }
                    widget.onSave(position);
                  },
            child: Text(arabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }
}
