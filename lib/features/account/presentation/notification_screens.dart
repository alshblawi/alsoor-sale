import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/notifications/unread_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../core/notifications/push_service.dart';
import '../data/account_repository.dart';
import '../domain/notification_preferences.dart';
import '../domain/account_failure.dart';
import '../domain/account_models.dart';
import 'account_format.dart';
import 'account_messages.dart';
import 'menu_page.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.menuNotifications,
      message: l10n.menuAuthNotifications,
      icon: Icons.notifications_none_rounded,
      child: const _NotificationInbox(),
    );
  }
}

class _NotificationInbox extends StatefulWidget {
  const _NotificationInbox();

  @override
  State<_NotificationInbox> createState() => _NotificationInboxState();
}

class _NotificationInboxState extends State<_NotificationInbox> {
  List<InboxNotice>? _items;
  AccountFailure? _error;
  var _loading = true;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  AccountRepository get _repository => AppScope.of(context).accountRepository;

  Future<void> _load() async {
    final repository = _repository;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await repository.fetchNotifications();
      if (!mounted) return;
      setState(() => _items = items);
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAll() async {
    final repository = _repository;
    try {
      await repository.markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = [
          for (final item in _items ?? const <InboxNotice>[])
            item.copyWith(read: true),
        ];
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _open(InboxNotice notice) async {
    final repository = _repository;
    if (!notice.read) {
      try {
        await repository.markNotificationRead(notice.id);
        if (!mounted) return;
        setState(() {
          _items = [
            for (final item in _items ?? const <InboxNotice>[])
              if (item.id == notice.id) item.copyWith(read: true) else item,
          ];
        });
      } on AccountFailure catch (error) {
        if (!mounted) return;
        setState(() => _error = error);
        return;
      }
    }
    if (!mounted) return;
    final path = AppRoutes.noticePath(
      entityType: notice.entityType,
      entityId: notice.entityId,
    );
    if (path != null) context.push(path);
  }

  Future<void> _delete(InboxNotice notice) async {
    final items = _items ?? const <InboxNotice>[];
    final index = items.indexWhere((item) => item.id == notice.id);
    setState(() {
      _items = [
        for (final item in items)
          if (item.id != notice.id) item,
      ];
      _error = null;
    });
    try {
      await _repository.deleteNotification(notice.id);
      if (!mounted) return;
      UnreadScope.of(context).refresh();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final restored = [...?_items];
      if (index >= 0) {
        restored.insert(index.clamp(0, restored.length), notice);
      }
      setState(() {
        _items = restored;
        _error = error;
      });
    }
  }

  Future<void> _deleteAll() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.noticeDeleteAllTitle, textAlign: TextAlign.center),
        content: Text(l10n.noticeDeleteAllBody, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.authCancel),
          ),
          FilledButton(
            key: const Key('notice-delete-all-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.noticeDeleteAll),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final previous = _items;
    setState(() {
      _items = const [];
      _error = null;
    });
    try {
      await _repository.deleteAllNotifications();
      if (!mounted) return;
      UnreadScope.of(context).refresh();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _items = previous;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_loading && _items == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items == null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: l10n.menuCouldNotLoad,
        message: accountFailureMessage(l10n, _error!),
        actionLabel: l10n.authRetry,
        onAction: _load,
      );
    }
    final items = _items ?? const <InboxNotice>[];
    final unread = items.any((item) => !item.read);
    return Column(
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              accountFailureMessage(l10n, _error!),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.palette.error),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: pageRefreshPhysics,
              padding: context.contentPadding.copyWith(
                top: AppSpacing.md,
                bottom: AppSpacing.xxxl,
              ),
              children: [
                MaxWidthBox(
                  maxWidth: 720,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.menuNotificationsHistory,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (items.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: AppSpacing.sm,
                          children: [
                            if (unread)
                              TextButton(
                                onPressed: _markAll,
                                child: Text(l10n.menuMarkAllRead),
                              ),
                            TextButton(
                              key: const Key('notice-delete-all'),
                              onPressed: _deleteAll,
                              child: Text(l10n.noticeDeleteAll),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      if (items.isEmpty)
                        EmptyState(
                          icon: Icons.notifications_none_rounded,
                          title: l10n.menuNotificationsEmptyTitle,
                          message: l10n.menuNotificationsEmptyMessage,
                        )
                      else
                        AccountCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final entry in _groupedNotices(
                                context,
                                items,
                              ))
                                if (entry.header != null)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      AppSpacing.md,
                                      AppSpacing.md,
                                      AppSpacing.md,
                                      AppSpacing.xs,
                                    ),
                                    child: Text(
                                      entry.header!,
                                      key: Key('notice-group-${entry.header}'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  )
                                else ...[
                                  if (entry.divider) const Divider(height: 1),
                                  Dismissible(
                                    key: ValueKey('notice-${entry.notice!.id}'),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: AlignmentDirectional.centerEnd,
                                      color: context.palette.error,
                                      padding: const EdgeInsetsDirectional.only(
                                        end: AppSpacing.lg,
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.white,
                                      ),
                                    ),
                                    onDismissed: (_) => _delete(entry.notice!),
                                    child: _NoticeTile(
                                      notice: entry.notice!,
                                      onTap: () => _open(entry.notice!),
                                      onDelete: () => _delete(entry.notice!),
                                    ),
                                  ),
                                ],
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeEntry {
  const _NoticeEntry.header(this.header) : notice = null, divider = false;

  const _NoticeEntry.notice(this.notice, {required this.divider})
    : header = null;

  final String? header;
  final InboxNotice? notice;
  final bool divider;
}

List<_NoticeEntry> _groupedNotices(
  BuildContext context,
  List<InboxNotice> items,
) {
  final l10n = context.l10n;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  String? current;
  final entries = <_NoticeEntry>[];
  for (final item in items) {
    final local = item.createdAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final label = day == today
        ? l10n.noticeToday
        : day == yesterday
        ? l10n.noticeYesterday
        : l10n.noticeOlder;
    if (label != current) {
      current = label;
      entries.add(_NoticeEntry.header(label));
    }
    entries.add(
      _NoticeEntry.notice(item, divider: entries.last.notice != null),
    );
  }
  return entries;
}

IconData _noticeIcon(InboxNotice notice) {
  final type = '${notice.type} ${notice.entityType ?? ''}'.toLowerCase();
  if (type.contains('chat') || type.contains('message')) {
    return Icons.chat_bubble_outline_rounded;
  }
  if (type.contains('follow')) return Icons.person_add_alt_rounded;
  if (type.contains('support')) return Icons.support_agent_rounded;
  if (type.contains('favorite')) return Icons.favorite_border_rounded;
  if (type.contains('listing') || type.contains('ad')) {
    return Icons.campaign_outlined;
  }
  return notice.read
      ? Icons.notifications_none_rounded
      : Icons.notifications_active_outlined;
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({
    required this.notice,
    required this.onTap,
    required this.onDelete,
  });

  final InboxNotice notice;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final title = notice.titleFor(language);
    final body = notice.bodyFor(language);
    final theme = Theme.of(context);
    return ListTile(
      key: Key('notice-tile-${notice.id}'),
      onTap: onTap,
      tileColor: notice.read ? null : const Color(0xFFFFFFFF),
      leading: Icon(
        _noticeIcon(notice),
        color: notice.read ? null : context.palette.accent,
      ),
      title: Text(
        title.isEmpty ? context.l10n.menuNotificationFallback : title,
        style: notice.read
            ? null
            : theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          if (body.isNotEmpty) body,
          formatWhen(context, notice.createdAt),
        ].join('\n'),
      ),
      isThreeLine: body.isNotEmpty,
      trailing: IconButton(
        key: Key('notice-delete-${notice.id}'),
        tooltip: context.l10n.noticeDelete,
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline_rounded),
      ),
    );
  }
}

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.menuNotificationSettings,
      message: l10n.menuAuthNotificationSettings,
      icon: Icons.tune_rounded,
      child: const _NotificationSettingsBody(),
    );
  }
}

