enum ReportKind { listing, user }

enum ReportOutcome { submitted, alreadyReported }

class SafetyReport {
  const SafetyReport({
    required this.kind,
    required this.targetId,
    required this.reason,
    this.details,
  });

  final ReportKind kind;
  final String targetId;
  final String reason;
  final String? details;
}

class SafetyFailure implements Exception {
  const SafetyFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
