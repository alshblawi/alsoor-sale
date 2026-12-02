import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/notifications/unread_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/client_key.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/auth_required_view.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/empty_state.dart';
import '../data/account_repository.dart';
import '../domain/account_failure.dart';
import '../domain/account_models.dart';
import 'account_format.dart';
import 'account_messages.dart';
import 'menu_page.dart';

enum SupportDeskKind {
  technical,
  advertising,
  accountVerification,
  administration,
}

const technicalSupportCategories = [
  'التطبيق يعلق أو ينهار.',
  'مشكلة تسجيل الدخول أو إنشاء الحساب.',
  'الصور أو الفيديوهات ما تترفع.',
  'الإشعارات ما توصل.',
  'مشكلة في البحث أو الفلاتر.',
  'المحادثات ما تشتغل.',
  'مشكلة في تحديث بيانات الحساب.',
  'التطبيق يعطي رسائل خطأ.',
];

const administrationRequestCategories = [
  'طلب عرض إعلان في الصفحة الرئيسية',
  'الاعتراض على حظر الحساب.',
  'الاعتراض على حذف إعلان.',
  'الإبلاغ عن حساب مخالف.',
  'التبليغ عن إعلان احتيالي أو مضلل.',
  'الشكوى على مستخدم آخر.',
  'الاعتراض على قرار إداري.',
  'طلب مراجعة قرار رفض توثيق الحساب.',
];

class SupportScreen extends StatelessWidget {
  const SupportScreen({
    super.key,
    this.kind = SupportDeskKind.technical,
    this.subjectOverride,
  });

  final SupportDeskKind kind;
  final String? subjectOverride;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final advertising = kind == SupportDeskKind.advertising;
    final verification = kind == SupportDeskKind.accountVerification;
    final administration = kind == SupportDeskKind.administration;
    return SignedInGate(
      title: advertising
          ? l10n.carouselAdvertisingTitle
          : verification
          ? l10n.accountVerificationTitle
          : administration
          ? l10n.menuContactAdministration
          : l10n.menuSupport,
      message: advertising
          ? l10n.carouselAdvertisingAuth
          : verification
          ? l10n.accountVerificationAuth
          : l10n.menuAuthSupport,
      icon: advertising
          ? Icons.campaign_rounded
          : verification
          ? Icons.verified_outlined
          : Icons.support_agent_rounded,
      returnPath: advertising
          ? AppRoutes.carouselAdvertising
          : verification
          ? AppRoutes.accountVerification
          : administration
          ? AppRoutes.administration
          : null,
      child: SupportInbox(kind: kind, subjectOverride: subjectOverride),
    );
  }
}

class SupportInbox extends StatefulWidget {
  const SupportInbox({
    super.key,
    this.kind = SupportDeskKind.technical,
    this.subjectOverride,
  });

  final SupportDeskKind kind;
  final String? subjectOverride;

  @override
  State<SupportInbox> createState() => _SupportInboxState();
}

