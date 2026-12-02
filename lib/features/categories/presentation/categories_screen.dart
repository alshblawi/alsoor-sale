import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/layout/website_chrome.dart';
import '../data/category_image_catalog.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../home/data/remote_config.dart';
import '../domain/ad_category.dart';
import '../domain/browse_preferences.dart';
import 'widgets/category_tile.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  String? _last;
  RemoteConfigController? _remote;
  var _refreshing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = AppScope.of(context).remoteConfig;
    if (!identical(_remote, next)) {
      _remote?.removeListener(_onRemote);
      _remote = next?..addListener(_onRemote);
    }
    _loadLast();
  }

  @override
  void dispose() {
    _remote?.removeListener(_onRemote);
    super.dispose();
  }

  void _onRemote() {
    if (mounted) setState(() {});
  }

  Future<void> _loadLast() async {
    try {
      final account = AppScope.of(context).authController.account?.id;
      final preferences = await SharedPreferences.getInstance();
      final slug = BrowsePreferences(preferences, account).lastCategory;
      if (!mounted || slug == _last) return;
      setState(() => _last = slug);
    } catch (error) {
      return;
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await Future.wait([
        _loadLast(),
        _remote?.refresh() ?? Future<void>.value(),
        CategoryImageCatalog.maybeOf(context)?.refresh(force: true) ??
            Future<void>.value(),
      ]);
    } finally {
      _refreshing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hidden = _remote?.config.hiddenCategorySlugs ?? const <String>{};
    final visibleCount = AdCategory.values
        .where((category) => !hidden.contains(category.slug))
        .length;
    final theme = Theme.of(context);
    final padding = context.contentPadding;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: WebsiteChrome.isEnabled(context)
            ? null
            : const AppBackButton(),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: theme.colorScheme.onSurface,
        backgroundColor: theme.colorScheme.surface,
        child: SafeArea(
          top: false,
          bottom: false,
          child: CustomScrollView(
            physics: pageRefreshPhysics,
            slivers: [
              SliverPadding(
                padding: padding.copyWith(top: AppSpacing.lg),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.categoriesTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.categoriesSubtitle(visibleCount),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (_last != null && AdCategory.fromSlug(_last!) != null)
                        Align(
                          alignment: AlignmentDirectional.center,
                          child: TextButton(
                            key: const Key('continue-browsing'),
                            onPressed: () =>
                                context.go(AppRoutes.category(_last!)),
                            child: Text(
                              '${l10n.continueBrowsing}: ${AdCategory.fromSlug(_last!)!.label(l10n)}',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: padding.copyWith(
                  top: AppSpacing.xl,
                  bottom: AppSpacing.xxxl,
                ),
                sliver: SliverCategoryGrid(
                  hiddenSlugs: hidden,
                  onSelected: (category) {
                    context.go(AppRoutes.category(category.slug));
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
