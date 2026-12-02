import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../data/admin_repository.dart';

/// Lifetime and current counts. The existing statistics call still requires a
/// window, and none of the numbers shown here are taken from that window.
class AdminStatisticsScreen extends StatefulWidget {
  const AdminStatisticsScreen({super.key});

  @override
  State<AdminStatisticsScreen> createState() => _AdminStatisticsScreenState();
}

class _AdminStatisticsScreenState extends State<AdminStatisticsScreen> {
  Future<AdminStatistics>? _stats;
  AdminStatistics? _shown;
  final _open = <String>{};
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  Future<void> _reload() {
    final end = DateTime.now().toUtc();
    final stats = AppScope.of(context).adminRepository.statistics(
      from: end.subtract(const Duration(days: 1)),
      to: end,
    );
    setState(() {
      _stats = stats;
    });
    return stats.then((value) {
      if (mounted) setState(() => _shown = value);
    }, onError: (_) {});
  }

  void _toggle(String id) {
    setState(() {
      if (!_open.add(id)) _open.remove(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.adminStats,
      body: FutureBuilder<AdminStatistics>(
        future: _stats,
        builder: (context, snapshot) {
          final ready = snapshot.data ?? _shown;
          if (ready == null &&
              snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (ready == null) {
            final error = snapshot.error;
            final message = error is AccountFailure
                ? accountFailureMessage(l10n, error)
                : l10n.statsFailed;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(message, textAlign: TextAlign.center),
                    TextButton(onPressed: _reload, child: Text(l10n.authRetry)),
                  ],
                ),
              ),
            );
          }
          final stats = ready;
          final sections = <_Section>[
            _Section('users', l10n.adminUsers, Icons.groups_outlined, [
              _Metric(l10n.statsTotalUsers, stats.usersTotal),
              _Metric(l10n.statsVerifiedUsers, stats.usersVerified),
              _Metric(l10n.statsUnverifiedUsers, stats.usersUnverified),
            ]),
            _Section(
              'verification',
              l10n.statsVerification,
              Icons.verified_outlined,
              [
                _Metric(
                  l10n.statsVerificationRequests,
                  stats.verificationTotal,
                ),
                _Metric(
                  l10n.statsVerifiedIndividuals,
                  stats.verifiedIndividuals,
                ),
              ],
            ),
            _Section('listings', l10n.adminListings, Icons.grid_view_rounded, [
              _Metric(l10n.statsTotalListings, stats.listingsTotal),
              _Metric(l10n.statsActiveListings, stats.listingsActive),
            ]),
            _Section(
              'moderation',
              l10n.statsModeration,
              Icons.gavel_outlined,
              const [],
            ),
            _Section(
              'banners',
              l10n.adminBanners,
              Icons.view_carousel_outlined,
              [
                _Metric(l10n.statsTotalBanners, stats.bannersTotal),
                _Metric(l10n.statsActiveBanners, stats.bannersActive),
              ],
            ),
            _Section(
              'stories',
              l10n.statsStories,
              Icons.auto_stories_outlined,
              const [],
            ),
          ];
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [
                for (final section in sections) ...[
                  _ExpandableSection(
                    section: section,
                    expanded: _open.contains(section.id),
                    onTap: () => _toggle(section.id),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Section {
  const _Section(this.id, this.title, this.icon, this.metrics);

  final String id;
  final String title;
  final IconData icon;
  final List<_Metric> metrics;
}

class _Metric {
  const _Metric(this.label, this.value);

  final String label;
  final int? value;
}

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.section,
    required this.expanded,
    required this.onTap,
  });

  final _Section section;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        key: Key('stats-section-${section.id}'),
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.hairline),
            boxShadow: AppShadows.subtle,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(section.icon, color: palette.accent),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      section.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? (rtl ? -0.25 : 0.25) : 0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: palette.silver300,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: expanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: section.metrics.isEmpty
                            ? Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  l10n.statsSectionEmpty,
                                  key: Key('stats-empty-${section.id}'),
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: palette.textSecondary),
                                ),
                              )
                            : Column(
                                children: [
                                  for (final metric in section.metrics)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AppSpacing.xs,
                                      ),
                                      child: _MetricLine(metric: metric),
                                    ),
                                ],
                              ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine({required this.metric});

  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final missing = metric.value == null;
    return Container(
      key: Key('stats-metric-${metric.label}'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              metric.label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            missing ? context.l10n.statsMetricUnavailable : '${metric.value}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: missing ? palette.textSecondary : palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