class _SupportInboxState extends State<SupportInbox> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _search = TextEditingController();
  String? _status;
  List<SupportTicketSummary>? _tickets;
  AccountFailure? _error;
  String? _formError;
  var _loading = true;
  var _sending = false;
  var _started = false;
  var _admin = false;
  String? _clientKey;
  StreamSubscription<void>? _live;
  AuthController? _auth;

  bool get _advertising => widget.kind == SupportDeskKind.advertising;

  bool get _verification => widget.kind == SupportDeskKind.accountVerification;

  bool get _administration => widget.kind == SupportDeskKind.administration;

  bool get _categorized =>
      widget.kind == SupportDeskKind.technical || _administration;

  List<String> get _choices => _administration
      ? administrationRequestCategories
      : technicalSupportCategories;

  String? _chosenCategory;

  String get _prefix => switch (widget.kind) {
    SupportDeskKind.advertising => 'advertising',
    SupportDeskKind.accountVerification => 'verification',
    SupportDeskKind.administration => 'administration',
    SupportDeskKind.technical => 'support',
  };

  String? get _category => switch (widget.kind) {
    SupportDeskKind.advertising => 'advertising',
    SupportDeskKind.accountVerification => 'account',
    SupportDeskKind.administration => 'other',
    SupportDeskKind.technical => 'technical',
  };

  String get _department => switch (widget.kind) {
    SupportDeskKind.advertising => 'advertising',
    SupportDeskKind.accountVerification => 'verification',
    SupportDeskKind.administration => 'administration',
    SupportDeskKind.technical => 'technical',
  };

  String _seedSubject(AppLocalizations l10n) => switch (widget.kind) {
    SupportDeskKind.advertising => l10n.carouselAdvertisingSubject,
    SupportDeskKind.accountVerification => l10n.accountVerificationSubject,
    SupportDeskKind.administration => '',
    SupportDeskKind.technical => '',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      _listenToAuth();
      return;
    }
    _started = true;
    _listenToAuth();
    final override = widget.subjectOverride?.trim() ?? '';
    final seeded = override.isNotEmpty ? override : _seedSubject(context.l10n);
    if (seeded.isNotEmpty) _subject.text = seeded;
    _load();
    _live = AppScope.of(context).accountRepository.watchSupportDesk().listen((
      _,
    ) {
      if (mounted) _load();
    });
  }

  @override
  void didUpdateWidget(SupportInbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind == widget.kind) return;
    _subject.text = _seedSubject(context.l10n);
    _message.clear();
    _clientKey = null;
    _formError = null;
    _error = null;
    _load();
  }

  void _listenToAuth() {
    final auth = AppScope.of(context).authController;
    if (identical(_auth, auth)) return;
    _auth?.removeListener(_onAuth);
    _auth = auth..addListener(_onAuth);
  }

  void _onAuth() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    _live?.cancel();
    _subject.dispose();
    _message.dispose();
    _search.dispose();
    super.dispose();
  }

  AccountRepository get _repository => AppScope.of(context).accountRepository;

  Future<void> _load() async {
    final repository = _repository;
    setState(() => _loading = true);
    try {
      var admin = false;
      try {
        admin = await repository.currentUserIsAdmin();
      } on AccountFailure {
        admin = false;
      }
      final tickets = await repository.fetchSupportTickets(
        query: admin ? _search.text : '',
        status: admin ? _status : null,
        department: _department,
      );
      if (!mounted) return;
      setState(() {
        _admin = admin;
        _tickets = tickets;
        _error = null;
      });
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    if (_categorized) {
      final chosen = _chosenCategory;
      if (chosen == null || !_choices.contains(chosen)) {
        setState(() => _formError = l10n.supportCategoryHeading);
        return;
      }
      _subject.text = chosen;
    }
    final extra = _message.text.trim();
    final body = _verification && extra.isEmpty ? _subject.text : _message.text;
    final field = validateSupportDraft(subject: _subject.text, body: body);
    if (field != null) {
      setState(() => _formError = supportFieldMessage(l10n, field));
      return;
    }
    final repository = _repository;
    setState(() {
      _sending = true;
      _formError = null;
      _error = null;
    });
    try {
      final key = _clientKey ??= newClientKey();
      final id = await repository.openSupportTicket(
        subject: _subject.text,
        body: body,
        category: _category ?? 'technical',
        clientKey: key,
        department: _department,
      );
      if (!mounted) return;
      _clientKey = null;
      _subject.clear();
      _message.clear();
      _chosenCategory = null;
      if (_verification) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.accountVerificationSent)));
      }
      await _load();
      if (!mounted) return;
      context.push(
        _advertising
            ? AppRoutes.carouselAdvertisingThreadPath(id)
            : AppRoutes.supportThreadPath(id),
      );
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final tickets = _tickets;
    final alreadyVerified = _verification && _auth?.profile?.isVerified == true;
    return RefreshIndicator(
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
                  _advertising
                      ? l10n.carouselAdvertisingEmptyMessage
                      : _verification
                      ? l10n.accountVerificationExplanation
                      : l10n.menuSupportRefreshHint,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
                const SizedBox(height: AppSpacing.md),
                AccountCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (alreadyVerified)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.accountVerificationAlready,
                                  key: const Key('verification-already'),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          Text(
                            _advertising
                                ? l10n.carouselAdvertisingNew
                                : _verification
                                ? l10n.accountVerificationTitle
                                : l10n.menuSupportNew,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (_categorized)
                            DropdownButtonFormField<String>(
                              key: Key('$_prefix-category'),
                              initialValue: _chosenCategory,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.supportCategoryHeading,
                              ),
                              items: [
                                for (final choice in _choices)
                                  DropdownMenuItem(
                                    value: choice,
                                    child: Text(choice),
                                  ),
                              ],
                              onChanged: _sending
                                  ? null
                                  : (value) => setState(() {
                                      _chosenCategory = value;
                                      _subject.text = value ?? '';
                                    }),
                            )
                          else
                            TextField(
                              key: Key('$_prefix-subject'),
                              controller: _subject,
                              textInputAction: TextInputAction.next,
                              maxLength: 150,
                              decoration: InputDecoration(
                                labelText: l10n.menuSupportSubject,
                                counterText: '',
                              ),
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            key: Key('$_prefix-message'),
                            controller: _message,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: 5000,
                            decoration: InputDecoration(
                              labelText: _verification
                                  ? l10n.accountVerificationMessageLabel
                                  : l10n.menuSupportMessage,
                              counterText: '',
                            ),
                          ),
                          if (_formError != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _formError!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: context.palette.error,
                              ),
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              accountFailureMessage(l10n, _error!),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: context.palette.error,
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                key: Key('$_prefix-retry'),
                                onPressed: _sending ? null : _send,
                                child: Text(l10n.authRetry),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FilledButton(
                              key: Key('$_prefix-send'),
                              onPressed: _sending ? null : _send,
                              child: Text(l10n.menuSupportSend),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_admin) ...[
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    key: const Key('support-search'),
                    controller: _search,
                    decoration: InputDecoration(hintText: l10n.adminSearch),
                    onSubmitted: (_) => _load(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      for (final status in const [
                        null,
                        'open',
                        'in_progress',
                        'resolved',
                        'closed',
                      ])
                        FilterChip(
                          label: Text(
                            status == null
                                ? l10n.adminSearch
                                : ticketStatusLabel(l10n, status),
                          ),
                          selected: _status == status,
                          onSelected: (_) {
                            setState(() => _status = status);
                            _load();
                          },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (_loading && tickets == null)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (tickets == null)
                  EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: l10n.menuCouldNotLoad,
                    message: accountFailureMessage(
                      l10n,
                      _error ??
                          const AccountFailure(AccountFailureKind.unknown),
                    ),
                    actionLabel: l10n.authRetry,
                    onAction: _load,
                  )
                else if (tickets.isEmpty)
                  EmptyState(
                    icon: _advertising
                        ? Icons.campaign_rounded
                        : Icons.support_agent_rounded,
                    title: _advertising
                        ? l10n.carouselAdvertisingEmptyTitle
                        : l10n.menuSupportEmptyTitle,
                    message: _advertising
                        ? l10n.carouselAdvertisingEmptyMessage
                        : l10n.menuSupportEmptyMessage,
                  )
                else
                  AccountCard(
                    child: Column(
                      children: [
                        for (
                          var index = 0;
                          index < tickets.length;
                          index++
                        ) ...[
                          if (index > 0) const Divider(height: 1),
                          ListTile(
                            leading: tickets[index].unread
                                ? Icon(
                                    Icons.mark_chat_unread_outlined,
                                    key: Key(
                                      'support-unread-${tickets[index].id}',
                                    ),
                                    color: context.palette.accent,
                                  )
                                : const Icon(Icons.forum_outlined),
                            title: Text(tickets[index].subject),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                    if (tickets[index].requesterName != null)
                                      tickets[index].requesterName!,
                                    supportCategoryLabel(
                                      l10n,
                                      tickets[index].category,
                                    ),
                                    formatWhen(
                                      context,
                                      tickets[index].updatedAt,
                                    ),
                                  ].join(' · '),
                                ),
                                const SizedBox(height: 6),
                                SupportStatusBadge(
                                  key: Key(
                                    'support-status-${tickets[index].id}',
                                  ),
                                  status: tickets[index].status,
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push(
                              _advertising
                                  ? AppRoutes.carouselAdvertisingThreadPath(
                                      tickets[index].id,
                                    )
                                  : AppRoutes.supportThreadPath(
                                      tickets[index].id,
                                    ),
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
    );
  }
}

class SupportThreadScreen extends StatefulWidget {
  const SupportThreadScreen({
    super.key,
    required this.ticketId,
    this.kind = SupportDeskKind.technical,
  });

  final String ticketId;
  final SupportDeskKind kind;

  @override
  State<SupportThreadScreen> createState() => _SupportThreadScreenState();
}

class _SupportThreadScreenState extends State<SupportThreadScreen> {
  final _reply = TextEditingController();
  final _scroll = ScrollController();
  SupportThread? _thread;
  AccountFailure? _error;
  String? _formError;
  var _loading = true;
  var _sending = false;
  var _started = false;
  var _admin = false;
  String? _replyKey;
  StreamSubscription<void>? _live;
  Listenable? _auth;

  bool get _advertising => widget.kind == SupportDeskKind.advertising;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final auth = AppScope.of(context).authController;
    _auth = auth;
    if (_advertising && !auth.isSignedIn) {
      auth.addListener(_loadWhenSignedIn);
    } else {
      _load();
      _loadAdmin();
    }
    _live = AppScope.of(context).accountRepository
        .watchSupportThread(widget.ticketId)
        .listen((_) {
          if (mounted && !_sending) _load();
        });
  }

  @override
  void dispose() {
    _auth?.removeListener(_loadWhenSignedIn);
    _live?.cancel();
    _reply.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _loadWhenSignedIn() {
    if (!mounted) return;
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) return;
    auth.removeListener(_loadWhenSignedIn);
    _load();
    _loadAdmin();
  }

  Future<void> _loadAdmin() async {
    try {
      final admin = await AppScope.of(
        context,
      ).accountRepository.currentUserIsAdmin();
      if (mounted) setState(() => _admin = admin);
    } catch (_) {}
  }

  Future<void> _setCategory(String category) async {
    try {
      await AppScope.of(context).accountRepository.updateSupportTicket(
        ticketId: widget.ticketId,
        category: category,
      );
      if (mounted) await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _setStatus(String status) async {
    try {
      await AppScope.of(context).accountRepository.updateSupportTicket(
        ticketId: widget.ticketId,
        status: status,
      );
      if (mounted) await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  Future<void> _load() async {
    final repository = AppScope.of(context).accountRepository;
    try {
      final thread = await repository.fetchSupportThread(widget.ticketId);
      if (!mounted) return;
      setState(() {
        _thread = thread;
        _error = null;
        _loading = false;
      });
      _scrollToEnd();
      await _markRead();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _markRead() async {
    try {
      final repository = AppScope.of(context).accountRepository;
      await repository.markNotificationsForEntity(
        entityType: 'support_ticket',
        entityId: widget.ticketId,
      );
      await repository.markNotificationsForEntity(
        entityType: 'advertising_inquiry',
        entityId: widget.ticketId,
      );
      if (mounted) await UnreadScope.of(context).refresh();
    } catch (_) {}
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      if ((_scroll.offset - target).abs() < 1) return;
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final l10n = context.l10n;
    final trimmed = _reply.text.trim();
    if (trimmed.isEmpty || trimmed.length > 5000) {
      setState(() => _formError = l10n.menuSupportMessageInvalid);
      return;
    }
    final repository = AppScope.of(context).accountRepository;
    final current = _thread;
    final mine = AppScope.of(context).authController.account?.id;
    final key = _replyKey ??= newClientKey();
    setState(() {
      _sending = true;
      _formError = null;
      if (!_advertising && current != null) {
        _thread = SupportThread(
          subject: current.subject,
          status: current.status,
          category: current.category,
          requesterName: current.requesterName,
          messages: [
            ...current.messages,
            SupportChatMessage(
              id: 'pending-${DateTime.now().microsecondsSinceEpoch}',
              body: trimmed,
              isStaff: false,
              authorId: mine,
              createdAt: DateTime.now(),
            ),
          ],
        );
      }
    });
    if (!_advertising) {
      _reply.clear();
      _scrollToEnd();
    }
    try {
      await repository.sendSupportMessage(
        ticketId: widget.ticketId,
        body: trimmed,
        clientKey: key,
      );
      if (!mounted) return;
      _replyKey = null;
      if (_advertising) _reply.clear();
      await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      if (!_advertising) _reply.text = trimmed;
      setState(() {
        _error = error;
        if (!_advertising && current != null) _thread = current;
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _reopen() async {
    try {
      await AppScope.of(
        context,
      ).accountRepository.reopenSupportTicket(widget.ticketId);
      if (mounted) await _load();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final l10n = context.l10n;
        if (_advertising && !auth.isSignedIn) {
          return MenuPage(
            title: l10n.carouselAdvertisingTitle,
            body: AuthRequiredView(
              icon: Icons.campaign_rounded,
              title: l10n.authRequiredTitle,
              message: l10n.carouselAdvertisingAuth,
              returnPath: AppRoutes.carouselAdvertisingThreadPath(
                widget.ticketId,
              ),
            ),
          );
        }
        final thread = _thread;
        return MenuPage(
          title: _advertising
              ? l10n.carouselAdvertisingTitle
              : thread == null || thread.subject.isEmpty
              ? l10n.menuSupport
              : thread.subject,
          actions: [
            if (_admin && thread != null)
              PopupMenuButton<String>(
                key: const Key('support-admin-category'),
                tooltip: l10n.supportCategoryHeading,
                icon: const Icon(Icons.sell_outlined),
                onSelected: _setCategory,
                itemBuilder: (context) => [
                  for (final category in const [
                    'account',
                    'listing',
                    'company',
                    'chat',
                    'jobs',
                    'safety',
                    'technical',
                    'advertising',
                    'other',
                  ])
                    PopupMenuItem(
                      value: category,
                      child: Text(supportCategoryLabel(l10n, category)),
                    ),
                ],
              ),
            if (_admin && thread != null)
              PopupMenuButton<String>(
                key: const Key('support-admin-status'),
                onSelected: _setStatus,
                itemBuilder: (context) => [
                  for (final status in const [
                    'open',
                    'in_progress',
                    'resolved',
                    'closed',
                  ])
                    PopupMenuItem(
                      value: status,
                      child: Text(ticketStatusLabel(l10n, status)),
                    ),
                ],
              ),
            IconButton(
              tooltip: l10n.authRetry,
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          body: _loading && thread == null
              ? const Center(child: CircularProgressIndicator())
              : thread == null
              ? EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: l10n.menuCouldNotLoad,
                  message: accountFailureMessage(
                    l10n,
                    _error ?? const AccountFailure(AccountFailureKind.notFound),
                  ),
                  actionLabel: l10n.authRetry,
                  onAction: _load,
                )
              : Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          controller: _scroll,
                          physics: pageRefreshPhysics,
                          padding: context.contentPadding.copyWith(
                            top: AppSpacing.md,
                            bottom: AppSpacing.md,
                          ),
                          children: [
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  [
                                    if (_admin && thread.requesterName != null)
                                      thread.requesterName!,
                                    supportCategoryLabel(l10n, thread.category),
                                  ].join(' · '),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                SupportStatusBadge(
                                  key: const Key('support-status-badge'),
                                  status: thread.status,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              l10n.menuSupportRefreshHint,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                accountFailureMessage(l10n, _error!),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: context.palette.error),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            for (final message in thread.messages)
                              _Bubble(message: message),
                          ],
                        ),
                      ),
                    ),
                    if (thread.isClosed)
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            children: [
                              Text(
                                l10n.menuSupportClosed,
                                textAlign: TextAlign.center,
                              ),
                              if (_advertising) ...[
                                const SizedBox(height: AppSpacing.sm),
                                FilledButton(
                                  key: const Key('advertising-reopen'),
                                  onPressed: _reopen,
                                  child: Text(l10n.menuSupportReopen),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    else
                      _Composer(
                        controller: _reply,
                        sending: _sending,
                        error:
                            _formError ??
                            (_error == null
                                ? null
                                : accountFailureMessage(l10n, _error!)),
                        onSend: _send,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final SupportChatMessage message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final mine =
        message.authorId != null &&
        message.authorId == AppScope.of(context).authController.account?.id;
    final label = mine
        ? l10n.menuSupportYou
        : message.isStaff
        ? l10n.menuSupportStaff
        : l10n.menuSupportCustomer;
    final align = mine
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    return Align(
      alignment: align,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: mine
                ? context.palette.graphite
                : context.palette.surfaceMuted,
            borderRadius: AppRadii.lgAll,
            border: mine ? null : Border.all(color: context.palette.silver100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: mine
                      ? context.palette.onGraphite
                      : context.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                message.body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: mine ? context.palette.onGraphite : null,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                formatWhen(context, message.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: mine
                      ? context.palette.onGraphite
                      : context.palette.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.error,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final String? error;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: context.palette.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          error!,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: context.palette.error),
                        ),
                      ),
                      TextButton(
                        key: const Key('support-reply-retry'),
                        onPressed: sending ? null : onSend,
                        child: Text(l10n.authRetry),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('support-reply'),
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 5000,
                      enabled: !sending,
                      decoration: InputDecoration(
                        hintText: l10n.menuSupportMessage,
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('support-reply-send'),
                    tooltip: l10n.menuSupportSend,
                    onPressed: sending ? null : onSend,
                    icon: Icon(
                      Icons.send_rounded,
                      textDirection: Directionality.of(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colored status label. The words stay visible in both themes.
class SupportStatusBadge extends StatelessWidget {
  const SupportStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = supportStatusColor(status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          ticketStatusLabel(context.l10n, status),
          style: const TextStyle(
            inherit: false,
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

Color supportStatusColor(String status) {
  return switch (status) {
    'open' => const Color(0xFF1D4ED8),
    'in_progress' => const Color(0xFFEA580C),
    'resolved' => const Color(0xFF15803D),
    'closed' => const Color(0xFFB42318),
    'pending_user' => const Color(0xFF6D28D9),
    _ => const Color(0xFF52525B),
  };
}
