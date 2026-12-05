import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthPhase { signedOut, signedIn, recoveringPassword }

/// Signed-in identity taken from Supabase Auth, not from `public.profiles`.
class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.emailConfirmed,
    this.phoneConfirmed = false,
    required this.displayName,
    this.countryId,
  });

  final String id;
  final String? email;

  /// GCC country captured at registration in `raw_user_meta_data.country_id`.
  final String? countryId;

  /// `auth.users.email_confirmed_at`, set by Supabase when the email link
  /// is confirmed. Distinct from `profiles.is_verified`.
  final bool emailConfirmed;
  final bool phoneConfirmed;

  /// Name stored in user metadata for the profile trigger. May be null
  /// until that metadata is present.
  final String? displayName;

  static AuthAccount fromUser(User user) {
    final metadata = user.userMetadata;
    final rawName = metadata?['display_name'] ?? metadata?['full_name'];
    final name = rawName is String ? rawName.trim() : '';
    final rawCountry = metadata?['country_id'];
    final country = rawCountry is String ? rawCountry.trim() : '';
    return AuthAccount(
      id: user.id,
      email: user.email,
      emailConfirmed: user.emailConfirmedAt != null,
      phoneConfirmed: user.phoneConfirmedAt != null,
      displayName: name.isEmpty ? null : name,
      countryId: country.isEmpty ? null : country,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AuthAccount &&
        other.id == id &&
        other.email == email &&
        other.emailConfirmed == emailConfirmed &&
        other.phoneConfirmed == phoneConfirmed &&
        other.displayName == displayName &&
        other.countryId == countryId;
  }

  @override
  int get hashCode => Object.hash(
    id,
    email,
    emailConfirmed,
    phoneConfirmed,
    displayName,
    countryId,
  );
}

class AuthSnapshot {
  const AuthSnapshot({
    required this.phase,
    required this.account,
    required this.event,
  });

  const AuthSnapshot.signedOut({this.event = AuthChangeEvent.signedOut})
    : phase = AuthPhase.signedOut,
      account = null;

  final AuthPhase phase;
  final AuthAccount? account;
  final AuthChangeEvent event;

  factory AuthSnapshot.fromAuthState(AuthState state) {
    final session = state.session;
    if (state.event == AuthChangeEvent.passwordRecovery && session != null) {
      return AuthSnapshot(
        phase: AuthPhase.recoveringPassword,
        account: AuthAccount.fromUser(session.user),
        event: state.event,
      );
    }
    if (session == null || state.event == AuthChangeEvent.signedOut) {
      return AuthSnapshot.signedOut(event: state.event);
    }
    return AuthSnapshot(
      phase: AuthPhase.signedIn,
      account: AuthAccount.fromUser(session.user),
      event: state.event,
    );
  }

  AuthSnapshot copyWith({AuthPhase? phase, AuthChangeEvent? event}) {
    return AuthSnapshot(
      phase: phase ?? this.phase,
      account: account,
      event: event ?? this.event,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AuthSnapshot &&
        other.phase == phase &&
        other.account == account;
  }

  @override
  int get hashCode => Object.hash(phase, account);
}

/// Result of a real `auth.signUp` call.
class RegistrationResult {
  const RegistrationResult({
    required this.email,
    required this.confirmationRequired,
  });

  final String email;

