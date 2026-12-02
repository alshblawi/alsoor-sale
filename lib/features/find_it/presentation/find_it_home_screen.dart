import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../data/find_it_repository.dart';
import '../domain/find_it_models.dart';
import 'find_it_widgets.dart';

class FindItHomeScreen extends StatefulWidget {
  const FindItHomeScreen({super.key});

  @override
  State<FindItHomeScreen> createState() => _FindItHomeScreenState();
}

class _FindItHomeScreenState extends State<FindItHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  StreamSubscription<void>? _changes;
  Timer? _refreshTimer;
  var _started = false;
  BuyerRequestStatus? _filter;
  var _loadingMine = true;
  var _loadingMatch = true;
  var _loadingMoreMine = false;
  var _loadingMoreMatch = false;
  Object? _mineError;
  Object? _matchError;
  List<BuyerRequest> _mine = const [];
  List<BuyerRequest> _match = const [];
  var _mineHasMore = false;
  var _matchHasMore = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _changes?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _sync() {
    if (!mounted) return;
    final signedIn = AppScope.of(context).authController.isSignedIn;
    if (!signedIn) {
      _started = false;
      return;
    }
    if (_started) return;
    _started = true;
    _changes = AppScope.of(context).findItRepository.watchChanges().listen((_) {
      _refreshTimer?.cancel();
      _refreshTimer = Timer(const Duration(milliseconds: 400), () {
        if (!mounted || _loadingMine || _loadingMatch) return;
        _reload();
      });
    });
    _reload();
  }

  Future<void> _reload() async {
    final repository = AppScope.of(context).findItRepository;
    setState(() {
      _loadingMine = true;
      _loadingMatch = true;
      _mineError = null;
      _matchError = null;
    });
    await Future.wait([
      _loadMine(repository, reset: true),
      _loadMatch(repository, reset: true),
    ]);
  }

  Future<void> _loadMine(
    FindItRepository repository, {
    required bool reset,
  }) async {
    try {
      final page = await repository.listMyRequests(
        status: _filter,
        offset: reset ? 0 : _mine.length,
      );
      if (!mounted) return;
      setState(() {
        _mine = reset ? page : [..._mine, ...page];
        _mineHasMore = page.length >= 20;
        _loadingMine = false;
        _loadingMoreMine = false;
        _mineError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMine = false;
        _loadingMoreMine = false;
        if (reset || _mine.isEmpty) _mineError = error;
      });
      if (!reset && _mine.isNotEmpty && mounted) {
        showFindItMessage(context, context.l10n.findItUnknown);
      }
    }
  }

  Future<void> _loadMatch(
    FindItRepository repository, {
    required bool reset,
  }) async {
    try {
      final page = await repository.listMatchingRequests(
        offset: reset ? 0 : _match.length,
      );
      if (!mounted) return;
      setState(() {
        _match = reset ? page : [..._match, ...page];
        _matchHasMore = page.length >= 20;
        _loadingMatch = false;
        _loadingMoreMatch = false;
        _matchError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMatch = false;
        _loadingMoreMatch = false;
        if (reset || _match.isEmpty) _matchError = error;
      });
    }
  }

  Future<void> _openCreate() async {
    final saved = await context.push<bool>(AppRoutes.findItCreate);
    if (saved == true && mounted) {
      showFindItMessage(context, context.l10n.findItCreated);
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    return FindItSignedIn(
      returnPath: AppRoutes.findIt,
      child: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          if (auth.isSignedIn && !_started) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
          }
          final l10n = context.l10n;
          final restricted = auth.profile?.isRestricted == true;
          return Scaffold(
            key: const Key('find-it-home'),
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: const AppBackButton(),
              title: Text(l10n.findItTitle),
              actions: [
                if (!restricted)
                  IconButton(
                    key: const Key('find-it-create'),
                    tooltip: l10n.findItCreate,
                    onPressed: _openCreate,
                    icon: const Icon(Icons.add_rounded),
                  ),
              ],
              bottom: TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(
                    key: const Key('find-it-tab-mine'),
                    text: l10n.findItMyRequests,
                  ),
                  Tab(
                    key: const Key('find-it-tab-matching'),
                    text: l10n.findItMatching,
                  ),
                ],
              ),
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (restricted)
                  Material(
                    color: context.palette.error.withValues(alpha: 0.12),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(l10n.findItRestricted),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _RequestPage(
                        loading: _loadingMine,
                        loadingMore: _loadingMoreMine,
                        error: _mineError,
                        items: _mine,
                        hasMore: _mineHasMore,
                        emptyTitle: l10n.findItEmptyMineTitle,
                        emptyMessage: l10n.findItEmptyMineMessage,
                        emptyKey: const Key('find-it-empty-mine'),
                        emptyAction: restricted ? null : l10n.findItCreate,
                        onEmptyAction: restricted ? null : _openCreate,
                        onRefresh: () => _loadMine(
                          AppScope.of(context).findItRepository,
                          reset: true,
                        ),
                        onRetry: () => _loadMine(
                          AppScope.of(context).findItRepository,
                          reset: true,
                        ),
                        onLoadMore: () {
                          setState(() => _loadingMoreMine = true);
                          _loadMine(
                            AppScope.of(context).findItRepository,
                            reset: false,
                          );
                        },
                        header: _StatusFilters(
                          selected: _filter,
                          onSelected: (status) {
                            setState(() => _filter = status);
                            _loadMine(
                              AppScope.of(context).findItRepository,
                              reset: true,
                            );
                          },
                        ),
                      ),
                      _RequestPage(
                        loading: _loadingMatch,
                        loadingMore: _loadingMoreMatch,
                        error: _matchError,
                        items: _match,
                        hasMore: _matchHasMore,
                        emptyTitle: l10n.findItEmptyMatchingTitle,
                        emptyMessage: l10n.findItEmptyMatchingMessage,
                        emptyKey: const Key('find-it-empty-matching'),
                        onRefresh: () => _loadMatch(
                          AppScope.of(context).findItRepository,
                          reset: true,
                        ),
                        onRetry: () => _loadMatch(
                          AppScope.of(context).findItRepository,
                          reset: true,
                        ),
                        onLoadMore: () {
                          setState(() => _loadingMoreMatch = true);
                          _loadMatch(
                            AppScope.of(context).findItRepository,
                            reset: false,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusFilters extends StatelessWidget {
  const _StatusFilters({required this.selected, required this.onSelected});

  final BuyerRequestStatus? selected;
  final ValueChanged<BuyerRequestStatus?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final choices = <(BuyerRequestStatus?, String)>[
      (null, l10n.findItStatusAll),
      (BuyerRequestStatus.open, l10n.findItStatusOpen),
      (BuyerRequestStatus.closed, l10n.findItStatusClosed),
      (BuyerRequestStatus.expired, l10n.findItStatusExpired),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          for (final choice in choices) ...[
            ChoiceChip(
              key: Key('find-it-filter-${choice.$1?.wire ?? 'all'}'),
              label: Text(choice.$2),
              selected: selected == choice.$1,
              onSelected: (_) => onSelected(choice.$1),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _RequestPage extends StatelessWidget {
  const _RequestPage({
    required this.loading,
    required this.loadingMore,
    required this.error,
    required this.items,
    required this.hasMore,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyKey,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    this.header,
    this.emptyAction,
    this.onEmptyAction,
  });

  final bool loading;
  final bool loadingMore;
  final Object? error;
  final List<BuyerRequest> items;
  final bool hasMore;
  final String emptyTitle;
  final String emptyMessage;
  final Key emptyKey;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final Widget? header;
  final String? emptyAction;
  final VoidCallback? onEmptyAction;

  @override
  Widget build(BuildContext context) {
    if (loading && items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(key: Key('find-it-loading')),
      );
    }
    if (error != null && items.isEmpty) {
      return FindItFailureView(
        key: const Key('find-it-retry'),
        failure: error!,
        onRetry: onRetry,
      );
    }
    final l10n = context.l10n;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: pageRefreshPhysics,
        padding: context.contentPadding.copyWith(
          top: AppSpacing.md,
          bottom: AppSpacing.xxl,
        ),
        children: [
          ?header,
          if (items.isEmpty)
            EmptyState(
              key: emptyKey,
              icon: Icons.travel_explore_rounded,
              title: emptyTitle,
              message: emptyMessage,
              actionLabel: emptyAction,
              onAction: onEmptyAction,
            )
          else
            for (final request in items)
              FindItRequestTile(
                request: request,
                onTap: () =>
                    context.push(AppRoutes.findItRequestPath(request.id)),
              ),
          if (hasMore)
            Align(
              child: loadingMore
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: CircularProgressIndicator(),
                    )
                  : TextButton(
                      key: const Key('find-it-load-more'),
                      onPressed: onLoadMore,
                      child: Text(l10n.findItLoadMore),
                    ),
            ),
        ],
      ),
    );
  }
}
