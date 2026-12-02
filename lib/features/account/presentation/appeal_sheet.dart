import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/account_failure.dart';
import '../domain/account_models.dart';
import '../domain/appeal_reasons.dart';
import 'account_messages.dart';

/// Shown only when a report exists against an advertisement the user owns.
class ListingAppealEntry extends StatefulWidget {
  const ListingAppealEntry({super.key, required this.listingId});

  final String listingId;

  @override
  State<ListingAppealEntry> createState() => _ListingAppealEntryState();
}

class _ListingAppealEntryState extends State<ListingAppealEntry> {
  Future<List<ListingReportAppeal>>? _reports;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reports ??= AppScope.of(
      context,
    ).accountRepository.listingReportsForAppeal(widget.listingId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ListingReportAppeal>>(
      future: _reports,
      builder: (context, snapshot) {
        final reports = snapshot.data ?? const <ListingReportAppeal>[];
        if (reports.isEmpty) return const SizedBox.shrink();
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('listing-appeal'),
            onPressed: () => showListingAppealSheet(
              context,
              listingId: widget.listingId,
              reports: reports,
            ),
            icon: const Icon(Icons.gavel_outlined),
            label: Text(context.l10n.appealTitle),
          ),
        );
      },
    );
  }
}

Future<void> showListingAppealSheet(
  BuildContext context, {
  required String listingId,
  required List<ListingReportAppeal> reports,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        _ListingAppealSheet(listingId: listingId, reports: reports),
  );
}

class _ListingAppealSheet extends StatefulWidget {
  const _ListingAppealSheet({required this.listingId, required this.reports});

  final String listingId;
  final List<ListingReportAppeal> reports;

  @override
  State<_ListingAppealSheet> createState() => _ListingAppealSheetState();
}

class _ListingAppealSheetState extends State<_ListingAppealSheet> {
  final _message = TextEditingController();
  late String _reportId = widget.reports.first.id;
  String? _reason;
  var _sending = false;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    final text = _message.text.trim();
    if (reason == null || text.length < 10 || _sending) return;
    final report = widget.reports.where((item) => item.id == _reportId);
    if (report.isEmpty || report.first.appealStatus == 'pending') return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await AppScope.of(context).accountRepository.submitListingAppeal(
        listingId: widget.listingId,
        reportId: _reportId,
        reason: reason,
        message: text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.appealSent)));
    } on AccountFailure catch (error) {
      if (!mounted) return;
      final duplicate = error.code == '23505';
      setState(() {
        _error = duplicate
            ? context.l10n.appealDuplicate
            : accountFailureMessage(context.l10n, error);
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final selected = widget.reports.firstWhere(
      (item) => item.id == _reportId,
      orElse: () => widget.reports.first,
    );
    final pending = selected.appealStatus == 'pending';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md + bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.appealTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.appealExplanation),
          const SizedBox(height: AppSpacing.sm),
          if (widget.reports.length > 1)
            DropdownButtonFormField<String>(
              key: const Key('appeal-report'),
              initialValue: selected.id,
              items: [
                for (final report in widget.reports)
                  DropdownMenuItem(
                    value: report.id,
                    child: Text(report.reason, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _sending
                  ? null
                  : (value) {
                      if (value != null) setState(() => _reportId = value);
                    },
            )
          else
            Text(selected.reason),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            key: const Key('appeal-reason'),
            initialValue: _reason,
            decoration: InputDecoration(labelText: l10n.appealTitle),
            items: [
              for (final reason in listingAppealReasons)
                DropdownMenuItem(
                  value: reason.code,
                  child: Text(reason.label(language)),
                ),
            ],
            onChanged: _sending || pending
                ? null
                : (value) => setState(() => _reason = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const Key('appeal-message'),
            controller: _message,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            enabled: !_sending && !pending,
            decoration: InputDecoration(labelText: l10n.appealExplanation),
          ),
          if (_error != null) Text(_error!),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            key: const Key('appeal-submit'),
            onPressed: _sending || pending || _reason == null ? null : _submit,
            child: Text(l10n.appealSubmit),
          ),
        ],
      ),
    );
  }
}
