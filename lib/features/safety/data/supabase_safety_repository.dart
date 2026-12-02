import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/safety_models.dart';
import 'safety_repository.dart';

/// Inserts into `reports`. The session trigger records the reporter, and the
/// database opens a moderation case. Callers cannot choose another reporter.
class SupabaseSafetyRepository implements SafetyRepository {
  SupabaseSafetyRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ReportOutcome> submitReport(SafetyReport report) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw const SafetyFailure('not_authenticated');
    }
    final details = report.details?.trim();
    final payload = <String, Object?>{
      'target_type': report.kind == ReportKind.listing ? 'listing' : 'user',
      'reason': report.reason,
      'details': details == null || details.isEmpty ? null : details,
      if (report.kind == ReportKind.listing) 'listing_id': report.targetId,
      if (report.kind == ReportKind.user) 'reported_user_id': report.targetId,
    };
    try {
      await _client.from('reports').insert(payload);
      return ReportOutcome.submitted;
    } catch (error) {
      final text = error.toString().toLowerCase();
      if (text.contains('already_reported') || text.contains('23505')) {
        return ReportOutcome.alreadyReported;
      }
      throw SafetyFailure(error.toString());
    }
  }
}
