import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../routing/app_routes.dart';
import '../domain/safety_models.dart';

const listingReportReasons = [
  'spam',
  'fraud',
  'prohibited_item',
  'offensive',
  'misleading',
  'wrong_category',
  'duplicate',
  'other',
];

const userReportReasons = [
  'spam',
  'fraud',
  'harassment',
  'offensive',
  'misleading',
  'other',
];

String reportReasonLabel(AppLocalizations l10n, String reason) {
  return switch (reason) {
    'spam' => l10n.reportReasonSpam,
    'fraud' => l10n.reportReasonFraud,
    'prohibited_item' => l10n.reportReasonProhibited,
    'offensive' => l10n.reportReasonOffensive,
    'harassment' => l10n.reportReasonHarassment,
    'wrong_category' => l10n.reportReasonCategory,
    'duplicate' => l10n.reportReasonDuplicate,
    'misleading' => l10n.reportReasonMisleading,
    _ => l10n.reportReasonOther,
  };
}

/// Guests are asked to sign in and come back to [listingId].
Future<void> promptReportSignIn(
  BuildContext context, {
  required String listingId,
}) async {
  final l10n = context.l10n;
  final signIn = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.reportSignInTitle, textAlign: TextAlign.center),
      content: Text(l10n.reportSignInBody, textAlign: TextAlign.center),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('report-sign-in'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.signIn),
        ),
      ],
    ),
  );
  if (signIn != true || !context.mounted) return;
  context.push(AppRoutes.signInReturn(AppRoutes.listingPath(listingId)));
}

Future<void> showReportSheet(
  BuildContext context, {
  required ReportKind kind,
  required String targetId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _ReportSheet(kind: kind, targetId: targetId),
  );
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.kind, required this.targetId});

  final ReportKind kind;
  final String targetId;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  String? _reason;
  var _busy = false;
  var _failed = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final repository = AppScope.of(context).safetyRepository;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    try {
      final outcome = await repository.submitReport(
        SafetyReport(
          kind: widget.kind,
          targetId: widget.targetId,
          reason: reason,
          details: _details.text,
        ),
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            outcome == ReportOutcome.alreadyReported
                ? l10n.reportAlready
                : l10n.reportSent,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } on SafetyFailure {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reasons = widget.kind == ReportKind.listing
        ? listingReportReasons
        : userReportReasons;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.kind == ReportKind.listing
                  ? l10n.reportListing
                  : l10n.reportUser,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: _busy
                  ? (_) {}
                  : (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in reasons)
                    RadioListTile<String>(
                      key: Key('report-reason-$reason'),
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        reportReasonLabel(l10n, reason),
                        textAlign: TextAlign.start,
                      ),
                    ),
                ],
              ),
            ),
            TextField(
              key: const Key('report-details'),
              controller: _details,
              minLines: 2,
              maxLines: 4,
              maxLength: 2000,
              enabled: !_busy,
              textAlign: TextAlign.start,
              decoration: InputDecoration(labelText: l10n.reportDetails),
            ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.reportFailed,
                  key: const Key('report-error'),
                  textAlign: TextAlign.center,
                ),
              ),
            FilledButton(
              key: const Key('report-submit'),
              onPressed: _reason == null || _busy ? null : _submit,
              child: Text(_busy ? '…' : l10n.reportSubmit),
            ),
          ],
        ),
      ),
    );
  }
}
