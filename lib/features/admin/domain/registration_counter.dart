/// Rules for the administrative signup counter.
///
/// The database stores the baseline and applies the same rules. This object
/// is the checked specification: only a newly verified Flutter account counts,
/// and the same account counts once.
const administrativeBaseline = 267037;

const flutterSignupChannel = 'flutter';
const websiteSignupChannel = 'website';

class RegistrationLedger {
  RegistrationLedger({this.baseline = administrativeBaseline});

  final int baseline;
  int flutterVerified = 0;
  final Set<String> _counted = {};

  int get displayed => baseline + flutterVerified;

  /// Returns the displayed total when this event is a new Flutter verification.
  ///
  /// [channel] is the origin frozen from app metadata by the database.
  /// A value sent in client user metadata is not proof of that origin.
  int? record({
    required String userId,
    required String channel,
    required bool confirmed,
    required bool existedBefore,
  }) {
    if (userId.isEmpty || existedBefore || !confirmed) return null;
    if (channel != flutterSignupChannel) return null;
    if (!_counted.add(userId)) return null;
    flutterVerified += 1;
    return displayed;
  }
}
