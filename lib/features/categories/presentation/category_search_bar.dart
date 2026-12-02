import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../domain/ad_category.dart';
import '../domain/ad_subcategory.dart';

/// Homepage search field, scoped to the category that is open.
class CategorySearchBar extends StatefulWidget {
  const CategorySearchBar({
    super.key,
    this.query = '',
    this.slug,
    this.onSubmit,
  });

  /// Text already applied to this category.
  final String query;

  /// Category or subcategory whose listings the search stays inside.
  ///
  /// Used when [onSubmit] is null. The bar then opens that category feed.
  final String? slug;

  /// Filters the current page. Hubs leave this null and open the feed.
  final ValueChanged<String>? onSubmit;

  @override
  State<CategorySearchBar> createState() => _CategorySearchBarState();
}

class _CategorySearchBarState extends State<CategorySearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.query,
  );

  @override
  void didUpdateWidget(CategorySearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query && _controller.text != widget.query) {
      _controller.text = widget.query;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final text = value.trim();
    final submit = widget.onSubmit;
    if (submit != null) {
      submit(text);
      return;
    }
    final slug = widget.slug;
    if (slug == null || slug.isEmpty || text.isEmpty) return;
    final main = AdCategory.fromSlug(slug);
    if (main != null) {
      context.push(AppRoutes.categoryFeed(slug, query: text));
      return;
    }
    final parent = AdSubcategory.parentOf(slug)?.slug ?? slug;
    context.push(
      AppRoutes.categoryFeed(parent, subcategory: slug, query: text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppSearchField(
      key: const Key('category-search'),
      hintText: context.l10n.searchHint,
      controller: _controller,
      prominent: true,
      radius: BorderRadius.circular(34),
      borderColor: dark
          ? context.palette.silver200
          : const Color(0xFFE6E6E6),
      shadows: const [
        BoxShadow(
          color: Color(0x14001A33),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
        BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
      ],
      onChanged: (_) => setState(() {}),
      onSubmitted: _submit,
      trailing: _controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: context.l10n.clearSearch,
              onPressed: () {
                _controller.clear();
                setState(() {});
                widget.onSubmit?.call('');
              },
              icon: const Icon(Icons.close_rounded),
            ),
    );
  }
}
