import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import '../../../shared/widgets/content_text.dart';
import 'package:go_router/go_router.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/notifications/unread_scope.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../ads/domain/ad.dart';
import '../../ads/presentation/cached_public_image.dart';
import '../../ads/presentation/listing_price_label.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../auth/presentation/auth_required_view.dart';
import '../../safety/domain/safety_models.dart';
import '../../safety/presentation/report_sheet.dart';
import '../application/chat_inbox.dart';
import '../data/chat_repository.dart';
import '../domain/chat_models.dart';
import 'delete_conversation_dialog.dart';
import 'leave_draft_dialog.dart';
import 'live_support_prompts.dart';

String _messageClientId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

Future<bool> _confirmBlock(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.chatBlockTitle, textAlign: TextAlign.center),
      content: Text(l10n.chatBlockBody, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('chat-block-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.chatBlock),
        ),
      ],
    ),
  );
  return confirmed == true;
}

class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.id}) : listingId = null;

  /// Opens (or reuses) the listing thread after this screen is already visible.
  const ConversationScreen.forListing({super.key, required this.listingId})
    : id = '';

  final String id;
  final String? listingId;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _controller = TextEditingController();
  final _history = ScrollController();
  final _messages = <ChatMessage>[];
  var _hasMore = false;
  var _loadingEarlier = false;
  StreamSubscription<ChatMessage>? _subscription;
  StreamSubscription<ChatReceipt>? _receipts;
  StreamSubscription<void>? _presenceWatch;
  StreamSubscription<void>? _peerLive;
  StreamSubscription<bool>? _typing;
  Timer? _typingIdle;
  Timer? _typingClear;
  late String _conversationId = widget.id;
  String _title = '';
  String? _listingId;
  Ad? _listingPreview;
  var _listingMissing = false;
  var _peerVerified = false;
  var _peerCompany = false;
  String? _peerId;
  String? _companyId;
  String? _blockUserId;
  var _blockedByMe = false;
  var _messagingClosed = false;
  var _liveSupport = false;
  var _supportAgent = false;
  var _supportResolved = false;
  var _assist = LiveAssistSession.start();
  UserPresenceView? _presence;
  ChatReceipt _receipt = const ChatReceipt();
  var _receiptLive = false;
  var _otherTyping = false;
  var _loading = true;
  var _sending = false;
  var _leaving = false;
  String? _error;
  ChatRepository? _chat;
  ChatInbox? _inbox;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chat = AppScope.of(context).chatRepository;
    _inbox = ChatInboxScope.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final supportCode = code == 'en' ? 'en' : 'ar';
    if (_assist.step == LiveAssistStep.choose &&
        _assist.topic == null &&
        _assist.languageCode != supportCode) {
      _assist = LiveAssistSession.start(languageCode: supportCode);
    }
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onDraft);
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    if (_conversationId.isNotEmpty) {
      _inbox?.conversationClosed(_conversationId);
    }
    _typingIdle?.cancel();
    _typingClear?.cancel();
    _controller.removeListener(_onDraft);
    _stopTyping();
    _subscription?.cancel();
    _receipts?.cancel();
    _presenceWatch?.cancel();
    _peerLive?.cancel();
    _typing?.cancel();
    _controller.dispose();
    _history.dispose();
    super.dispose();
  }

  void _watchPeer() {
    _peerLive?.cancel();
    final company = _peerCompany;
    final id = company ? _companyId : _peerId;
    if (id == null || id.isEmpty) return;
    _peerLive = AppScope.of(context).accountRepository
        .watchPublicSeller(id: id, company: company)
        .listen((_) => unawaited(_refreshPeerVerified()));
  }

  Future<void> _refreshPeerVerified() async {
    final company = _peerCompany;
    final id = company ? _companyId : _peerId;
    if (id == null || id.isEmpty || !mounted) return;
    final account = AppScope.of(context).accountRepository;
    try {
      final profile = company
          ? await account.fetchCompanyProfile(id)
          : await account.fetchUserProfile(id);
      if (mounted) setState(() => _peerVerified = profile.verified);
    } catch (_) {}
  }

  Future<void> _open() async {
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final chat = AppScope.of(context).chatRepository;
    final listingId = widget.listingId?.trim() ?? '';
    if (_conversationId.isEmpty && listingId.isNotEmpty) {
      try {
        _conversationId = await chat.startListingChat(listingId);
      } catch (error) {
        if (!mounted) return;
        final failure = error is ChatFailure ? error : ChatFailure('$error');
        setState(() {
          _loading = false;
          _error = failure.unavailable
              ? context.l10n.listingChatUnavailable
              : context.l10n.listingChatFailed;
        });
        return;
      }
      if (!mounted) return;
    }
    if (_conversationId.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.listingChatFailed;
      });
      return;
    }
    _subscription ??= chat
        .watchMessages(_conversationId)
        .listen(_add, onError: (_) {});
    _receipts ??= chat.watchReceipts(_conversationId).listen((receipt) {
      _receiptLive = true;
      if (mounted) setState(() => _receipt = receipt);
    }, onError: (_) {});
    _typing ??= chat
        .watchTyping(_conversationId)
        .listen(
          _showTyping,
          onError: (_) {
            _showTyping(false);
          },
        );
    _presenceWatch ??= chat.watchPresence().listen((_) {
      _loadPresence();
    }, onError: (_) {});
    try {
      final supportIdFuture = () async {
        try {
          return await chat.supportRecipientId();
        } catch (_) {
          return null;
        }
      }();
      final opened = await Future.wait<Object?>([
        chat.fetchConversation(_conversationId),
        chat.fetchMessages(_conversationId),
        chat.fetchReceipts(_conversationId),
        supportIdFuture,
      ]);
      final summary = opened[0]! as ChatSummary;
      var messages = opened[1]! as List<ChatMessage>;
      final receipt = opened[2]! as ChatReceipt;
      final supportId = opened[3] as String?;
      final live = isLiveSupportConversation(summary, supportId);
      final agent = isSupportAgentThread(summary, auth.account?.id, supportId);
      var hasMore = messages.length >= 40;
      if (live || agent) {
        final history = await _supportHistory(chat, messages);
        messages = history.messages;
        hasMore = history.hasMore;
      }
      final resolved =
          summary.supportResolved ||
          messages.any((message) => message.body == liveSupportResolvedNotice);
      if (!mounted) return;
      _inbox?.conversationOpened(_conversationId);
      setState(() {
        _title = summary.title;
        _listingId = summary.listingId;
        _peerVerified = summary.peerVerified;
        _peerCompany = summary.peerCompany;
        _peerId = summary.peerId;
        _companyId = summary.companyId;
        _blockUserId = summary.blockUserId ?? summary.peerId;
        _liveSupport = live;
        _supportAgent = agent;
        _supportResolved = resolved;
        if (resolved) _messagingClosed = true;
        if (!_receiptLive) _receipt = receipt;
        _messages
          ..clear()
          ..addAll(messages);
        _hasMore = hasMore;
        _loading = false;
        _error = null;
      });
      await Future.wait([
        _markNoticesRead(),
        _loadListing(summary.listingId),
        _loadPresence(),
        _loadBlock(),
      ]);
      _watchPeer();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadListing(String? id) async {
    if (id == null || id.isEmpty) return;
    try {
      final ad = await AppScope.of(context).adsRepository.fetchById(id);
      if (!mounted) return;
      setState(() {
        _listingPreview = ad;
        _listingMissing = ad == null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _listingMissing = true);
    }
  }

  Future<({List<ChatMessage> messages, bool hasMore})> _supportHistory(
    ChatRepository chat,
    List<ChatMessage> first,
  ) async {
    final messages = [...first];
    var hasMore = first.length >= 40;
    var guard = 0;
    while (hasMore && guard < 50 && messages.isNotEmpty) {
      guard++;
      final oldest = messages.first;
      final older = await chat.fetchMessages(
        _conversationId,
        before: oldest.createdAt,
        beforeId: oldest.id,
      );
      if (older.isEmpty ||
          older.every((item) => messages.any((have) => have.id == item.id))) {
        return (messages: messages, hasMore: false);
      }
      messages.insertAll(0, older);
      hasMore = older.length >= 40;
    }
    return (messages: messages, hasMore: hasMore);
  }

  Future<void> _loadEarlier() async {
    if (_loadingEarlier || !_hasMore || _messages.isEmpty) return;
    _loadingEarlier = true;
    final oldest = _messages.first;
    try {
      final older = await AppScope.of(context).chatRepository.fetchMessages(
        _conversationId,
        before: oldest.createdAt,
        beforeId: oldest.id,
      );
      if (!mounted) return;
      setState(() {
        _hasMore = older.length >= 40;
        _messages.insertAll(0, older);
      });
    } finally {
      _loadingEarlier = false;
    }
  }

  Future<void> _markNoticesRead() async {
    try {
      await AppScope.of(context).accountRepository.markNotificationsForEntity(
        entityType: 'conversation',
        entityId: _conversationId,
      );
      if (mounted) await UnreadScope.of(context).refresh();
    } catch (_) {}
  }

  Future<void> _loadBlock() async {
    final peer = _blockUserId;
    if (peer == null || !mounted) return;
    try {
      final state = await AppScope.of(context).chatRepository.blockState(peer);
      if (mounted) {
        setState(() {
          _blockedByMe = state.blockedByMe;
          _messagingClosed = state.messagingClosed || _supportResolved;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleBlock() async {
    final peer = _blockUserId;
    if (peer == null) return;
    if (!_blockedByMe) {
      final confirmed = await _confirmBlock(context);
      if (!confirmed || !mounted) return;
    }
    final chat = AppScope.of(context).chatRepository;
    try {
      if (_blockedByMe) {
        await chat.unblockUser(peer);
      } else {
        await chat.blockUser(peer);
      }
      if (!mounted) return;
      final state = await chat.blockState(peer);
      if (!mounted) return;
      setState(() {
        _blockedByMe = state.blockedByMe;
        _messagingClosed = state.messagingClosed || _supportResolved;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.chatBlockFailed,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
  }

  Future<void> _reportUser() async {
    final peer = _blockUserId;
    if (peer == null) return;
    await showReportSheet(context, kind: ReportKind.user, targetId: peer);
  }

  Future<void> _loadPresence() async {
    final peer = _peerId;
    if (peer == null || !mounted) return;
    try {
      final views = await AppScope.of(
        context,
      ).chatRepository.presenceFor([peer]);
      if (mounted) setState(() => _presence = views[peer]);
    } catch (_) {}
  }

  void _showTyping(bool active) {
    _typingClear?.cancel();
    if (!mounted) return;
    if (!active) {
      setState(() => _otherTyping = false);
      return;
    }
    setState(() => _otherTyping = true);
    _typingClear = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _otherTyping = false);
    });
  }

  void _onDraft() {
    final chat = _chat;
    if (chat == null) return;
    final typing = _controller.text.trim().isNotEmpty;
    chat.setTyping(conversationId: _conversationId, typing: typing);
    _typingIdle?.cancel();
    if (!typing) return;
    _typingIdle = Timer(const Duration(seconds: 2), () {
      chat.setTyping(conversationId: _conversationId, typing: false);
    });
  }

  void _stopTyping() {
    _chat?.setTyping(conversationId: _conversationId, typing: false);
  }

  void _add(ChatMessage message) {
    if (!mounted) return;
    final client = message.clientMessageId;
    final index = _messages.indexWhere(
      (item) =>
          item.id == message.id ||
          (client != null && item.clientMessageId == client),
    );
    if (index >= 0) {
      final current = _messages[index];
      setState(() {
        _messages[index] = message.copyWith(
          status: message.status == ChatSendStatus.pending
              ? current.status
              : ChatSendStatus.sent,
          clientMessageId: client ?? current.clientMessageId,
        );
      });
      return;
    }
    final pending = _messages.lastIndexWhere(
      (item) =>
          item.status == ChatSendStatus.pending &&
          item.mine &&
          message.mine &&
          item.body == message.body,
    );
    if (pending >= 0) {
      setState(() {
        _messages[pending] = message.copyWith(
          status: ChatSendStatus.sent,
          clientMessageId: _messages[pending].clientMessageId,
        );
      });
      return;
    }
    final position = _history.hasClients ? _history.position : null;
    final awayFromLatest = position != null && position.pixels > 48;
    final beforePixels = position?.pixels ?? 0;
    final beforeExtent = position?.maxScrollExtent ?? 0;
    setState(() {
      _messages.add(message);
      if (message.body == liveSupportResolvedNotice) {
        _supportResolved = true;
        _messagingClosed = true;
      }
    });
    if (!message.mine) _inbox?.conversationOpened(_conversationId);
    if (!awayFromLatest) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_history.hasClients) return;
      final delta = _history.position.maxScrollExtent - beforeExtent;
      if (delta <= 0) return;
      final target = (beforePixels + delta).clamp(
        0.0,
        _history.position.maxScrollExtent,
      );
      if ((_history.position.pixels - target).abs() < 1) return;
      _history.jumpTo(target);
    });
  }

  Future<void> _send([String? preset]) async {
    if (_messagingClosed || _supportResolved) return;
    if (_liveSupport &&
        _assist.step == LiveAssistStep.describe &&
        preset == null) {
      await _sendHandoff();
      return;
    }
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    final clientId = _messageClientId();
    final pending = ChatMessage(
      id: clientId,
      senderId: AppScope.of(context).authController.account?.id,
      body: text,
      createdAt: DateTime.now(),
      mine: true,
      conversationId: _conversationId,
      clientMessageId: clientId,
      status: ChatSendStatus.pending,
    );
    if (preset == null) _controller.clear();
    _stopTyping();
    _add(pending);
    _inbox?.noteOutgoing(
      conversationId: _conversationId,
      preview: text,
      at: pending.createdAt,
      title: _title,
    );
    await _deliver(pending);
  }

  /// Stores the problem only after the database returns the row.
  Future<void> _sendHandoff() async {
    final body = _assist.handoffBody(_controller.text);
    if (body == null || _sending) return;
    if (body.length > 4000) {
      _showSendError(const ChatFailure('invalid_message'));
      return;
    }
    final clientId = _messageClientId();
    setState(() => _sending = true);
    try {
      final message = await AppScope.of(context).chatRepository.sendText(
        conversationId: _conversationId,
        body: body,
        clientMessageId: clientId,
      );
      if (!mounted) return;
      setState(() => _assist = _assist.markHandedOff());
      _controller.clear();
      _add(
        message.copyWith(
          status: ChatSendStatus.sent,
          clientMessageId: clientId,
        ),
      );
      _inbox?.noteOutgoing(
        conversationId: _conversationId,
        preview: message.body,
        at: message.createdAt,
        title: _title,
      );
    } catch (error) {
      if (!mounted) return;
      _showSendError(error is ChatFailure ? error : ChatFailure('$error'));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _retry(ChatMessage message) async {
    final clientId = message.clientMessageId;
    if (clientId == null || _sending || _messagingClosed) return;
    final index = _messages.indexWhere(
      (item) => item.clientMessageId == clientId,
    );
    if (index < 0) return;
    setState(() {
      _messages[index] = _messages[index].copyWith(
        status: ChatSendStatus.pending,
      );
    });
    await _deliver(_messages[index]);
  }

  Future<void> _deliver(ChatMessage pending) async {
    setState(() => _sending = true);
    try {
      final message = await AppScope.of(context).chatRepository.sendText(
        conversationId: _conversationId,
        body: pending.body,
        clientMessageId: pending.clientMessageId,
      );
      if (!mounted) return;
      _add(
        message.copyWith(
          status: ChatSendStatus.sent,
          clientMessageId: pending.clientMessageId ?? message.clientMessageId,
        ),
      );
      _inbox?.noteOutgoing(
        conversationId: _conversationId,
        preview: message.body,
        at: message.createdAt,
        title: _title,
      );
    } catch (error) {
      if (!mounted) return;
      final failure = error is ChatFailure ? error : ChatFailure('$error');
      final index = _messages.indexWhere(
        (item) => item.clientMessageId == pending.clientMessageId,
      );
      setState(() {
        final closed = _closesMessaging(failure);
        if (closed) _messagingClosed = true;
        if (failure.message.toLowerCase().contains(
          'support_conversation_resolved',
        )) {
          _supportResolved = true;
        }
        if (index >= 0) {
          _messages[index] = _messages[index].copyWith(
            status: ChatSendStatus.failed,
          );
        }
      });
      _showSendError(failure);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteConversation() async {
    if (_liveSupport) return;
    final confirmed = await confirmDeleteConversation(context);
    if (!confirmed || !mounted) return;
    final inbox = _inbox;
    if (inbox == null) return;
    final removed = await inbox.deleteConversation(_conversationId);
    if (!mounted) return;
    if (!removed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.chatDeleteFailed,
            textAlign: TextAlign.center,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  List<ChatMessage> get _thread {
    final assistant = _liveSupport && !_supportResolved;
    return liveSupportThread(
      liveSupport: _liveSupport,
      step: assistant ? _assist.step : LiveAssistStep.human,
      stored: _messages,
      bubbles: assistant ? _assist.bubbles : const [],
    );
  }

  bool _closesMessaging(ChatFailure failure) {
    final text = failure.message.toLowerCase();
    return text.contains('user_blocked') ||
        text.contains('support_conversation_resolved');
  }

  void _showSendError(ChatFailure failure) {
    if (!mounted) return;
    final l10n = context.l10n;
    final text = failure.message.toLowerCase();
    final message = text.contains('support_conversation_resolved')
        ? l10n.liveSupportResolved
        : text.contains('invalid_message')
        ? l10n.liveSupportMessageInvalid
        : text.contains('user_blocked')
        ? l10n.chatMessagingClosed
        : l10n.liveSupportSendFailed;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, textAlign: TextAlign.center)),
    );
  }

  Future<void> _resolveSupport() async {
    if (!_supportAgent || _supportResolved || _sending) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.liveSupportResolveTitle, textAlign: TextAlign.center),
        content: Text(l10n.liveSupportResolveBody, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.authCancel),
          ),
          FilledButton(
            key: const Key('support-resolve-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.liveSupportResolve),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _sending = true);
    try {
      final message = await AppScope.of(
        context,
      ).chatRepository.closeSupportConversation(_conversationId);
      if (!mounted) return;
      setState(() {
        _supportResolved = true;
        _messagingClosed = true;
      });
      _add(message);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.liveSupportResolveFailed,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _chooseSupport(String choice) {
    final next = _assist.select(choice);
    if (identical(next, _assist)) return;
    setState(() => _assist = next);
  }

  Widget _supportChoices() {
    final choices = _assist.choices;
    if (!_liveSupport || choices.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final choice in choices)
              ActionChip(
                key: Key('live-support-$choice'),
                label: Text(choice),
                onPressed: _sending ? null : () => _chooseSupport(choice),
              ),
          ],
        ),
      ),
    );
  }

  Widget _composer(BuildContext context, AppLocalizations l10n) {
    if (_supportResolved) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Text(
            l10n.liveSupportResolved,
            key: const Key('support-resolved'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final solvedLocally = _liveSupport && _assist.step == LiveAssistStep.solved;
    if (solvedLocally) return const SizedBox.shrink();
    final showInput = !_liveSupport || _assist.acceptsText;
    final showChoices = _liveSupport && _assist.choices.isNotEmpty;
    if (!showInput && !showChoices) return const SizedBox.shrink();
    return Material(
      key: const Key('live-support-composer'),
      color: context.palette.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showChoices) _supportChoices(),
              if (showInput) ...[
                if (_otherTyping)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Text(
                      l10n.chatTyping,
                      key: const Key('chat-typing'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (_messagingClosed)
                  Text(
                    _blockedByMe ? l10n.chatBlocked : l10n.chatMessagingClosed,
                    key: Key(
                      _blockedByMe ? 'chat-blocked' : 'chat-messaging-closed',
                    ),
                    textAlign: TextAlign.center,
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('chat-message'),
                          controller: _controller,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 4000,
                          textAlign: TextAlign.start,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: l10n.chatHint,
                            counterText: '',
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('chat-send'),
                        tooltip: l10n.chatSend,
                        onPressed: _send,
                        icon: Icon(
                          Icons.send_rounded,
                          textDirection: Directionality.of(context),
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = AppScope.of(context).authController;
    final title = _title.trim().isEmpty ? l10n.chatConversation : _title;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final ready = auth.isSignedIn && !_loading && _error == null;
        return PopScope(
          canPop: _controller.text.trim().isEmpty,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop || _leaving) return;
            _leaving = true;
            final leave = await confirmLeaveDraft(context);
            _leaving = false;
            if (leave && context.mounted) Navigator.of(context).pop();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: const AppBackButton(),
              title: _Title(
                title: title,
                presence: _presence,
                typing: _otherTyping,
                verified: _peerVerified,
                company: _peerCompany,
                administrator: AdministratorDirectory.isAdministrator(
                  _blockUserId,
                ),
              ),
              actions: [
                if (ready && _supportAgent && !_supportResolved)
                  TextButton(
                    key: const Key('support-resolve'),
                    onPressed: _sending ? null : _resolveSupport,
                    child: Text(l10n.liveSupportResolve),
                  ),
                if (ready && _supportAgent)
                  IconButton(
                    key: const Key('support-agent-delete'),
                    tooltip: l10n.chatDelete,
                    onPressed: _deleteConversation,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                if (ready && !_liveSupport && !_supportAgent)
                  PopupMenuButton<String>(
                    key: const Key('chat-menu'),
                    tooltip: l10n.chatDelete,
                    icon: const Icon(Icons.more_horiz_rounded),
                    onSelected: (value) {
                      if (value == 'delete') _deleteConversation();
                      if (value == 'block') _toggleBlock();
                      if (value == 'report') _reportUser();
                    },
                    itemBuilder: (context) => [
                      if (_blockUserId != null) ...[
                        PopupMenuItem(
                          key: const Key('chat-report'),
                          value: 'report',
                          child: Text(l10n.reportUser),
                        ),
                        PopupMenuItem(
                          key: const Key('chat-block'),
                          value: 'block',
                          child: Text(
                            _blockedByMe ? l10n.chatUnblock : l10n.chatBlock,
                          ),
                        ),
                      ],
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(l10n.chatDelete),
                      ),
                    ],
                  ),
              ],
            ),
            body: Column(
              children: [
                if (_listingId != null && _listingId!.isNotEmpty)
                  _ListingPreview(
                    listingId: _listingId!,
                    ad: _listingPreview,
                    missing: _listingMissing,
                  ),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (!auth.isSignedIn) {
                        return AuthRequiredView(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: l10n.authRequiredTitle,
                          message: l10n.chatsAuthMessage,
                        );
                      }
                      if (_loading && _messages.isEmpty) {
                        return const _ChatSkeleton();
                      }
                      if (_error != null && _messages.isEmpty) {
                        return EmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: l10n.menuCouldNotLoad,
                          message: l10n.listingChatFailed,
                          actionLabel: l10n.authRetry,
                          onAction: () {
                            setState(() {
                              _loading = true;
                              _error = null;
                            });
                            _open();
                          },
                        );
                      }
                      final thread = _thread;
                      return thread.isEmpty
                          ? Center(
                              child: Text(
                                l10n.chatThreadEmpty,
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.builder(
                              controller: _history,
                              reverse: true,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              itemCount: thread.length + (_hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (_hasMore && index == thread.length) {
                                  return TextButton(
                                    onPressed: _loadingEarlier
                                        ? null
                                        : _loadEarlier,
                                    child: Text(l10n.chatEarlier),
                                  );
                                }
                                final message =
                                    thread[thread.length - 1 - index];
                                return _Bubble(
                                  message: message,
                                  receipt: _receipt,
                                  onRetry: () => _retry(message),
                                );
                              },
                            );
                    },
                  ),
                ),
                if (ready) _composer(context, l10n),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ListingPreview extends StatelessWidget {
  const _ListingPreview({
    required this.listingId,
    required this.ad,
    required this.missing,
  });

  final String listingId;
  final Ad? ad;
  final bool missing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final listing = ad;
    final price = listing == null
        ? null
        : listing.price == null && !listing.onBid
        ? null
        : listingPriceLabel(l10n, listing);
    final image = listing != null && listing.imageUrls.isNotEmpty
        ? listing.imageUrls.first
        : null;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: InkWell(
        key: const Key('chat-listing-preview'),
        onTap: listing == null
            ? null
            : () => context.push(AppRoutes.listingPath(listingId)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.palette.hairline)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: image == null
                      ? ColoredBox(color: context.palette.silver50)
                      : CachedPublicImage(
                          url: image,
                          fit: BoxFit.cover,
                          fallback: ColoredBox(color: context.palette.silver50),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ContentText(
                      listing?.title ?? l10n.listingNotFoundMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (price != null)
                      Text(
                        price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    else if (missing && listing == null)
                      const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.title,
    required this.presence,
    required this.typing,
    required this.verified,
    this.administrator = false,
    this.company = false,
  });

  final String title;
  final UserPresenceView? presence;
  final bool typing;
  final bool verified;
  final bool administrator;
  final bool company;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final online = presence?.online == true;
    assert(
      verified == verified &&
          administrator == administrator &&
          company == company,
    );
    final lastSeen = presence?.lastSeen;
    final status = typing
        ? l10n.chatTyping
        : online
        ? l10n.chatOnline
        : lastSeen == null
        ? l10n.chatOffline
        : l10n.chatLastSeen(_stamp(lastSeen));
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (online)
              Container(
                key: const Key('chat-presence'),
                width: 8,
                height: 8,
                margin: const EdgeInsetsDirectional.only(end: 6),
                decoration: const BoxDecoration(
                  color: Color(0xFF1FA855),
                  shape: BoxShape.circle,
                ),
              ),
            Flexible(
              child: Text(
                status,
                key: const Key('chat-status'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _stamp(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }
}

String _bubbleStamp(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.receipt,
    required this.onRetry,
  });

  final ChatMessage message;
  final ChatReceipt receipt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = message.display(context.l10n.chatAttachment);
    final state = message.mine && message.status == ChatSendStatus.sent
        ? messageReceipt(
            createdAt: message.createdAt,
            deliveredAt: receipt.deliveredAt,
            readAt: receipt.readAt,
          )
        : null;
    return Align(
      alignment: message.mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: message.mine
              ? (Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF005C4B)
                    : const Color(0xFFD9FDD3))
              : context.palette.surface,
          borderRadius: AppRadii.lgAll,
          border: message.mine
              ? null
              : Border.all(color: context.palette.silver100),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContentText(
              text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                height: 1.35,
                color: message.mine
                    ? (Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : const Color(0xFF111B21))
                    : null,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                _bubbleStamp(message.createdAt),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: message.mine
                      ? const Color(0xFF667781)
                      : context.palette.textTertiary,
                ),
              ),
            ),
            if (message.status == ChatSendStatus.pending)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  context.l10n.chatSending,
                  key: const Key('chat-send-pending'),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            if (message.status == ChatSendStatus.failed)
              TextButton(
                key: const Key('chat-send-retry'),
                onPressed: onRetry,
                child: Text(context.l10n.chatSendFailed),
              ),
            if (state != null) _Receipt(state: state),
          ],
        ),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt({required this.state});

  final MessageReceipt state;

  @override
  Widget build(BuildContext context) {
    final read = state == MessageReceipt.read;
    final delivered = state != MessageReceipt.sent;
    final color = read ? const Color(0xFF3D8BFF) : const Color(0xFF667781);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        delivered ? '✓✓' : '✓',
        key: Key(
          read
              ? 'chat-receipt-read'
              : delivered
              ? 'chat-receipt-delivered'
              : 'chat-receipt-sent',
        ),
        textAlign: TextAlign.end,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = context.palette.silver100;
    Widget bar(double width) => Container(
      width: width,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        for (var index = 0; index < 6; index++)
          Align(
            alignment: index.isEven
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.centerEnd,
            child: Container(
              width: 180,
              height: 42,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: color,
                borderRadius: AppRadii.lgAll,
              ),
            ),
          ),
        bar(120),
      ],
    );
  }
}
