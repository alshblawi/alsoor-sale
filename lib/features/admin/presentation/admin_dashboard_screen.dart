import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../chats/domain/chat_models.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/library_screens.dart';
import '../../account/presentation/menu_page.dart';
import '../../home/application/recommended_rotation.dart';
import '../../account/presentation/support_screens.dart';
import '../../listings/domain/listing_models.dart';
import '../../location/application/browse_country.dart';
import '../data/admin_repository.dart';
import '../domain/announcement_audience.dart';
import '../../car_businesses/presentation/car_business_screens.dart';
import 'admin_stores_screen.dart';
import 'banner_editor.dart';
import 'category_image_admin.dart';
import '../../stories/presentation/admin_stories_screen.dart';
import '../../../shared/layout/page_scroll.dart';
import 'admin_review_history_screen.dart';
import 'admin_statistics_screen.dart';
import 'admin_users_screen.dart';
import 'fullscreen_ads_admin.dart';
import 'homepage_copy_admin.dart';
import 'remote_config_admin.dart';
import 'verification_requests_admin.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, this.section});

  final String? section;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<bool>? _gate;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _gate = AppScope.of(context).adminRepository.currentUserIsAdmin();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<bool>(
      future: _gate,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MenuPage(
            title: l10n.adminDashboard,
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data != true) {
          return MenuPage(
            title: l10n.adminDashboard,
            body: Center(child: Text(l10n.adminDenied)),
          );
        }
        final section = widget.section;
        if (section == null || section.isEmpty) {
          return _AdminHome(l10n: l10n);
        }
        if (section == 'category-images') {
          return const CategoryImageAdminPage();
        }
        if (section == 'verification-requests') {
          return const VerificationRequestsAdminPage();
        }
        if (section == 'advertising') {
          return MenuPage(
            title: l10n.adminAdvertisingInquiries,
            body: const SupportInbox(kind: SupportDeskKind.advertising),
          );
        }
        if (section == 'support') {
          return MenuPage(
            title: l10n.menuSupport,
            body: const SupportInbox(kind: SupportDeskKind.technical),
          );
        }
        if (section == 'administration') {
          return MenuPage(
            title: l10n.menuContactAdministration,
            body: const SupportInbox(kind: SupportDeskKind.administration),
          );
        }
        if (section == 'stores') {
          return const AdminStoresScreen();
        }
        if (section == 'car-businesses') {
          return const CarBusinessReviewScreen();
        }
        if (section == 'stories') {
          return MenuPage(
            title: l10n.adminStories,
            body: const AdminStoriesScreen(),
          );
        }
        if (section == 'fullscreen-ads') return const FullscreenAdsAdminPage();
        if (section == 'homepage') return const HomepageCopyAdminPage();
        if (section == 'remote') return const RemoteConfigAdminPage();
        if (section == 'users') return const AdminUsersScreen();
        if (section == 'stats') return const AdminStatisticsScreen();
        if (section == 'audit') return const AdminReviewHistoryScreen();
        return _AdminSection(section: section);
      },
    );
  }
}