  /// True when Supabase created the user and did not return a session
  /// because email confirmation is still required.
  final bool confirmationRequired;
}

/// Row from `public.profiles`. Writable columns are listed in [ProfileUpdate].
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.username,
    required this.preferredLanguage,
    required this.status,
    required this.suspendedUntil,
    this.bio = '',
    this.avatarPath,
    this.avatarUrl,
    this.followerCount = 0,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.accountType = 'personal',
    this.countryId,
    this.isVerified = false,
    this.userNumber,
  });

  final String id;
  final String displayName;
  final String? username;
  final String bio;

  /// Storage object name inside the public `avatars` bucket.
  final String? avatarPath;

  /// Public URL derived from [avatarPath]. Not a database column.
  final String? avatarUrl;

  /// `profiles.follower_count`. Readable, never written by the app.
  final int followerCount;

  /// `profiles.rating_avg`. A count of zero means nobody has rated this account.
  final double ratingAverage;
  final int ratingCount;

  /// `ar` or `en`.
  final String preferredLanguage;

  /// `active`, `suspended`, or `banned`. Readable, never written by the app.
  final String status;
  final DateTime? suspendedUntil;

  /// `personal` or `company`. A company type still needs admin approval.
  final String accountType;

  /// `profiles.country_id`. Null until the account chooses a GCC country.
  final String? countryId;

  /// `profiles.is_verified`. Only an administrator can change this.
  final bool isVerified;

  /// Permanent public account number. Null until the column is available.
  final int? userNumber;

  /// Mirrors `private.is_active_user`: a suspension with `suspended_until`
  /// in the past does not keep the account restricted.
  bool isRestrictedAt(DateTime now) {
    if (status == 'banned') return true;
    if (status != 'suspended') return false;
    final until = suspendedUntil;
    if (until == null) return true;
    return until.isAfter(now);
  }

  bool get isRestricted => isRestrictedAt(DateTime.now());

  UserProfile copyWith({
    String? preferredLanguage,
    String? displayName,
    String? bio,
    String? avatarUrl,
    int? followerCount,
    double? ratingAverage,
    int? ratingCount,
    String? countryId,
    bool? isVerified,
    int? userNumber,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      username: username,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      status: status,
      suspendedUntil: suspendedUntil,
      bio: bio ?? this.bio,
      avatarPath: clearAvatar ? null : avatarPath,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      followerCount: followerCount ?? this.followerCount,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      accountType: accountType,
      countryId: countryId ?? this.countryId,
      isVerified: isVerified ?? this.isVerified,
      userNumber: userNumber ?? this.userNumber,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['display_name'];
    if (id is! String || id.isEmpty || name is! String || name.trim().isEmpty) {
      throw const FormatException('Invalid profile row');
    }
    final language = json['preferred_language'] == 'en' ? 'en' : 'ar';
    final status = json['status'];
    return UserProfile(
      id: id,
      displayName: name.trim(),
      username: _optionalString(json['username']),
      preferredLanguage: language,
      status: status is String && status.isNotEmpty ? status : 'active',
      suspendedUntil: _timestamp(json['suspended_until']),
      bio: _optionalString(json['bio']) ?? '',
      avatarPath: _optionalString(json['avatar_path']),
      followerCount: _whole(json['follower_count']),
      ratingAverage: _decimal(json['rating_avg']),
      ratingCount: _whole(json['rating_count']),
      accountType: json['account_type'] == 'company' ? 'company' : 'personal',
      countryId: _optionalString(json['country_id']),
      isVerified: json['is_verified'] == true,
      userNumber: _optionalWhole(json['user_number']),
    );
  }
}

String? _optionalString(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return null;
}

DateTime? _timestamp(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}

int _whole(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.round() ?? 0;
  }
  return 0;
}

int? _optionalWhole(Object? value) {
  if (value == null) return null;
  final whole = _whole(value);
  return whole <= 0 ? null : whole;
}

double _decimal(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

/// Columns granted to `authenticated` in `20261101000300_profiles.sql`.
///
/// `grant update (display_name, username, bio, avatar_path, account_type,
/// country_id, city_id, preferred_language)`. The trigger
/// `profiles_protect_columns` rejects writes to the protected set.
abstract final class ProfileUpdate {
  static const Set<String> writableColumns = {
    'display_name',
    'username',
    'bio',
    'avatar_path',
    'account_type',
    'country_id',
    'city_id',
    'preferred_language',
  };

  static const Set<String> protectedColumns = {
    'id',
    'status',
    'suspended_until',
    'is_verified',
    'rating_avg',
    'rating_count',
    'follower_count',
    'created_at',
    'user_number',
  };

  static const int maxBioLength = 500;

  static const String selectList =
      'id, display_name, username, bio, avatar_path, follower_count, rating_avg, rating_count, preferred_language, status, suspended_until, account_type, country_id, is_verified';

  /// Display name, bio, and an optional avatar path. Omits official
  /// verification, ratings, and follower counts.
  static Map<String, Object?> details({
    required String displayName,
    required String? bio,
    String? avatarPath,
    bool clearAvatar = false,
  }) {
    final name = displayName.trim();
    if (name.isEmpty || name.runes.length > 80) {
      throw ArgumentError.value(displayName, 'displayName');
    }
    if (bio != null && bio.runes.length > maxBioLength) {
      throw ArgumentError.value(bio, 'bio');
    }
    final payload = <String, Object?>{'display_name': name, 'bio': bio};
    if (clearAvatar) {
      payload['avatar_path'] = null;
    } else if (avatarPath != null) {
      if (!avatarPath.contains('/')) {
        throw ArgumentError.value(avatarPath, 'avatarPath');
      }
      payload['avatar_path'] = avatarPath;
    }
    if (payload.keys.any(protectedColumns.contains) ||
        !writableColumns.containsAll(payload.keys)) {
      throw ArgumentError('Profile update left the granted columns.');
    }
    return payload;
  }

  static Map<String, String> country(String countryId) {
    final id = countryId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(countryId, 'countryId');
    }
    return {'country_id': id};
  }

  static Map<String, String> preferredLanguage(String languageCode) {
    if (languageCode != 'ar' && languageCode != 'en') {
      throw ArgumentError.value(
        languageCode,
        'languageCode',
        'profiles.preferred_language allows only ar or en',
      );
    }
    return {'preferred_language': languageCode};
  }
}
