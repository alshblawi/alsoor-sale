import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../auth/presentation/auth_required_view.dart';
import '../application/chat_inbox.dart';
import '../domain/chat_models.dart';
import 'delete_conversation_dialog.dart';
import 'new_chat_screen.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  StreamSubscription<void>? _presence;
  ChatInbox? _inbox;
  Map<String, UserPresenceView> _online = const {};
  var _peers = '';
  String? _supportId;
  var _supportLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final chat = AppScope.of(context).chatRepository;
    _presence ??= chat.watchPresence().listen(
      (_) => _loadPresence(),
      onError: (_) {},
    );
    if (!_supportLoaded) {
      _supportLoaded = true;
      chat
          .supportRecipientId()
          .then((id) {
            if (mounted) setState(() => _supportId = id);
          })
          .catchError((_) {});
    }
    final inbox = ChatInboxScope.of(context);
    if (_inbox != inbox) {
      _inbox?.removeListener(_onInbox);
      _inbox = inbox;
      inbox.addListener(_onInbox);
      _onInbox();
    }
  }

  @override
  void dispose() {
    _inbox?.removeListener(_onInbox);
    _presence?.cancel();
    super.dispose();
  }

  void _onInbox() {
    final items = _inbox?.conversations ?? const <ChatSummary>[];
    final peers = [
      for (final item in items)
        if (item.peerId != null) item.peerId!,
    ].join(',');
    if (peers == _peers) return;
    _peers = peers;
    _loadPresence(items);
  }

  Future<void> _loadPresence([List<ChatSummary>? conversations]) async {
    if (!mounted) return;
    final items = conversations ?? _inbox?.conversations;
    if (items == null || !mounted) return;
    final ids = [
      for (final item in items)
        if (item.peerId != null) item.peerId!,
    ];
    try {
      final views = await AppScope.of(context).chatRepository.presenceFor(ids);
      if (mounted) setState(() => _online = views);
    } catch (_) {}
  }

  Future<void> _addPerson() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (context) => const NewChatScreen()),
    );
    if (!mounted || id == null || id.isEmpty) return;
    await context.push(AppRoutes.conversationPath(id));
    if (mounted) await ChatInboxScope.of(context).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = AppScope.of(context).authController;
    return Scaffold(
      key: const Key('chats-screen'),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.chatsTitle, textAlign: TextAlign.center),
        titleTextStyle: Theme.of(context).textTheme.headlineMedium,
        toolbarHeight: 72,
        actions: [
          if (auth.isSignedIn && auth.profile?.isRestricted != true)
            IconButton(
              key: const Key('chat-add'),
              tooltip: l10n.chatAdd,
              onPressed: _addPerson,
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          if (!auth.isSignedIn) {
            return AuthRequiredView(
              icon: Icons.chat_bubble_outline_rounded,
              title: l10n.authRequiredTitle,
              message: l10n.chatsAuthMessage,
            );
          }
          if (auth.profile?.isRestricted == true) {
            return AuthRequiredView(
              icon: Icons.lock_outline_rounded,
              title: l10n.authAccountRestricted,
              message: l10n.authAccountRestrictedMessage,
              actionLabel: l10n.navProfile,
              onAction: () => context.go(AppRoutes.profile),
            );
          }
          final inbox = ChatInboxScope.of(context);
          return ListenableBuilder(
            listenable: inbox,
            builder: (context, _) {
              if (!inbox.loaded && inbox.conversations.isEmpty) {
                return const _InboxSkeleton();
              }
              if (inbox.failure != null && inbox.conversations.isEmpty) {
                return EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: l10n.menuCouldNotLoad,
                  message: l10n.listingChatFailed,
                  actionLabel: l10n.authRetry,
                  onAction: inbox.refresh,
                );
              }
              final conversations = inbox.conversations;
              if (conversations.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: l10n.chatsEmptyTitle,
                      message: l10n.chatsEmptyMessage,
                      actionLabel: l10n.browseAds,
                      onAction: () => context.go(AppRoutes.home),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: inbox.refresh,
                child: ListView.separated(
                  physics: pageRefreshPhysics,
                  itemCount: conversations.length,
                  separatorBuilder: (context, index) => const _ChatDivider(),
                  itemBuilder: (context, index) {
                    final item = conversations[index];
                    return _ChatTile(
                      item: item,
                      presence: item.peerId == null
                          ? null
                          : _online[item.peerId!],
                      canDelete: !isLiveSupportConversation(item, _supportId),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _deleteConversation(BuildContext context, String id) async {
  final confirmed = await confirmDeleteConversation(context);
  if (!confirmed || !context.mounted) return;
  final removed = await ChatInboxScope.of(context).deleteConversation(id);
  if (removed || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(context.l10n.chatDeleteFailed, textAlign: TextAlign.center),
    ),
  );
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({
    required this.item,
    required this.presence,
    required this.canDelete,
  });

  final ChatSummary item;
  final UserPresenceView? presence;
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unread = item.unreadCount > 0;
    final title = item.title.trim().isEmpty
        ? l10n.chatConversation
        : item.title;
    final online = presence?.online == true;
    final preview = item.preview.trim().isEmpty
        ? l10n.chatPreviewEmpty
        : item.preview.trim();
    final initial = title.isEmpty
        ? '?'
        : String.fromCharCode(title.runes.first);
    final tile = ListTile(
      key: Key('chat-${item.id}'),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      horizontalTitleGap: _chatTitleGap,
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: _chatAvatarDiameter / 2,
            backgroundColor: context.palette.silver100,
            backgroundImage: item.avatarUrl == null
                ? null
                : NetworkImage(item.avatarUrl!),
            child: item.avatarUrl == null
                ? Text(initial, style: Theme.of(context).textTheme.titleMedium)
                : null,
          ),
          if (online)
            PositionedDirectional(
              end: -1,
              bottom: -1,
              child: Container(
                key: Key('chat-online-${item.id}'),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF1FA855),
                  shape: BoxShape.circle,
                  border: Border.all(color: context.palette.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    title,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            _chatStamp(item.updatedAt),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: unread
                  ? const Color(0xFF1FA855)
                  : context.palette.textTertiary,
            ),
          ),
        ],
      ),
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              preview,
              textAlign: TextAlign.start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.palette.textSecondary,
                fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (unread)
            Container(
              key: Key('chat-unread-${item.id}'),
              margin: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: const BoxDecoration(
                color: Color(0xFF1FA855),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Text(
                item.unreadCount > 99 ? '99+' : '${item.unreadCount}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      onTap: () => context.push(AppRoutes.conversationPath(item.id)),
      onLongPress: canDelete
          ? () => _deleteConversation(context, item.id)
          : null,
    );
    final row = unread
        ? ColoredBox(color: const Color(0xFFE7F4EA), child: tile)
        : tile;
    if (!canDelete) return row;
    return _SwipeToDelete(
      id: item.id,
      onDelete: () => _deleteConversation(context, item.id),
      child: row,
    );
  }
}

/// A physical swipe to the right, toward the iPhone power button, reveals
/// delete. The trash stays on the physical left in Arabic and English.
class _SwipeToDelete extends StatefulWidget {
  const _SwipeToDelete({
    required this.id,
    required this.onDelete,
    required this.child,
  });

  final String id;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<_SwipeToDelete>
    with SingleTickerProviderStateMixin {
  static const _reveal = 76.0;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.medium,
    upperBound: _reveal,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails details) {
    // Positive x is physical right, toward the power button, in both locales.
    final delta = details.delta.dx;
    _controller.value = (_controller.value + delta).clamp(0, _reveal);
  }

  void _end(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final open =
        velocity > 250 || (velocity > -250 && _controller.value > _reveal / 2);
    _controller.animateTo(open ? _reveal : 0, curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final open = _controller.value;
          return Stack(
            children: [
              Transform.translate(offset: Offset(open, 0), child: child),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: open,
                child: ColoredBox(
                  color: context.palette.error,
                  child: open < 36
                      ? const SizedBox.shrink()
                      : IconButton(
                          key: Key('chat-swipe-delete-${widget.id}'),
                          tooltip: context.l10n.chatDelete,
                          onPressed: widget.onDelete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          );
        },
        child: GestureDetector(
          onHorizontalDragUpdate: _drag,
          onHorizontalDragEnd: _end,
          child: ColoredBox(
            color: context.palette.surface,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

String _chatStamp(DateTime value) {
  final local = value.toLocal();
  final now = DateTime.now();
  String two(int number) => number.toString().padLeft(2, '0');
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return '${two(local.hour)}:${two(local.minute)}';
  }
  return '${two(local.day)}/${two(local.month)}';
}

const double _chatAvatarDiameter = 48;
const double _chatTitleGap = 16;

/// Starts at the message column, after the avatar, in both RTL and LTR.
const double _chatDividerInset =
    AppSpacing.md + _chatAvatarDiameter + _chatTitleGap;

class _ChatDivider extends StatelessWidget {
  const _ChatDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: _chatDividerInset),
      child: SizedBox(
        key: const Key('chat-divider'),
        height: 0.5,
        child: ColoredBox(color: context.palette.hairline),
      ),
    );
  }
}

class _InboxSkeleton extends StatelessWidget {
  const _InboxSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 8,
      separatorBuilder: (context, index) => const _ChatDivider(),
      itemBuilder: (context, index) => ListTile(
        leading: CircleAvatar(backgroundColor: context.palette.silver100),
        title: Container(height: 12, color: context.palette.silver100),
        subtitle: Container(height: 10, color: context.palette.silver50),
      ),
    );
  }
}
