import '../domain/safety_models.dart';

abstract interface class SafetyRepository {
  Future<ReportOutcome> submitReport(SafetyReport report);
}

class UnavailableSafetyRepository implements SafetyRepository {
  const UnavailableSafetyRepository();

  @override
  Future<ReportOutcome> submitReport(SafetyReport report) {
    throw const SafetyFailure('not_configured');
  }
}
