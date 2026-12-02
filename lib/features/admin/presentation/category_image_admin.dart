import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../categories/domain/category_icon_rule.dart';
import '../../categories/domain/category_image_rules.dart';
import '../data/admin_repository.dart';

typedef CategoryImagePicker =
    Future<({Uint8List bytes, String mime})?> Function();

/// Searchable category-image desk. Only the admin dashboard opens this page.
class CategoryImageAdminPage extends StatefulWidget {
  const CategoryImageAdminPage({super.key});

  /// Test hook. Production uses the gallery picker.
  static CategoryImagePicker? debugPick;

  @override
  State<CategoryImageAdminPage> createState() => _CategoryImageAdminPageState();
}

class _CategoryImageAdminPageState extends State<CategoryImageAdminPage> {
  final _query = TextEditingController();
  Future<List<CategoryImageRecord>>? _load;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _load = AppScope.of(context).adminRepository.fetchCategoryImages();
    });
  }

  Future<void> _edit(CategoryImageRecord category) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => CategoryImageEditor(
        category: category,
        pickImage: CategoryImageAdminPage.debugPick ?? _pickFromGallery,
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.adminCategoryImageSaved)),
      );
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return MenuPage(
      title: l10n.adminCategoryImages,
      body: FutureBuilder<List<CategoryImageRecord>>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                key: Key('admin-category-images-loading'),
              ),
            );
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is AccountFailure
                ? accountFailureMessage(l10n, error)
                : l10n.adminCategoryImageInvalid;
            return Center(child: Text(message));
          }
          final rows = _visible(snapshot.data ?? const [], _query.text);
          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              TextField(
                key: const Key('admin-category-image-search'),
                controller: _query,
                decoration: InputDecoration(hintText: l10n.adminSearch),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (rows.isEmpty)
                Text(l10n.adminCategoryImageEmpty)
              else
                for (final row in rows) _row(context, row, arabic),
            ],
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, CategoryImageRecord row, bool arabic) {
    final child = row.parentId != null;
    final title = arabic ? row.nameAr : row.nameEn;
    final parent = row.parentName.isEmpty ? row.slug : row.parentName;
    return ListTile(
      key: Key('admin-category-image-${row.slug}'),
      contentPadding: EdgeInsetsDirectional.only(start: child ? 28 : 0),
      leading: _mark(row, 48),
      title: Text(title),
      subtitle: Text(child ? '$parent · ${row.slug}' : row.slug),
      trailing: IconButton(
        key: Key('admin-category-image-edit-${row.slug}'),
        onPressed: () => _edit(row),
        icon: const Icon(Icons.image_outlined),
      ),
    );
  }
}

class CategoryImageEditor extends StatefulWidget {
  const CategoryImageEditor({
    super.key,
    required this.category,
    required this.pickImage,
  });

  final CategoryImageRecord category;
  final CategoryImagePicker pickImage;

  @override
  State<CategoryImageEditor> createState() => _CategoryImageEditorState();
}

class _CategoryImageEditorState extends State<CategoryImageEditor> {
  Uint8List? _bytes;
  String? _mime;
  String? _error;
  var _busy = false;

  Future<void> _choose() async {
    final picked = await widget.pickImage();
    if (!mounted || picked == null) return;
    final issue = categoryImageIssue(
      bytes: picked.bytes.length,
      mime: picked.mime,
    );
    setState(() {
      if (issue != null) {
        _bytes = null;
        _mime = null;
        _error = context.l10n.adminCategoryImageInvalid;
      } else {
        _bytes = picked.bytes;
        _mime = picked.mime;
        _error = null;
      }
    });
  }

  Future<void> _save() async {
    final bytes = _bytes;
    final mime = _mime;
    if (bytes == null || mime == null) return;
    await _run(() {
      return AppScope.of(context).adminRepository.saveCategoryImage(
        categoryId: widget.category.id,
        bytes: bytes,
        mime: mime,
      );
    });
  }

  Future<void> _restore() {
    return _run(() {
      return AppScope.of(
        context,
      ).adminRepository.restoreCategoryImage(categoryId: widget.category.id);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final title = arabic ? widget.category.nameAr : widget.category.nameEn;
    return AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.adminCategoryImageCurrent),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              key: const Key('admin-category-image-preview'),
              height: 160,
              child: ClipRRect(
                borderRadius: AppRadii.lgAll,
                child: _bytes != null
                    ? Image.memory(
                        _bytes!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      )
                    : _mark(widget.category, 160),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                key: const Key('admin-category-image-error'),
                style: TextStyle(color: context.palette.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('admin-category-image-choose'),
          onPressed: _busy ? null : _choose,
          child: Text(l10n.adminCategoryImageChoose),
        ),
        if (widget.category.imagePath != null)
          TextButton(
            key: const Key('admin-category-image-restore'),
            onPressed: _busy ? null : _restore,
            child: Text(l10n.adminCategoryImageRestore),
          ),
        TextButton(
          key: const Key('admin-category-image-save'),
          onPressed: _busy || _bytes == null ? null : _save,
          child: _busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.adminCategoryImageSave),
        ),
      ],
    );
  }
}

Widget _mark(CategoryImageRecord category, double size) {
  if (categoryUsesSharedOtherIcon(
    slug: category.slug,
    nameEn: category.nameEn,
    nameAr: category.nameAr,
  )) {
    return Image.asset(
      categoryOtherIconAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
  return _preview(category.imageUrl, size);
}

Widget _preview(String? url, double size) {
  if (url == null || url.isEmpty) {
    return ColoredBox(
      color: const Color(0x11000000),
      child: Icon(Icons.hide_image_outlined, size: size * 0.4),
    );
  }
  return Image.network(
    url,
    width: size,
    height: size,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) =>
        Icon(Icons.broken_image_outlined, size: size * 0.4),
  );
}

List<CategoryImageRecord> visibleCategoryImages(
  List<CategoryImageRecord> rows,
  String query,
) {
  final needle = query.trim().toLowerCase();
  bool matches(CategoryImageRecord row) {
    if (needle.isEmpty) return true;
    return row.nameEn.toLowerCase().contains(needle) ||
        row.nameAr.toLowerCase().contains(needle) ||
        row.slug.toLowerCase().contains(needle) ||
        row.parentName.toLowerCase().contains(needle);
  }

  final filtered = rows.where(matches).toList();
  final parents = [
    for (final row in filtered)
      if (row.parentId == null) row,
  ];
  final children = [
    for (final row in filtered)
      if (row.parentId != null) row,
  ];
  final byParent = <String, List<CategoryImageRecord>>{};
  for (final child in children) {
    byParent.putIfAbsent(child.parentId!, () => []).add(child);
  }
  final parentIds = parents.map((row) => row.id).toSet();
  return [
    for (final parent in parents) ...[parent, ...?byParent[parent.id]],
    for (final child in children)
      if (!parentIds.contains(child.parentId)) child,
  ];
}

List<CategoryImageRecord> _visible(
  List<CategoryImageRecord> rows,
  String query,
) => visibleCategoryImages(rows, query);

Future<({Uint8List bytes, String mime})?> _pickFromGallery() async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (file == null) return null;
  final mime = categoryImageMimeForName(file.name);
  if (mime == null) {
    return (bytes: Uint8List(0), mime: 'application/octet-stream');
  }
  return (bytes: await file.readAsBytes(), mime: mime);
}
