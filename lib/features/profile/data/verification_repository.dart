import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../account/domain/account_failure.dart';

const verificationBucket = 'verification-documents';
const verificationMaxBytes = 8 * 1024 * 1024;

/// JPEG, PNG, or WebP bytes within the storage limit. Anything else is rejected.
String? verificationImageMime(Uint8List bytes) {
  if (bytes.length < 12 || bytes.length > verificationMaxBytes) return null;
  if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

String verificationExtension(String mime) {
  return switch (mime) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'application/pdf' => 'pdf',
    _ => 'jpg',
  };
}

/// JPEG, PNG, WebP, or PDF for a commercial-license file.
String? verificationDocumentMime(Uint8List bytes) {
  final image = verificationImageMime(bytes);
  if (image != null) return image;
  if (bytes.length < 5 || bytes.length > verificationMaxBytes) return null;
  if (bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46 &&
      bytes[4] == 0x2D) {
    return 'application/pdf';
  }
  return null;
}

class VerificationRequestRecord {
  const VerificationRequestRecord({
    required this.id,
    required this.status,
    required this.submitted,
    this.reason,
    this.identityPath,
    this.selfiePath,
    this.licenseNumber,
    this.submittedAt,
    this.expiresAt,
    this.closure,
  });

  final String id;
  final String status;
  final bool submitted;
  final String? reason;
  final String? identityPath;
  final String? selfiePath;
  final String? licenseNumber;
  final DateTime? submittedAt;
  final DateTime? expiresAt;
  final String? closure;

  factory VerificationRequestRecord.fromJson(Map<String, dynamic> json) {
    final submittedAt = json['submitted_at'];
    return VerificationRequestRecord(
      id: json['id'].toString(),
      status: json['status'].toString(),
      submitted: json['submitted'] == true,
      reason: json['reason'] as String?,
      identityPath: json['identity_path'] as String?,
      selfiePath: json['selfie_path'] as String?,
      licenseNumber: json['license_number'] as String?,
      submittedAt: submittedAt is String
          ? DateTime.tryParse(submittedAt)
          : null,
      expiresAt: json['expires_at'] is String
          ? DateTime.tryParse(json['expires_at'] as String)
          : null,
      closure: json['closure'] as String?,
    );
  }
}

class VerificationEventRecord {
  const VerificationEventRecord({
    required this.type,
    this.reason,
    this.createdAt,
  });

  final String type;
  final String? reason;
  final DateTime? createdAt;
}

class VerificationAdminRecord {
  const VerificationAdminRecord({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.status,
    this.reason,
    this.identityPath,
    this.selfiePath,
    this.licensePath,
    this.licenseNumber,
    this.accountType = '',
    this.submittedAt,
    this.events = const [],
  });

  final String id;
  final String userId;
  final String name;
  final String email;
  final String status;
  final String? reason;
  final String? identityPath;
  final String? selfiePath;
  final String? licensePath;
  final String? licenseNumber;
  final String accountType;
  final DateTime? submittedAt;
  final List<VerificationEventRecord> events;
}

class VerificationQueuePage {
  const VerificationQueuePage({
    required this.total,
    required this.requests,
    this.unavailable = false,
  });

  final int total;
  final List<VerificationAdminRecord> requests;
  final bool unavailable;
}

class ReviewHistoryEntry {
  const ReviewHistoryEntry({
    required this.id,
    required this.requestId,
    required this.userId,
    required this.name,
    required this.accountType,
    required this.decision,
    this.userNumber,
    this.submittedAt,
    this.actorId,
    this.actorName,
    this.decidedAt,
  });

  final String id;
  final String requestId;
  final String userId;
  final String? userNumber;
  final String name;
  final String accountType;
  final String decision;
  final DateTime? submittedAt;
  final String? actorId;
  final String? actorName;
  final DateTime? decidedAt;
}

class ReviewHistoryPage {
  const ReviewHistoryPage({
    required this.total,
    required this.entries,
    this.unavailable = false,
  });

  final int total;
  final List<ReviewHistoryEntry> entries;
  final bool unavailable;
}

abstract class VerificationRepository {
  Future<VerificationRequestRecord?> current();

  Future<String> start({required bool consent});

  Future<String?> registeredLicenseNumber();

  Future<String> upload({
    required String userId,
    required String requestId,
    required String kind,
    required Uint8List bytes,
    required void Function(double progress) onProgress,
  });

  Future<void> complete({
    required String requestId,
    required String identityPath,
    required String selfiePath,
    String? licensePath,
    String? licenseNumber,
  });

  Future<Uri?> documentUrl(String path);
}

class UnavailableVerificationRepository implements VerificationRepository {
  const UnavailableVerificationRepository();

  @override
  Future<VerificationRequestRecord?> current() async => null;

  @override
  Future<String> start({required bool consent}) {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }

  @override
  Future<String?> registeredLicenseNumber() async => null;

