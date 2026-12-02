import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../ads/domain/ad.dart';
import '../../ads/presentation/widgets/ad_card.dart';

/// Listings this person opened, newest first. Unavailable ads are omitted.
class RecentlyViewedScreen extends StatefulWidget {
  const RecentlyViewedScreen({super.key});

  @override
  State<RecentlyViewedScreen> createState() => _RecentlyViewedScreenState();
}

class _RecentlyViewedScreenState extends State<RecentlyViewedScreen> {
  Future<List<Ad>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<Ad>> _load() async {
    final scope = AppScope.of(context);
    final history = scope.viewHistory;
    if (history == null) return const [];
    final ads = <Ad>[];
    for (final entry in history.entries) {
      final ad = await scope.adsRepository.fetchById(entry.id);
      if (ad != null) ads.add(ad);
    }
    return ads;
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final history = AppScope.of(context).viewHistory;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recentlyViewed),
        actions: [
          if (history != null && history.entries.isNotEmpty)
            TextButton(
              key: const Key('recently-viewed-clear'),
              onPressed: () async {
                await history.clear();
                _reload();
              },
              child: Text(l10n.recentlyViewedClear),
            ),
        ],
      ),
      body: FutureBuilder<List<Ad>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }
          final ads = snapshot.data ?? const <Ad>[];
          if (ads.isEmpty) {
            return EmptyState(
              icon: Icons.history_rounded,
              title: l10n.recentlyViewed,
              message: l10n.recentlyViewedEmpty,
            );
          }
          return ListView.separated(
            padding: context.contentPadding.copyWith(
              top: AppSpacing.md,
              bottom: AppSpacing.xxl,
            ),
            itemCount: ads.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final ad = ads[index];
              return LayoutBuilder(
                builder: (context, constraints) {
                  final available = constraints.maxWidth;
                  final cardWidth = available >= Breakpoints.medium
                      ? math.min(available, 360).toDouble()
                      : available;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: AdCard(
                          ad: ad,
                          width: cardWidth,
                          caption: ad.category.label(l10n),
                          onTap: () =>
                              context.push(AppRoutes.listingPath(ad.id)),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          key: Key('recently-viewed-remove-${ad.id}'),
                          onPressed: () async {
                            await history?.remove(ad.id);
                            _reload();
                          },
                          child: Text(l10n.recentlyViewedRemove),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
