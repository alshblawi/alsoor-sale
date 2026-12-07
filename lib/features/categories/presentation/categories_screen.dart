import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../ads/presentation/widgets/advertising_banner_section.dart';
import '../data/category_image_catalog.dart';
import '../../home/data/remote_config.dart';
import 'widgets/category_tile.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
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
  }

  @override
  void dispose() {
    _remote?.removeListener(_onRemote);
    super.dispose();
  }

  void _onRemote() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await Future.wait([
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
    final hidden = _remote?.config.hiddenCategorySlugs ?? const <String>{};
    final theme = Theme.of(context);
    final padding = context.contentPadding;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: theme.colorScheme.onSurface,
        backgroundColor: theme.colorScheme.surface,
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: pageRefreshPhysics,
            slivers: [
              SliverPadding(
                padding: padding.copyWith(top: AppSpacing.lg),
                sliver: const SliverToBoxAdapter(
                  child: AdvertisingBannerSection(onCategories: true),
                ),
              ),
              SliverPadding(
                padding: padding.copyWith(
                  top: AppSpacing.xs,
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
