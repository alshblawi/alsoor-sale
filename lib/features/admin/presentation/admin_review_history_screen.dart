import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../../core/admin/administrator_directory.dart';
import '../../profile/data/verification_repository.dart';
import '../../stories/data/official_story_repository.dart';

/// Permanent verification decisions. Documents are not listed here.
class AdminReviewHistoryScreen extends StatefulWidget {
  const AdminReviewHistoryScreen({super.key});

  @override
  State<AdminReviewHistoryScreen> createState() =>
      _AdminReviewHistoryScreenState();
}

class _AdminReviewHistoryScreenState extends State<AdminReviewHistoryScreen> {
  final _search = TextEditingController();
  var _kind = '';
  var _accountType = '';
  var _started = false;
  var _loading = true;
  var _loadingMore = false;
  String? _error;
  ReviewHistoryPage? _page;
  final _entries = <ReviewHistoryEntry>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await AppScope.of(context).verificationAdmin.history(
        query: _search.text,
        kind: _kind,
        accountType: _accountType,
      );
      if (!mounted) return;
      setState(() {
        _page = page;
        _entries
          ..clear()
          ..addAll(page.entries);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error is AccountFailure
            ? accountFailureMessage(context.l10n, error)
            : context.l10n.reviewHistoryUnavailable;
      });
    }
  }

  Future<void> _more() async {
    final page = _page;
    if (page == null || _loadingMore || _entries.length >= page.total) return;
    setState(() => _loadingMore = true);
    try {
      final next = await AppScope.of(context).verificationAdmin.history(
        query: _search.text,
        kind: _kind,
        accountType: _accountType,
        offset: _entries.length,
      );
      if (!mounted) return;
      setState(() {
        _page = next;
        _entries.addAll(next.entries);
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _error = error is AccountFailure
            ? accountFailureMessage(context.l10n, error)
            : context.l10n.reviewHistoryUnavailable;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return MenuPage(
      title: l10n.adminAudit,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                TextField(
                  key: const Key('review-history-search'),
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: l10n.reviewHistorySearch,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: AppRadii.lgAll),
                  ),
                  onSubmitted: (_) => _reload(),
                ),
                const SizedBox(height: AppSpacing.sm),
                _kindFilter(l10n),
                const SizedBox(height: AppSpacing.sm),
                _typeFilter(l10n),
                const SizedBox(height: AppSpacing.md),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: palette.error))
                else if (_page?.unavailable == true)
                  Text(
                    l10n.reviewHistoryUnavailable,
                    key: const Key('review-history-unavailable'),
                  )
                else if (_entries.isEmpty)
                  Text(
                    l10n.reviewHistoryEmpty,
                    key: const Key('review-history-empty'),
                  )
                else
                  for (final entry in _entries) _HistoryCard(entry: entry),
                if (_page != null &&
                    !_page!.unavailable &&
                    _entries.length < _page!.total)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: OutlinedButton(
                      key: const Key('review-history-more'),
                      onPressed: _loadingMore ? null : _more,
                      child: Text(l10n.adminLoadMore),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _kindFilter(dynamic l10n) {
    return DropdownButtonFormField<String>(
      key: const Key('review-history-kind'),
      initialValue: _kind,
      decoration: InputDecoration(labelText: l10n.reviewHistoryAllDecisions),
      items: [
        DropdownMenuItem(
          value: '',
          child: Text(l10n.reviewHistoryAllDecisions),
        ),
        DropdownMenuItem(
          value: 'submitted',
          child: Text(l10n.reviewHistorySubmitted),
        ),
        DropdownMenuItem(
          value: 'approved',
          child: Text(l10n.verificationStatusVerified),
        ),
        DropdownMenuItem(
          value: 'rejected',
          child: Text(l10n.verificationStatusRejected),
        ),
        DropdownMenuItem(
          value: 'renewed',
          child: Text(l10n.reviewHistoryRenewed),
        ),
        DropdownMenuItem(
          value: 'revoked',
          child: Text(l10n.reviewHistoryRevoked),
        ),
        DropdownMenuItem(
          value: 'expired',
          child: Text(l10n.reviewHistoryExpired),
        ),
        DropdownMenuItem(
          value: 'archived',
          child: Text(l10n.reviewHistoryArchived),
        ),
      ],
      onChanged: (value) {
        setState(() => _kind = value ?? '');
        _reload();
      },
    );
  }

  Widget _typeFilter(dynamic l10n) {
    return DropdownButtonFormField<String>(
      key: const Key('review-history-type'),
      initialValue: _accountType,
      decoration: InputDecoration(labelText: l10n.adminFilterType),
      items: [
        DropdownMenuItem(value: '', child: Text(l10n.adminFilterAll)),
        DropdownMenuItem(
          value: 'personal',
          child: Text(l10n.accountIndividual),
        ),
        DropdownMenuItem(value: 'company', child: Text(l10n.accountCompany)),
      ],
      onChanged: (value) {
        setState(() => _accountType = value ?? '');
        _reload();
      },
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});

  final ReviewHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final decision = switch (entry.decision) {
      'approved' => l10n.verificationStatusVerified,
      'rejected' => l10n.verificationStatusRejected,
      'resubmission_required' => l10n.verificationStatusResubmit,
      'submitted' => l10n.reviewHistorySubmitted,
      'renewed' => l10n.reviewHistoryRenewed,
      'revoked' => l10n.reviewHistoryRevoked,
      'expired' => l10n.reviewHistoryExpired,
      'archived' => l10n.reviewHistoryArchived,
      'documents_purged' => l10n.verificationAdminHistory,
      _ => entry.decision,
    };
    final when = entry.decidedAt?.toLocal();
    final submitted = entry.submittedAt?.toLocal();
    String stamp(DateTime? value) {
      if (value == null) return '—';
      final month = value.month.toString().padLeft(2, '0');
      final day = value.day.toString().padLeft(2, '0');
      final hour = value.hour.toString().padLeft(2, '0');
      final minute = value.minute.toString().padLeft(2, '0');
      return '${value.year}-$month-$day $hour:$minute';
    }

    return Container(
      key: Key('review-history-${entry.id}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: palette.hairline),
        boxShadow: AppShadows.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(decision, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(entry.name, style: Theme.of(context).textTheme.titleSmall),
          Text(
            '${l10n.reviewHistoryAccount}: ${entry.accountType == 'company' ? l10n.accountCompany : l10n.accountIndividual}',
          ),
          if (!OfficialIdentity.isOfficialUser(entry.userId) &&
              !AdministratorDirectory.isAdministrator(entry.userId))
            Text('${l10n.userIdLabel}: ${entry.userNumber ?? entry.userId}'),
          Text('${l10n.reviewHistoryRequest}: ${entry.requestId}'),
          Text('${l10n.verificationSubmittedOn}: ${stamp(submitted)}'),
          Text(
            '${l10n.reviewHistoryActor}: ${entry.actorName?.trim().isNotEmpty == true ? entry.actorName : '—'}',
          ),
          Text('${l10n.reviewHistoryWhen}: ${stamp(when)}'),
        ],
      ),
    );
  }
}