class _AdminHome extends StatefulWidget {
  const _AdminHome({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeData {
  const _AdminHomeData({required this.pending, this.listingsTotal});

  final Map<String, int> pending;
  final int? listingsTotal;
}

class _AdminHomeState extends State<_AdminHome> {
  Future<_AdminHomeData>? _home;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _home = _loadHome();
  }

  Future<_AdminHomeData> _loadHome() async {
    final repository = AppScope.of(context).adminRepository;
    final pending = repository.pendingCounts();
    int? listingsTotal;
    try {
      final end = DateTime.now().toUtc();
      final stats = await repository.statistics(
        from: end.subtract(const Duration(days: 1)),
        to: end,
      );
      listingsTotal = stats.listingsTotal;
    } catch (_) {}
    return _AdminHomeData(pending: await pending, listingsTotal: listingsTotal);
  }

  Future<void> _refresh() async {
    final home = _loadHome();
    setState(() => _home = home);
    try {
      await home;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final sections = <(String, String, IconData)>[
      ('banners', l10n.adminBanners, Icons.view_carousel_outlined),
      ('fullscreen-ads', l10n.adminFullscreenAds, Icons.fullscreen_rounded),
      ('announcements', l10n.adminAnnouncements, Icons.campaign_outlined),
      ('users', l10n.adminUsers, Icons.groups_outlined),
      ('listings', l10n.adminListings, Icons.grid_view_rounded),
      ('homepage', l10n.adminHomepageCopy, Icons.edit_outlined),
      ('remote', l10n.adminRemoteConfig, Icons.tune_outlined),
      ('reports', l10n.adminReports, Icons.flag_outlined),
      ('appeals', l10n.adminAppeals, Icons.gavel_outlined),
      ('stores', l10n.storeAdminTitle, Icons.storefront_outlined),
      (
        'car-businesses',
        Localizations.localeOf(context).languageCode == 'en'
            ? 'Official Car Agencies'
            : 'وكالات السيارات',
        Icons.directions_car_outlined,
      ),
      ('companies', l10n.adminCompanies, Icons.apartment_outlined),
      ('documents', l10n.adminDocuments, Icons.folder_outlined),
      ('licenses', l10n.adminLicenses, Icons.badge_outlined),
      ('cases', l10n.adminCases, Icons.rule_outlined),
      (
        'advertising',
        l10n.adminAdvertisingInquiries,
        Icons.storefront_outlined,
      ),
      ('support', l10n.menuSupport, Icons.support_agent_outlined),
      (
        'administration',
        l10n.menuContactAdministration,
        Icons.admin_panel_settings_outlined,
      ),
      ('audit', l10n.adminAudit, Icons.history_rounded),
    ];
    return MenuPage(
      title: l10n.adminDashboard,
      body: FutureBuilder<_AdminHomeData>(
        future: _home,
        builder: (context, snapshot) {
          final failed = snapshot.hasError;
          final counts = failed
              ? const <String, int>{}
              : (snapshot.data?.pending ?? const <String, int>{});
          final listingsTotal = snapshot.data?.listingsTotal;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: pageRefreshPhysics,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              children: [
                if (failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      l10n.adminCountsFailed,
                      style: TextStyle(color: context.palette.error),
                    ),
                  ),
                _DashboardCard(
                  key: const Key('admin-statistics'),
                  icon: Icons.insights_rounded,
                  title: l10n.adminStats,
                  onTap: () => context.push(AppRoutes.adminSection('stats')),
                ),
                const SizedBox(height: AppSpacing.md),
                for (final item in sections) ...[
                  _DashboardCard(
                    key: Key('admin-section-${item.$1}'),
                    icon: item.$3,
                    title: item.$2,
                    count: item.$1 == 'verification-requests'
                        ? null
                        : item.$1 == 'listings'
                        ? listingsTotal
                        : counts[item.$1],
                    exactCount: item.$1 == 'listings',
                    badgeKey: Key('admin-badge-${item.$1}'),
                    onTap: () async {
                      await context.push(AppRoutes.adminSection(item.$1));
                      if (!context.mounted) return;
                      await _refresh();
                    },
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

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.count,
    this.exactCount = false,
    this.badgeKey,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int? count;
  final bool exactCount;
  final Key? badgeKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final badge = count != null && count! > 0;
    return Material(
      color: palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: palette.silver100),
            boxShadow: AppShadows.subtle,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: [
              Icon(icon, color: palette.accent),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (badge)
                Container(
                  key: badgeKey,
                  constraints: const BoxConstraints(
                    minWidth: 22,
                    minHeight: 22,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDC2626),
                    borderRadius: AppRadii.pillAll,
                  ),
                  child: Text(
                    !exactCount && count! > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: palette.silver300,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminSection extends StatefulWidget {
  const _AdminSection({required this.section});

  final String section;

  @override
  State<_AdminSection> createState() => _AdminSectionState();
}

class _AdminSectionState extends State<_AdminSection> {
  final _query = TextEditingController();
  final _reason = TextEditingController();
  final _scroll = ScrollController();
  final _busy = <String>{};
  List<AdminRecord> _rows = const [];
  Map<String, Object?>? _stats;
  int? _listingTotal;
  AccountFailure? _error;
  var _loading = true;
  var _started = false;
  var _status = '';
  var _offset = 0;
  var _hasMore = false;
  static const _page = 20;

  AdminRepository get _admin => AppScope.of(context).adminRepository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    _reason.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _filtered =>
      widget.section == 'reports' ||
      widget.section == 'appeals' ||
      widget.section == 'cases';

  Future<void> _load({bool more = false}) async {
    final offset = more ? _offset : 0;
    setState(() {
      _loading = !more;
      _error = null;
    });
    try {
      if (widget.section == 'stats') {
        final stats = await _admin.dashboardStats();
        if (!mounted) return;
        setState(() {
          _stats = stats;
          _rows = const [];
        });
        return;
      }
      final inventory = widget.section == 'listings'
          ? _listingInventory()
          : Future<int?>.value();
      final rows = await _fetch(offset);
      final listingTotal = await inventory;
      if (!mounted) return;
      setState(() {
        _offset = offset + (_filtered ? _pageCount(rows) : rows.length);
        _hasMore = _filtered && _pageCount(rows) >= _page;
        _rows = more ? [..._rows, ...rows] : rows;
        if (widget.section == 'listings') _listingTotal = listingTotal;
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<int?> _listingInventory() async {
    try {
      final end = DateTime.now().toUtc();
      final stats = await _admin.statistics(
        from: end.subtract(const Duration(days: 1)),
        to: end,
      );
      return stats.listingsTotal;
    } catch (_) {
      return _listingTotal;
    }
  }

  Future<List<AdminRecord>> _fetch(int offset) {
    final query = _query.text;
    return switch (widget.section) {
      'users' => _admin.searchUsers(query),
      'listings' => _admin.searchListings(query),
      'categories' => _admin.fetchCategories(),
      'companies' => _admin.fetchCompanies(),
      'documents' => _admin.fetchCompanyDocuments(),
      'licenses' => _admin.fetchCompanyLicenses(),
      'jobs' => _admin.fetchJobApplications(),
      'reports' => _admin.fetchReports(
        query: query,
        status: _status,
        limit: _page,
        offset: offset,
      ),
      'appeals' => _admin.fetchAppeals(
        query: query,
        status: _status,
        limit: _page,
        offset: offset,
      ),
      'cases' => _cases(query, offset),
      'fraud' => _admin.fetchFraudFlags(),
      'banners' => _admin.fetchBanners(),
      'announcements' => _admin.fetchAnnouncements(),
      'settings' => _admin.fetchSettings(),
      'services' => _admin.fetchServices(),
      'audit' => _admin.fetchAuditLog(),
      _ => Future.value(const <AdminRecord>[]),
    };
  }

  int _casePage = 0;

  int _pageCount(List<AdminRecord> rows) {
    return widget.section == 'cases' ? _casePage : rows.length;
  }

  Future<List<AdminRecord>> _cases(String query, int offset) async {
    final cases = await _admin.fetchCases(
      query: query,
      status: _status,
      limit: _page,
      offset: offset,
    );
    _casePage = cases.length;
    if (offset != 0 || (_status.isNotEmpty && _status != 'open')) return cases;
    final flags = await _admin.fetchFraudFlags();
    final needle = query.trim().toLowerCase();
    final matched = needle.isEmpty
        ? flags
        : flags
              .where((row) => row.title.toLowerCase().contains(needle))
              .toList();
    return [...cases, ...matched];
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _startConversation(String userId) async {
    try {
      final id = await AppScope.of(
        context,
      ).chatRepository.adminStartChat(userId);
      if (!mounted) return;
      await context.push(AppRoutes.conversationPath(id));
    } on ChatFailure catch (error) {
      if (!mounted) return;
      final l10n = context.l10n;
      final text = error.message.toLowerCase();
      final message = text.contains('admin_required')
          ? l10n.adminVerificationDenied
          : l10n.liveSupportFailed;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  List<String> _statusFilters(String section) {
    return switch (section) {
      'reports' => const ['open', 'in_review', 'resolved', 'dismissed'],
      'appeals' => const ['pending', 'accepted', 'rejected', 'withdrawn'],
      'cases' => const ['open', 'investigating', 'closed'],
      _ => const <String>[],
    };
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    return switch (status) {
      'open' => l10n.statsReportsOpen,
      'in_review' => l10n.statsReportsReview,
      'resolved' => l10n.adminResolved,
      'dismissed' => l10n.adminReject,
      'pending' => l10n.appealPending,
      'accepted' => l10n.appealAccepted,
      'rejected' => l10n.appealRejected,
      'withdrawn' => l10n.appealWithdrawn,
      'investigating' => l10n.adminInProgress,
      'closed' => l10n.adminClosed,
      'active' => l10n.statsActive,
      _ => status,
    };
  }

  Future<bool> _confirm() async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('admin-confirm'),
        title: Text(context.l10n.adminConfirmTitle),
        content: Text(context.l10n.adminConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.myAdsCancel),
          ),
          FilledButton(
            key: const Key('admin-confirm-yes'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.adminConfirmTitle),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<bool> _confirmRestore() async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('admin-restore-dialog'),
        title: Text(context.l10n.adminRestoreTitle),
        content: Text(context.l10n.adminRestoreBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.myAdsCancel),
          ),
          FilledButton(
            key: const Key('admin-restore-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.adminRestore),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<void> _runListing({
    required String id,
    required Future<bool> Function()? confirm,
    required Future<void> Function() action,
    required void Function() apply,
    required String success,
  }) async {
    if (!_busy.add(id)) return;
    setState(() {});
    try {
      if (confirm != null && !await confirm()) return;
      if (!mounted) return;
      await action();
      if (!mounted) return;
      apply();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(success)));
    } on AccountFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_verificationMessage(context.l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  void _replaceListing(String id, AdminRecord next) {
    setState(() {
      _rows = [
        for (final row in _rows)
          if (row.id == id) next else row,
      ];
    });
  }

  Widget _listingChip({
    required String id,
    required String label,
    required IconData icon,
    required Color color,
    required Key chipKey,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      key: chipKey,
      onPressed: _busy.contains(id) ? null : onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        disabledForegroundColor: color.withValues(alpha: 0.38),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        minimumSize: Size.zero,
        textStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: Icon(icon, size: 16),
      label: Text(label),
    );
  }

  Future<String?> _ask(String title) async {
    _reason.clear();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('admin-reason'),
          controller: _reason,
          decoration: InputDecoration(labelText: context.l10n.adminReason),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.myAdsCancel),
          ),
          FilledButton(
            key: const Key('admin-reason-save'),
            onPressed: () => Navigator.pop(context, _reason.text.trim()),
            child: Text(context.l10n.profileSave),
          ),
        ],
      ),
    );
  }

  Future<void> _editBanner(AdminRecord? row) async {
    BannerDraft? existing;
    if (row != null) {
      try {
        existing = await _admin.fetchBanner(row.id);
      } on AccountFailure catch (error) {
        if (!mounted) return;
        setState(() => _error = error);
        return;
      }
    }
    if (!mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => BannerEditor(existing: existing),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final searchable =
        widget.section == 'users' || widget.section == 'listings' || _filtered;
    return MenuPage(
      title: l10n.adminDashboard,
      body: _loading && _rows.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              controller: _scroll,
              primary: false,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (widget.section == 'listings' && _listingTotal != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Text(
                      '${l10n.statsTotalListings} $_listingTotal',
                      key: const Key('admin-listings-total'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (searchable) ...[
                  TextField(
                    key: const Key('admin-search'),
                    controller: _query,
                    decoration: InputDecoration(hintText: l10n.adminSearch),
                    onSubmitted: (_) => _load(),
                  ),
                  if (_filtered) ...[
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      key: const Key('admin-status-filter'),
                      initialValue: _status,
                      decoration: InputDecoration(
                        labelText: l10n.adminAllStatuses,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(l10n.adminAllStatuses),
                        ),
                        for (final status in _statusFilters(widget.section))
                          DropdownMenuItem(
                            value: status,
                            child: Text(_statusLabel(l10n, status)),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() => _status = value ?? '');
                        _load();
                      },
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (widget.section == 'announcements')
                  _AnnouncementForm(onDone: _load),
                if (widget.section == 'banners')
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      key: const Key('admin-banner-add'),
                      onPressed: () => _editBanner(null),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.adminBannerAdd),
                    ),
                  ),
                if (_stats != null)
                  for (final entry in _stats!.entries)
                    ListTile(
                      title: Text(entry.key),
                      subtitle: Text('${entry.value ?? 0}'),
                    ),
                if (_error != null)
                  Text(
                    _verificationMessage(l10n, _error!),
                    style: TextStyle(color: context.palette.error),
                  ),
                if (!_loading && _rows.isEmpty && _error == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Text(
                      l10n.adminQueueEmpty,
                      key: const Key('admin-queue-empty'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final row in _rows) ...[
                  _QueueCard(
                    row: row,
                    subtitle: [
                      row.detail,
                      _statusLabel(l10n, row.status),
                      if (row.verified) l10n.adminVerifiedNow,
                      if (widget.section == 'listings' && row.pinned)
                        l10n.pinnedListing,
                    ].where((part) => part.isNotEmpty).join(' · '),
                    actions: _actions(l10n, row),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (_hasMore)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      key: const Key('admin-load-more'),
                      onPressed: () => _load(more: true),
                      child: Text(l10n.adminLoadMore),
                    ),
                  ),
              ],
            ),
    );
  }

  String _verificationMessage(AppLocalizations l10n, AccountFailure failure) {
    final blob = '${failure.code} ${failure.message}'.toLowerCase();
    if (blob.contains('admin_required') || blob.contains('42501')) {
      return l10n.adminVerificationDenied;
    }
    if (blob.contains('profile_not_eligible') ||
        blob.contains('company_not_eligible')) {
      return l10n.adminVerificationIneligible;
    }
    return accountFailureMessage(l10n, failure);
  }

  List<Widget> _listingActions(AppLocalizations l10n, AdminRecord row) {
    final palette = context.palette;
    final hidden = row.status == 'suspended';
    final removed = row.status == 'removed';
    return [
      if (hidden)
        _listingChip(
          id: row.id,
          label: l10n.adminShow,
          icon: Icons.visibility_outlined,
          color: palette.accent,
          chipKey: Key('admin-listing-show-${row.id}'),
          onPressed: () => _runListing(
            id: row.id,
            confirm: null,
            success: l10n.adminListingShown,
            action: () =>
                _admin.moderateListing(listingId: row.id, action: 'restore'),
            apply: () =>
                _replaceListing(row.id, row.copyWith(status: 'active')),
          ),
        )
      else if (!removed)
        _listingChip(
          id: row.id,
          label: l10n.adminHide,
          icon: Icons.visibility_off_outlined,
          color: palette.textSecondary,
          chipKey: Key('admin-listing-hide-${row.id}'),
          onPressed: () => _runListing(
            id: row.id,
            confirm: null,
            success: l10n.adminListingHidden,
            action: () =>
                _admin.moderateListing(listingId: row.id, action: 'suspend'),
            apply: () =>
                _replaceListing(row.id, row.copyWith(status: 'suspended')),
          ),
        ),
      if (hidden || removed)
        _listingChip(
          id: row.id,
          label: l10n.adminRestore,
          icon: Icons.restore_rounded,
          color: palette.success,
          chipKey: Key('admin-listing-restore-${row.id}'),
          onPressed: () => _runListing(
            id: row.id,
            confirm: _confirmRestore,
            success: l10n.adminListingRestored,
            action: () =>
                _admin.moderateListing(listingId: row.id, action: 'restore'),
            apply: () =>
                _replaceListing(row.id, row.copyWith(status: 'active')),
          ),
        ),
      _listingChip(
        id: row.id,
        label: row.pinned ? l10n.adminUnpin : l10n.adminPin,
        icon: row.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
        color: palette.accent,
        chipKey: Key('admin-listing-pin-${row.id}'),
        onPressed: () {
          final pinned = !row.pinned;
          _runListing(
            id: row.id,
            confirm: null,
            success: pinned
                ? l10n.adminListingPinned
                : l10n.adminListingUnpinned,
            action: () =>
                _admin.setListingPin(listingId: row.id, pinned: pinned),
            apply: () => _replaceListing(row.id, row.copyWith(pinned: pinned)),
          );
        },
      ),
      _listingChip(
        id: row.id,
        label: l10n.adminDelete,
        icon: Icons.delete_outline_rounded,
        color: palette.error,
        chipKey: Key('admin-listing-delete-${row.id}'),
        onPressed: () => _runListing(
          id: row.id,
          confirm: () => confirmDeleteAdvertisement(context),
          success: l10n.adminListingDeleted,
          action: () =>
              _admin.moderateListing(listingId: row.id, action: 'remove'),
          apply: () {
            setState(() {
              _rows = [
                for (final item in _rows)
                  if (item.id != row.id) item,
              ];
            });
            RecommendedRotation.forget(row.id);
            AppScope.of(context).listingsRefresh.changed();
            AppScope.of(context).accountRepository.invalidateFavorites();
          },
        ),
      ),
    ];
  }

  List<Widget> _actions(AppLocalizations l10n, AdminRecord row) {
    Widget button(String label, Future<void> Function() action) {
      return TextButton(onPressed: () => _act(action), child: Text(label));
    }

    return switch (widget.section) {
      'users' => [
        button(l10n.adminSuspend, () async {
          final reason = await _ask(l10n.adminSuspend);
          if (reason == null || reason.isEmpty) return;
          await _admin.setUserStatus(
            userId: row.id,
            status: 'suspended',
            reason: reason,
            suspendedUntil: DateTime.now().toUtc().add(const Duration(days: 7)),
          );
        }),
        button(l10n.adminReactivate, () async {
          final reason = await _ask(l10n.adminReactivate);
          if (reason == null || reason.isEmpty) return;
          await _admin.setUserStatus(
            userId: row.id,
            status: 'active',
            reason: reason,
          );
        }),
        button(
          l10n.adminVerify,
          () => _admin.setProfileVerified(userId: row.id, verified: true),
        ),
        button(
          l10n.adminUnverify,
          () => _admin.setProfileVerified(userId: row.id, verified: false),
        ),
        TextButton(
          key: Key('admin-start-chat-${row.id}'),
          onPressed: () => _startConversation(row.id),
          child: Text(l10n.adminStartConversation),
        ),
      ],
      'listings' => _listingActions(l10n, row),
      'categories' => [
        button(
          row.status == 'hidden' ? l10n.adminRestore : l10n.adminHide,
          () => _admin.setCategoryActive(
            id: row.id,
            active: row.status == 'hidden',
          ),
        ),
      ],
      'companies' => [
        button(
          l10n.adminApprove,
          () => _admin.reviewCompany(companyId: row.id, decision: 'approve'),
        ),
        button(l10n.adminReject, () async {
          final reason = await _ask(l10n.adminReject);
          if (reason == null || reason.isEmpty) return;
          await _admin.reviewCompany(
            companyId: row.id,
            decision: 'reject',
            reason: reason,
          );
        }),
        button(l10n.adminSuspend, () async {
          final reason = await _ask(l10n.adminSuspend);
          if (reason == null || reason.isEmpty) return;
          await _admin.reviewCompany(
            companyId: row.id,
            decision: 'suspend',
            reason: reason,
          );
        }),
        button(
          l10n.adminReactivate,
          () => _admin.reviewCompany(companyId: row.id, decision: 'reinstate'),
        ),
        button(
          l10n.adminVerify,
          () => _admin.setCompanyVerified(companyId: row.id, verified: true),
        ),
        button(
          l10n.adminUnverify,
          () => _admin.setCompanyVerified(companyId: row.id, verified: false),
        ),
        TextButton(
          onPressed: () async {
            try {
              final staff = await _admin.fetchCompanyStaff(row.id);
              if (!mounted) return;
              setState(() => _rows = staff);
            } on AccountFailure catch (error) {
              if (!mounted) return;
              setState(() => _error = error);
            }
          },
          child: Text(l10n.adminStaff),
        ),
      ],
      'documents' => [
        button(
          l10n.adminApprove,
          () => _admin.reviewCompanyDocument(documentId: row.id, approve: true),
        ),
        button(
          l10n.adminReject,
          () =>
              _admin.reviewCompanyDocument(documentId: row.id, approve: false),
        ),
      ],
      'licenses' => [
        button(
          l10n.adminApprove,
          () => _admin.reviewCompanyLicense(licenseId: row.id, approve: true),
        ),
        button(
          l10n.adminReject,
          () => _admin.reviewCompanyLicense(licenseId: row.id, approve: false),
        ),
      ],
      'jobs' => [
        button(
          'shortlisted',
          () => _admin.setJobApplicationStatus(
            applicationId: row.id,
            status: 'shortlisted',
          ),
        ),
        button(
          l10n.adminReject,
          () => _admin.setJobApplicationStatus(
            applicationId: row.id,
            status: 'rejected',
          ),
        ),
      ],
      'reports' => [
        button(l10n.adminResolved, () async {
          if (!await _confirm()) return;
          await _admin.updateReport(reportId: row.id, status: 'resolved');
        }),
        button(l10n.adminReject, () async {
          if (!await _confirm()) return;
          await _admin.updateReport(reportId: row.id, status: 'dismissed');
        }),
      ],
      'appeals' => [
        button(l10n.adminApprove, () async {
          final response = await _ask(l10n.adminApprove);
          if (response == null || response.isEmpty) return;
          await _admin.reviewAppeal(
            appealId: row.id,
            accept: true,
            response: response,
          );
        }),
        button(l10n.adminReject, () async {
          final response = await _ask(l10n.adminReject);
          if (response == null || response.isEmpty) return;
          await _admin.reviewAppeal(
            appealId: row.id,
            accept: false,
            response: response,
          );
        }),
      ],
      'cases' =>
        row.kind == 'fraud'
            ? [
                button(
                  l10n.adminApprove,
                  () => _admin.reviewFraudFlag(flagId: row.id, confirm: true),
                ),
                button(
                  l10n.adminReject,
                  () => _admin.reviewFraudFlag(flagId: row.id, confirm: false),
                ),
              ]
            : [
                button(
                  l10n.adminInProgress,
                  () => _admin.setCaseStatus(
                    caseId: row.id,
                    status: 'investigating',
                  ),
                ),
                button(l10n.adminClosed, () async {
                  if (!await _confirm()) return;
                  await _admin.setCaseStatus(caseId: row.id, status: 'closed');
                }),
              ],
      'fraud' => [
        button(
          l10n.adminApprove,
          () => _admin.reviewFraudFlag(flagId: row.id, confirm: true),
        ),
        button(
          l10n.adminReject,
          () => _admin.reviewFraudFlag(flagId: row.id, confirm: false),
        ),
      ],
      'banners' => [
        button(
          row.status == 'active' ? l10n.adminHide : l10n.adminRestore,
          () => _admin.setBannerActive(
            bannerId: row.id,
            active: row.status != 'active',
          ),
        ),
        TextButton(
          onPressed: () => _editBanner(row),
          child: Text(l10n.adminBannerEdit),
        ),
        button(l10n.adminBannerDelete, () async {
          if (!await _confirm()) return;
          await _admin.deleteBanner(row.id);
        }),
      ],
      'settings' => [
        button(l10n.profileSave, () async {
          final next = await _ask(row.title);
          final value = int.tryParse(next ?? '');
          if (value == null) return;
          await _admin.setSetting(key: row.id, value: value);
        }),
      ],
      'services' => [
        button(
          row.status == 'enabled' ? l10n.adminDisable : l10n.adminEnable,
          () => _admin.setService(
            key: row.id,
            enabled: row.status != 'enabled',
            price: num.tryParse(row.detail.split(' ').first) ?? 0,
            currency: row.detail.split(' ').length > 1
                ? row.detail.split(' ').last
                : 'KWD',
          ),
        ),
        button(l10n.adminPrice, () async {
          final next = await _ask(row.title);
          final price = num.tryParse(next ?? '');
          if (price == null || price < 0) return;
          await _admin.setService(
            key: row.id,
            enabled: row.status == 'enabled',
            price: price,
            currency: row.detail.split(' ').length > 1
                ? row.detail.split(' ').last
                : 'KWD',
          );
        }),
      ],
      _ => const <Widget>[],
    };
  }
}

class _AnnouncementForm extends StatefulWidget {
  const _AnnouncementForm({required this.onDone});

  final Future<void> Function() onDone;

  @override
  State<_AnnouncementForm> createState() => _AnnouncementFormState();
}

class _AnnouncementFormState extends State<_AnnouncementForm> {
  final _titleEn = TextEditingController();
  final _titleAr = TextEditingController();
  final _bodyEn = TextEditingController();
  final _bodyAr = TextEditingController();
  final _userId = TextEditingController();
  final _companyId = TextEditingController();
  String _audience = 'all';
  String? _countryId;
  List<ListingCountry> _countries = const [];
  var _countriesStarted = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_countriesStarted) return;
    _countriesStarted = true;
    AppScope.of(context).listingsRepository.fetchCountries().then((rows) {
      if (!mounted) return;
      setState(() {
        _countries = [
          for (final country in rows)
            if (gccCountryCodes.contains(country.code)) country,
        ];
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _titleEn.dispose();
    _titleAr.dispose();
    _bodyEn.dispose();
    _bodyAr.dispose();
    _userId.dispose();
    _companyId.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!isAnnouncementId(_userId.text) || !isAnnouncementId(_companyId.text)) {
      setState(() => _error = context.l10n.adminReason);
      return;
    }
    try {
      await AppScope.of(context).adminRepository.publishAnnouncement(
        titleEn: _titleEn.text.trim(),
        titleAr: _titleAr.text.trim(),
        bodyEn: _bodyEn.text.trim(),
        bodyAr: _bodyAr.text.trim(),
        accountType: _audience == 'all' ? null : _audience,
        countryId: _countryId,
        userId: _userId.text,
        companyId: _companyId.text,
      );
      if (!mounted) return;
      _titleEn.clear();
      _titleAr.clear();
      _bodyEn.clear();
      _bodyAr.clear();
      _userId.clear();
      _companyId.clear();
      setState(() => _error = null);
      await widget.onDone();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('admin-announce-en'),
          controller: _titleEn,
          decoration: InputDecoration(labelText: l10n.adminTitleEn),
        ),
        TextField(
          key: const Key('admin-announce-ar'),
          controller: _titleAr,
          decoration: InputDecoration(labelText: l10n.adminTitleAr),
        ),
        TextField(
          controller: _bodyEn,
          decoration: InputDecoration(labelText: l10n.adminBodyEn),
        ),
        TextField(
          controller: _bodyAr,
          decoration: InputDecoration(labelText: l10n.adminBodyAr),
        ),
        SegmentedButton<String>(
          key: const Key('admin-announce-audience'),
          segments: [
            ButtonSegment(value: 'all', label: Text(l10n.adminAudienceAll)),
            ButtonSegment(
              value: 'personal',
              label: Text(l10n.accountIndividual),
            ),
            ButtonSegment(value: 'company', label: Text(l10n.accountCompany)),
          ],
          selected: {_audience},
          onSelectionChanged: (value) =>
              setState(() => _audience = value.first),
        ),
        DropdownButtonFormField<String>(
          key: const Key('admin-announce-country'),
          initialValue: _countryId,
          decoration: InputDecoration(labelText: l10n.browseCountryLabel),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.adminAudienceAll)),
            for (final country in _countries)
              DropdownMenuItem(
                value: country.id,
                child: Text(
                  country.labelFor(
                    Localizations.localeOf(context).languageCode,
                  ),
                ),
              ),
          ],
          onChanged: (value) => setState(() => _countryId = value),
        ),
        TextField(
          key: const Key('admin-announce-user'),
          controller: _userId,
          decoration: InputDecoration(labelText: l10n.accountIndividual),
        ),
        TextField(
          key: const Key('admin-announce-company'),
          controller: _companyId,
          decoration: InputDecoration(labelText: l10n.accountCompany),
        ),
        if (_error != null)
          Text(_error!, style: TextStyle(color: context.palette.error)),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton(
            key: const Key('admin-announce-send'),
            onPressed: _send,
            child: Text(l10n.adminAnnouncements),
          ),
        ),
      ],
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.row,
    required this.subtitle,
    required this.actions,
  });

  final AdminRecord row;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      key: Key('admin-row-${row.id}'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.hairline),
        boxShadow: AppShadows.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              subtitle,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
            ),
          ],
          if (actions.isNotEmpty)
            Wrap(spacing: AppSpacing.xs, children: actions),
        ],
      ),
    );
  }
}
