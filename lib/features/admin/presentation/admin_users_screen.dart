import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../chats/domain/chat_models.dart';
import '../../stories/data/official_story_repository.dart';
import '../data/admin_repository.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const _pageSize = 20;

  final _query = TextEditingController();
  final _number = TextEditingController();
  final _reason = TextEditingController();
  final _users = <AdminUser>[];
  int? _total;
  int? _matched;
  String _accountType = '';
  String _verified = '';
  String _status = '';
  AccountFailure? _error;
  AccountFailure? _numberError;
  String? _numberMessage;
  var _numberLoading = false;
  var _loading = true;
  var _loadingMore = false;
  var _started = false;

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
    _number.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loadingMore || !_hasMore)) return;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    try {
      final page = await _admin.searchUserDirectory(
        query: _query.text,
        accountType: _accountType.isEmpty ? null : _accountType,
        verified: _verified.isEmpty ? null : _verified == 'yes',
        status: _status.isEmpty ? null : _status,
        limit: _pageSize,
        offset: more ? _users.length : 0,
      );
      if (!mounted) return;
      setState(() {
        _total = page.total;
        _matched = page.matched;
        if (more) {
          _users.addAll(page.users);
        } else {
          _users
            ..clear()
            ..addAll(page.users);
        }
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  bool get _hasMore {
    final matched = _matched;
    if (matched != null) return _users.length < matched;
    return _users.length >= _pageSize && _users.length % _pageSize == 0;
  }

  Future<void> _lookupNumber() async {
    setState(() {
      _numberLoading = true;
      _numberError = null;
      _numberMessage = null;
    });
    try {
      final account = await _admin.lookupUserByNumber(_number.text);
      if (!mounted) return;
      if (account == null) {
        setState(() => _numberMessage = context.l10n.adminUserNotFound);
        return;
      }
      await context.push(AppRoutes.adminUser(account.userNumber));
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _numberError = error);
    } finally {
      if (mounted) setState(() => _numberLoading = false);
    }
  }

  Future<void> _copy(int number) async {
    await Clipboard.setData(ClipboardData(text: '$number'));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.userIdCopied)));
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

  Future<bool> _confirm(String title) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.myAdsCancel),
          ),
          FilledButton(
            key: const Key('admin-confirm-action'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.profileSave),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _chat(String userId) async {
    try {
      final id = await AppScope.of(
        context,
      ).chatRepository.adminStartChat(userId);
      if (!mounted) return;
      await context.push(AppRoutes.conversationPath(id));
    } on ChatFailure catch (error) {
      if (!mounted) return;
      final l10n = context.l10n;
      final denied = error.message.toLowerCase().contains('admin_required');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            denied ? l10n.adminVerificationDenied : l10n.liveSupportFailed,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.adminUsers,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              children: [
                _TotalCard(total: _total),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('admin-user-number-search'),
                  controller: _number,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _lookupNumber(),
                  decoration: InputDecoration(
                    labelText: l10n.adminSearchByUserNumber,
                    prefixIcon: const Icon(Icons.pin_rounded),
                    suffixIcon: _numberLoading
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            key: const Key('admin-user-number-submit'),
                            tooltip: l10n.adminSearchByUserNumber,
                            onPressed: _lookupNumber,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          ),
                    filled: true,
                    border: const OutlineInputBorder(
                      borderRadius: AppRadii.lgAll,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (_numberMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      _numberMessage!,
                      key: const Key('admin-user-number-missing'),
                      style: TextStyle(color: context.palette.error),
                    ),
                  ),
                if (_numberError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            accountFailureMessage(l10n, _numberError!),
                            style: TextStyle(color: context.palette.error),
                          ),
                        ),
                        TextButton(
                          key: const Key('admin-user-number-retry'),
                          onPressed: _lookupNumber,
                          child: Text(l10n.authRetry),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('admin-search'),
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: l10n.adminSearch,
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    border: const OutlineInputBorder(
                      borderRadius: AppRadii.lgAll,
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _Filters(
                  accountType: _accountType,
                  verified: _verified,
                  status: _status,
                  onType: (value) {
                    _accountType = value;
                    _load();
                  },
                  onVerified: (value) {
                    _verified = value;
                    _load();
                  },
                  onStatus: (value) {
                    _status = value;
                    _load();
                  },
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                accountFailureMessage(l10n, _error!),
                style: TextStyle(color: context.palette.error),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _users.isEmpty
                ? Center(child: Text(l10n.adminUsersEmpty))
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.lg,
                    ),
                    itemCount: _users.length + (_hasMore ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      if (index >= _users.length) {
                        return Center(
                          child: _loadingMore
                              ? const Padding(
                                  padding: EdgeInsets.all(AppSpacing.md),
                                  child: CircularProgressIndicator(),
                                )
                              : TextButton(
                                  key: const Key('admin-users-more'),
                                  onPressed: () => _load(more: true),
                                  child: Text(l10n.adminLoadMore),
                                ),
                        );
                      }
                      return _UserCard(
                        user: _users[index],
                        onCopy: _copy,
                        onActions: () => _actions(_users[index]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _actions(AdminUser user) async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: Key('admin-start-chat-${user.id}'),
              leading: const Icon(Icons.chat_bubble_outline_rounded),
              title: Text(l10n.adminStartConversation),
              onTap: () => Navigator.pop(context, 'chat'),
            ),
            if (user.status == 'active')
              ListTile(
                key: Key('admin-user-suspend-${user.id}'),
                leading: const Icon(Icons.pause_circle_outline_rounded),
                title: Text(l10n.adminSuspend),
                onTap: () => Navigator.pop(context, 'suspend'),
              ),
            if (user.status == 'suspended' || user.status == 'banned')
              ListTile(
                key: Key('admin-user-reactivate-${user.id}'),
                leading: const Icon(Icons.play_circle_outline_rounded),
                title: Text(l10n.adminReactivate),
                onTap: () => Navigator.pop(context, 'reactivate'),
              ),
            if (!user.verified)
              ListTile(
                key: Key('admin-user-verify-${user.id}'),
                leading: const Icon(Icons.verified_outlined),
                title: Text(l10n.adminVerify),
                onTap: () => Navigator.pop(context, 'verify'),
              ),
            if (user.verified)
              ListTile(
                key: Key('admin-user-revoke-${user.id}'),
                leading: const Icon(Icons.verified_outlined),
                title: Text(l10n.adminUnverify),
                onTap: () => Navigator.pop(context, 'revoke'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'chat':
        await _chat(user.id);
      case 'suspend':
        final reason = await _ask(l10n.adminSuspend);
        if (reason == null || reason.isEmpty) return;
        await _run(
          () => _admin.setUserStatus(
            userId: user.id,
            status: 'suspended',
            reason: reason,
            suspendedUntil: DateTime.now().toUtc().add(const Duration(days: 7)),
          ),
        );
      case 'reactivate':
        final reason = await _ask(l10n.adminReactivate);
        if (reason == null || reason.isEmpty) return;
        await _run(
          () => _admin.setUserStatus(
            userId: user.id,
            status: 'active',
            reason: reason,
          ),
        );
      case 'verify':
        if (!await _confirm(l10n.adminConfirmVerify)) return;
        await _run(
          () => _admin.setProfileVerified(userId: user.id, verified: true),
        );
      case 'revoke':
        if (!await _confirm(l10n.adminConfirmRevoke)) return;
        await _run(
          () => _admin.setProfileVerified(userId: user.id, verified: false),
        );
    }
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total});

  final int? total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      key: const Key('admin-user-total'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        children: [
          Icon(Icons.groups_rounded, color: palette.accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.adminTotalUsers,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Text(
            total == null ? l10n.statsUnavailable : '$total',
            key: const Key('admin-user-total-value'),
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.accountType,
    required this.verified,
    required this.status,
    required this.onType,
    required this.onVerified,
    required this.onStatus,
  });

  final String accountType;
  final String verified;
  final String status;
  final ValueChanged<String> onType;
  final ValueChanged<String> onVerified;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _Filter(
            value: accountType,
            items: {
              '': l10n.adminFilterAll,
              'personal': l10n.accountIndividual,
              'company': l10n.accountCompany,
            },
            onChanged: onType,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _Filter(
            value: verified,
            items: {
              '': l10n.adminFilterAll,
              'yes': l10n.adminVerifiedFilter,
              'no': l10n.adminUnverifiedFilter,
            },
            onChanged: onVerified,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: _Filter(
            value: status,
            items: {
              '': l10n.adminFilterAll,
              'active': l10n.adminStatusActive,
              'suspended': l10n.adminStatusSuspended,
              'banned': l10n.adminStatusBanned,
            },
            onChanged: onStatus,
          ),
        ),
      ],
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(borderRadius: AppRadii.mdAll),
      ),
      items: [
        for (final entry in items.entries)
          DropdownMenuItem<String>(
            value: entry.key,
            child: Text(
              entry.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (next) {
        if (next != null) onChanged(next);
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.onCopy,
    required this.onActions,
  });

  final AdminUser user;
  final ValueChanged<int> onCopy;
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final theme = Theme.of(context);
    final name = user.name.isEmpty ? user.username : user.name;
    return Container(
      key: Key('admin-row-${user.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.silver100),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundImage: user.avatarUrl == null
                ? null
                : NetworkImage(user.avatarUrl!),
            child: user.avatarUrl == null
                ? Text(name.isEmpty ? '?' : name.characters.first.toUpperCase())
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (user.userNumber != null &&
                    !OfficialIdentity.isOfficialUser(user.id) &&
                    !AdministratorDirectory.isAdministrator(user.id)) ...[
                  const SizedBox(height: 2),
                  InkWell(
                    key: Key('admin-copy-user-${user.id}'),
                    onTap: () => onCopy(user.userNumber!),
                    child: Text(
                      '${l10n.userIdLabel} ${user.userNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  [
                    user.accountType == 'company'
                        ? l10n.accountCompany
                        : l10n.accountIndividual,
                    _status(l10n, user.status),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('admin-user-actions-${user.id}'),
            tooltip: l10n.adminActions,
            onPressed: onActions,
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
    );
  }

  String _status(AppLocalizations l10n, String status) {
    return switch (status) {
      'suspended' => l10n.adminStatusSuspended,
      'banned' => l10n.adminStatusBanned,
      _ => l10n.adminStatusActive,
    };
  }
}