class _NotificationSettingsBody extends StatefulWidget {
  const _NotificationSettingsBody();

  @override
  State<_NotificationSettingsBody> createState() =>
      _NotificationSettingsBodyState();
}

class _NotificationSettingsBodyState extends State<_NotificationSettingsBody> {
  bool? _enabled;
  Map<String, ({bool inApp, bool push})> _preferences = {};
  AccountFailure? _error;
  var _loading = true;
  var _started = false;
  var _generation = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  bool _masterOn(Map<String, ({bool inApp, bool push})> rows) {
    for (final group in kNotificationGroups) {
      if (group.isEnabled(rows)) return true;
    }
    return false;
  }

  Map<String, ({bool inApp, bool push})> _withTypes(
    Map<String, ({bool inApp, bool push})> source,
    Iterable<String> types,
    bool enabled,
  ) {
    return {
      ...source,
      for (final type in types) type: (inApp: enabled, push: enabled),
    };
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final repository = AppScope.of(context).accountRepository;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final preferences = await repository.fetchNotificationPreferences();
      if (!mounted || generation != _generation) return;
      setState(() {
        _preferences = preferences;
        _enabled = _masterOn(preferences);
      });
    } on AccountFailure catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error);
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _setGroup(NotificationGroup group, bool value) async {
    final generation = ++_generation;
    final repository = AppScope.of(context).accountRepository;
    final previous = _preferences;
    final previousEnabled = _enabled;
    final next = _withTypes(previous, group.types, value);
    setState(() {
      _preferences = next;
      _enabled = _masterOn(next);
      _error = null;
      _loading = false;
    });
    try {
      await repository.setNotificationTypesEnabled(group.types.toSet(), value);
    } on AccountFailure catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _preferences = previous;
        _enabled = previousEnabled;
        _error = error;
      });
    }
  }

  String _groupLabel(AppLocalizations l10n, String id) {
    return switch (id) {
      'messages' => l10n.notifyGroupMessages,
      'reactions' => l10n.notifyGroupReactions,
      'support' => l10n.notifyGroupSupport,
      'follows' => l10n.notifyGroupFollows,
      'listings' => l10n.notifyGroupListings,
      'findIt' => l10n.notifyGroupFindIt,
      'account' => l10n.notifyGroupAccount,
      _ => id,
    };
  }

  Future<void> _toggle(bool value) async {
    final generation = ++_generation;
    final repository = AppScope.of(context).accountRepository;
    final previous = _preferences;
    final previousEnabled = _enabled;
    final next = _withTypes(previous, kNotificationTypes, value);
    setState(() {
      _preferences = next;
      _enabled = value;
      _error = null;
      _loading = false;
    });
    try {
      await repository.setAllNotificationsEnabled(value);
    } on AccountFailure catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _preferences = previous;
        _enabled = previousEnabled;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final enabled = _enabled;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: context.contentPadding.copyWith(
        top: AppSpacing.md,
        bottom: AppSpacing.xxxl,
      ),
      children: [
        MaxWidthBox(
          maxWidth: 720,
          child: Theme(
            data: _notificationSwitchTheme(theme),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AccountCard(
                  child: _loading && enabled == null
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      : enabled == null
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(accountFailureMessage(l10n, _error!)),
                              TextButton(
                                onPressed: _load,
                                child: Text(l10n.authRetry),
                              ),
                            ],
                          ),
                        )
                      : SwitchListTile(
                          key: const Key('notification-master'),
                          title: Text(l10n.menuAllNotifications),
                          subtitle: Text(
                            enabled
                                ? l10n.menuAllNotificationsOn
                                : l10n.menuAllNotificationsOff,
                          ),
                          value: enabled,
                          onChanged: _toggle,
                        ),
                ),
                if (_error != null && enabled != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    accountFailureMessage(l10n, _error!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.palette.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                Text(
                  l10n.notifyGroupsTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.notifyGroupSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                if (!PushService.configured) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.pushNotConfigured,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AccountCard(
                  child: Column(
                    children: [
                      for (final group in kNotificationGroups)
                        SwitchListTile(
                          key: Key('notify-${group.id}'),
                          title: Text(_groupLabel(l10n, group.id)),
                          subtitle: Text(l10n.notifyGroupSubtitle),
                          value: group.isEnabled(_preferences),
                          onChanged: enabled == null
                              ? null
                              : (value) => _setGroup(group, value),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Grey while off and green while on. The Material switch lerps these colors.
ThemeData _notificationSwitchTheme(ThemeData theme) {
  return theme.copyWith(
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.controlActive;
        }
        return AppColors.controlInactive;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? AppColors.controlActive
            : AppColors.controlInactive;
        return color.withValues(alpha: 0.16);
      }),
    ),
  );
}
