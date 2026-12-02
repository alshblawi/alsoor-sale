import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../profile/data/verification_repository.dart';

/// Manual review of identity documents. Approval uses the administrator RPC.
class VerificationRequestsAdminPage extends StatefulWidget {
  const VerificationRequestsAdminPage({super.key});

  @override
  State<VerificationRequestsAdminPage> createState() =>
      _VerificationRequestsAdminPageState();
}

class _VerificationRequestsAdminPageState
    extends State<VerificationRequestsAdminPage> {
  Future<VerificationQueuePage>? _future;
  final _reason = TextEditingController();
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<VerificationQueuePage> _load() {
    return AppScope.of(context).verificationAdmin.queue();
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() {
      _future = next;
    });
    await next;
  }

  Future<String?> _ask(String title) async {
    _reason.clear();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          key: const Key('verification-admin-reason'),
          controller: _reason,
          decoration: InputDecoration(labelText: context.l10n.adminReason),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.myAdsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _reason.text.trim()),
            child: Text(context.l10n.profileSave),
          ),
        ],
      ),
    );
  }

  Future<void> _archive(VerificationAdminRecord row) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('verification-archive-dialog'),
        title: Text(l10n.verificationArchiveTitle),
        content: Text(l10n.verificationArchiveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.myAdsCancel),
          ),
          FilledButton(
            key: const Key('verification-archive-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.verificationArchiveConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.of(context).verificationAdmin.archive(requestId: row.id);
      if (mounted) await _reload();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    }
  }

  Future<void> _review(VerificationAdminRecord row, String decision) async {
    String? reason;
    if (decision != 'approved') {
      reason = await _ask(
        decision == 'rejected'
            ? context.l10n.verificationAdminReject
            : context.l10n.verificationAdminResubmit,
      );
      if (reason == null || reason.isEmpty || !mounted) return;
    }
    try {
      await AppScope.of(context).verificationAdmin.review(
        requestId: row.id,
        decision: decision,
        reason: reason,
      );
      if (mounted) await _reload();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.adminVerificationRequests,
      body: FutureBuilder<VerificationQueuePage>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(
              child: Text(
                error is AccountFailure
                    ? accountFailureMessage(l10n, error)
                    : l10n.menuAccountUnknown,
              ),
            );
          }
          final page = snapshot.data;
          final rows = page?.requests ?? const <VerificationAdminRecord>[];
          if (rows.isEmpty) {
            return Center(child: Text(l10n.verificationAdminEmpty));
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (_error != null) Text(_error!),
              for (final row in rows)
                _RequestCard(row: row, onReview: _review, onArchive: _archive),
            ],
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.row,
    required this.onReview,
    required this.onArchive,
  });

  final VerificationAdminRecord row;
  final Future<void> Function(VerificationAdminRecord row, String decision)
  onReview;
  final Future<void> Function(VerificationAdminRecord row) onArchive;

  Future<void> _actions(BuildContext context) async {
    final l10n = context.l10n;
    final open = row.status == 'pending';
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (open)
              ListTile(
                key: Key('verification-approve-${row.id}'),
                title: Text(l10n.verificationAdminApprove),
                onTap: () => Navigator.pop(context, 'approved'),
              ),
            if (open)
              ListTile(
                key: Key('verification-reject-${row.id}'),
                title: Text(l10n.verificationAdminReject),
                onTap: () => Navigator.pop(context, 'rejected'),
              ),
            if (open)
              ListTile(
                key: Key('verification-resubmit-${row.id}'),
                title: Text(l10n.verificationAdminResubmit),
                onTap: () => Navigator.pop(context, 'resubmission_required'),
              ),
            ListTile(
              key: Key('verification-archive-${row.id}'),
              title: Text(l10n.verificationArchive),
              onTap: () => Navigator.pop(context, 'archive'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'archive') {
      await onArchive(row);
    } else {
      await onReview(row, choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      key: Key('verification-request-${row.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(row.name, style: Theme.of(context).textTheme.titleMedium),
            Text(row.email),
            Text(row.userId),
            Text('${l10n.verificationSubmittedOn}: ${row.submittedAt ?? ''}'),
            Text(_statusLabel(l10n, row.status)),
            if (row.reason != null && row.reason!.isNotEmpty) Text(row.reason!),
            const SizedBox(height: AppSpacing.sm),
            _DocumentPreview(
              label: l10n.verificationIdentityLabel,
              path: row.identityPath,
            ),
            const SizedBox(height: AppSpacing.sm),
            _DocumentPreview(
              label: l10n.verificationSelfieLabel,
              path: row.selfiePath,
            ),
            if (row.licensePath != null && row.licensePath!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              _DocumentPreview(
                label: l10n.verificationLicenseLabel,
                path: row.licensePath,
              ),
              if (row.licenseNumber != null)
                Text('${l10n.companyLicense}: ${row.licenseNumber}'),
            ],
            if (row.events.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.verificationAdminHistory,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              for (final event in row.events)
                Text(
                  '${_statusLabel(l10n, event.type)}'
                  '${event.reason == null || event.reason!.isEmpty ? '' : ' — ${event.reason}'}',
                ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                key: Key('verification-actions-${row.id}'),
                tooltip: l10n.adminActions,
                onPressed: () => _actions(context),
                icon: const Icon(Icons.more_horiz),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentPreview extends StatelessWidget {
  const _DocumentPreview({required this.label, required this.path});

  final String label;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final stored = path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label),
        const SizedBox(height: AppSpacing.xs),
        if (stored == null || stored.isEmpty)
          const SizedBox(height: 120)
        else
          FutureBuilder<Uri?>(
            future: AppScope.of(context).verificationAdmin.documentUrl(stored),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final uri = snapshot.data;
              if (uri == null) return const SizedBox(height: 48);
              if (stored.toLowerCase().endsWith('.pdf')) {
                return const Text('PDF', key: Key('verification-pdf'));
              }
              return ClipRRect(
                borderRadius: AppRadii.mdAll,
                child: Image.network(
                  uri.toString(),
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(height: 120),
                ),
              );
            },
          ),
      ],
    );
  }
}

String _statusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'approved' => l10n.verificationStatusVerified,
    'rejected' => l10n.verificationStatusRejected,
    'resubmission_required' => l10n.verificationStatusResubmit,
    'submitted' => l10n.verificationStatusReview,
    'expired' => l10n.reviewHistoryExpired,
    'revoked' => l10n.reviewHistoryRevoked,
    'archived' => l10n.reviewHistoryArchived,
    'renewed' => l10n.reviewHistoryRenewed,
    _ => l10n.verificationStatusReview,
  };
}