  @override
  Future<String> upload({
    required String userId,
    required String requestId,
    required String kind,
    required Uint8List bytes,
    required void Function(double progress) onProgress,
  }) {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }

  @override
  Future<void> complete({
    required String requestId,
    required String identityPath,
    required String selfiePath,
    String? licensePath,
    String? licenseNumber,
  }) {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }

  @override
  Future<Uri?> documentUrl(String path) async => null;
}

class SupabaseVerificationRepository implements VerificationRepository {
  const SupabaseVerificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<VerificationRequestRecord?> current() async {
    try {
      final raw = await _client.rpc('my_verification_request');
      if (raw == null || raw is! Map) return null;
      return VerificationRequestRecord.fromJson(Map<String, dynamic>.from(raw));
    } on PostgrestException catch (error) {
      if (_verificationBackendMissing(error)) return null;
      throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<String> start({required bool consent}) async {
    if (!consent) {
      throw const AccountFailure(
        AccountFailureKind.invalid,
        code: 'consent_required',
      );
    }
    try {
      final id = await _client.rpc(
        'start_verification_request',
        params: {'p_consent': true},
      );
      return id.toString();
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<String?> registeredLicenseNumber() async {
    try {
      final raw = await _client.rpc('my_commercial_license_number');
      final text = raw?.toString().trim() ?? '';
      if (text.isEmpty || text == 'null') return null;
      return text;
    } on PostgrestException catch (error) {
      if (_verificationBackendMissing(error)) return null;
      throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<String> upload({
    required String userId,
    required String requestId,
    required String kind,
    required Uint8List bytes,
    required void Function(double progress) onProgress,
  }) async {
    final mime = kind == 'license'
        ? verificationDocumentMime(bytes)
        : verificationImageMime(bytes);
    if (mime == null) {
      throw AccountFailure(
        bytes.length > verificationMaxBytes
            ? AccountFailureKind.invalid
            : AccountFailureKind.invalid,
        code: bytes.length > verificationMaxBytes
            ? 'verification_file_size'
            : 'verification_file_type',
      );
    }
    final path = '$userId/$requestId/$kind.${verificationExtension(mime)}';
    onProgress(0.15);
    try {
      await _client.storage
          .from(verificationBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime, upsert: true),
          );
    } catch (error) {
      throw AccountFailure.from(error);
    }
    onProgress(kind == 'identity' ? 0.5 : 1);
    return path;
  }

  @override
  Future<void> complete({
    required String requestId,
    required String identityPath,
    required String selfiePath,
    String? licensePath,
    String? licenseNumber,
  }) async {
    try {
      if (licensePath != null && licenseNumber != null) {
        await _client.rpc(
          'complete_company_verification_request',
          params: {
            'p_request_id': requestId,
            'p_identity_path': identityPath,
            'p_selfie_path': selfiePath,
            'p_license_path': licensePath,
            'p_license_number': licenseNumber,
          },
        );
      } else {
        await _client.rpc(
          'complete_verification_request',
          params: {
            'p_request_id': requestId,
            'p_identity_path': identityPath,
            'p_selfie_path': selfiePath,
          },
        );
      }
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<Uri?> documentUrl(String path) async {
    final clean = path.trim();
    if (clean.isEmpty || clean.contains('..')) return null;
    final signed = await _client.storage
        .from(verificationBucket)
        .createSignedUrl(clean, 120);
    return Uri.tryParse(signed);
  }
}

abstract class VerificationAdminRepository {
  Future<VerificationQueuePage> queue({
    String query = '',
    String status = '',
    int offset = 0,
  });

  Future<void> archive({required String requestId});

  Future<ReviewHistoryPage> history({
    String query = '',
    String kind = '',
    String accountType = '',
    int offset = 0,
  });

  Future<void> review({
    required String requestId,
    required String decision,
    String? reason,
  });

  Future<Uri?> documentUrl(String path);
}

class UnavailableVerificationAdminRepository
    implements VerificationAdminRepository {
  const UnavailableVerificationAdminRepository();

  @override
  Future<VerificationQueuePage> queue({
    String query = '',
    String status = '',
    int offset = 0,
  }) async => const VerificationQueuePage(total: 0, requests: []);

  @override
  Future<void> archive({required String requestId}) {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }

  @override
  Future<ReviewHistoryPage> history({
    String query = '',
    String kind = '',
    String accountType = '',
    int offset = 0,
  }) async => const ReviewHistoryPage(total: 0, entries: [], unavailable: true);

  @override
  Future<void> review({
    required String requestId,
    required String decision,
    String? reason,
  }) {
    throw const AccountFailure(AccountFailureKind.notConfigured);
  }

  @override
  Future<Uri?> documentUrl(String path) async => null;
}

class SupabaseVerificationAdminRepository
    implements VerificationAdminRepository {
  const SupabaseVerificationAdminRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<VerificationQueuePage> queue({
    String query = '',
    String status = '',
    int offset = 0,
  }) async {
    try {
      final raw = await _client.rpc(
        'admin_verification_queue',
        params: {
          'p_query': query,
          'p_status': status,
          'p_limit': 20,
          'p_offset': offset,
        },
      );
      if (raw is! Map) {
        return const VerificationQueuePage(total: 0, requests: []);
      }
      final json = Map<String, dynamic>.from(raw);
      final rows = json['requests'];
      return VerificationQueuePage(
        total: json['total'] is num ? (json['total'] as num).toInt() : 0,
        requests: [
          if (rows is List)
            for (final row in rows)
              if (row is Map) _record(Map<String, dynamic>.from(row)),
        ],
      );
    } on PostgrestException catch (error) {
      if (!_verificationBackendMissing(error)) throw AccountFailure.from(error);
      final raw = await _client.rpc('admin_list_verification_requests');
      if (raw is! List) {
        return const VerificationQueuePage(total: 0, requests: []);
      }
      final requests = [
        for (final row in raw)
          if (row is Map) _record(Map<String, dynamic>.from(row)),
      ];
      return VerificationQueuePage(total: requests.length, requests: requests);
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<void> archive({required String requestId}) async {
    try {
      await _client.rpc(
        'admin_archive_verification_request',
        params: {'p_request_id': requestId},
      );
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<ReviewHistoryPage> history({
    String query = '',
    String kind = '',
    String accountType = '',
    int offset = 0,
  }) async {
    try {
      final raw = await _client.rpc(
        'admin_review_history',
        params: {
          'p_query': query,
          'p_kind': kind,
          'p_account_type': accountType,
          'p_limit': 20,
          'p_offset': offset,
        },
      );
      if (raw is! Map) {
        return const ReviewHistoryPage(total: 0, entries: []);
      }
      final json = Map<String, dynamic>.from(raw);
      final rows = json['entries'];
      return ReviewHistoryPage(
        total: json['total'] is num ? (json['total'] as num).toInt() : 0,
        entries: [
          if (rows is List)
            for (final row in rows)
              if (row is Map) _history(Map<String, dynamic>.from(row)),
        ],
      );
    } on PostgrestException catch (error) {
      if (_verificationBackendMissing(error)) {
        return const ReviewHistoryPage(
          total: 0,
          entries: [],
          unavailable: true,
        );
      }
      throw AccountFailure.from(error);
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  ReviewHistoryEntry _history(Map<String, dynamic> json) {
    DateTime? time(Object? value) =>
        value is String ? DateTime.tryParse(value) : null;
    return ReviewHistoryEntry(
      id: json['id'].toString(),
      requestId: json['request_id'].toString(),
      userId: json['user_id'].toString(),
      userNumber: json['user_number']?.toString(),
      name: json['name']?.toString() ?? '',
      accountType: json['account_type']?.toString() ?? '',
      decision: json['decision']?.toString() ?? '',
      submittedAt: time(json['submitted_at']),
      actorId: json['actor_id']?.toString(),
      actorName: json['actor_name']?.toString(),
      decidedAt: time(json['decided_at']),
    );
  }

  VerificationAdminRecord _record(Map<String, dynamic> json) {
    final events = json['events'];
    return VerificationAdminRecord(
      id: json['id'].toString(),
      userId: json['user_id'].toString(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      status: json['status'].toString(),
      reason: json['reason'] as String?,
      identityPath: json['identity_path'] as String?,
      selfiePath: json['selfie_path'] as String?,
      licensePath: json['license_path'] as String?,
      licenseNumber: json['license_number'] as String?,
      accountType: json['account_type']?.toString() ?? '',
      submittedAt: json['submitted_at'] is String
          ? DateTime.tryParse(json['submitted_at'] as String)
          : null,
      events: [
        if (events is List)
          for (final event in events)
            if (event is Map)
              VerificationEventRecord(
                type: event['event_type'].toString(),
                reason: event['reason'] as String?,
                createdAt: event['created_at'] is String
                    ? DateTime.tryParse(event['created_at'] as String)
                    : null,
              ),
      ],
    );
  }

  @override
  Future<void> review({
    required String requestId,
    required String decision,
    String? reason,
  }) async {
    try {
      await _client.rpc(
        'admin_review_verification_request',
        params: {
          'p_request_id': requestId,
          'p_decision': decision,
          'p_reason': reason,
        },
      );
    } catch (error) {
      throw AccountFailure.from(error);
    }
  }

  @override
  Future<Uri?> documentUrl(String path) async {
    final clean = path.trim();
    if (clean.isEmpty || clean.contains('..')) return null;
    final signed = await _client.storage
        .from(verificationBucket)
        .createSignedUrl(clean, 120);
    return Uri.tryParse(signed);
  }
}

bool _verificationBackendMissing(PostgrestException error) {
  final blob = '${error.code} ${error.message}'.toLowerCase();
  return error.code == 'PGRST202' ||
      blob.contains('could not find the function') ||
      blob.contains('schema cache');
}
