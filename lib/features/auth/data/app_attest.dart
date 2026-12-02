import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Asks Apple App Attest for a hardware-backed proof, then asks the
/// signup-origin Edge Function to stamp this account.
///
/// A missing entitlement, the iOS Simulator, or a refused attestation
/// leaves the account unchanged. This method never sends a signup channel,
/// a device id, or any other client claim the counter could trust.
class AppAttest {
  const AppAttest._();

  static const _channel = MethodChannel('alsoor/app_attest');

  static Future<void> recordVerifiedSignup(SupabaseClient client) async {
    try {
      final supported = await _channel.invokeMethod<bool>('isSupported');
      if (supported != true) return;
      final userId = client.auth.currentUser?.id;
      if (userId == null) return;
      final challenge = await client.functions.invoke(
        'signup-origin',
        body: const {'action': 'challenge'},
      );
      final challengeData = challenge.data;
      if (challengeData is! Map) return;
      final challengeId = challengeData['id'];
      final nonce = challengeData['challenge'];
      if (challengeId is! String || nonce is! String) return;
      final proof = await _channel.invokeMethod<Map<Object?, Object?>>(
        'attest',
        {'challenge': nonce},
      );
      final keyId = proof?['keyId'];
      final attestation = proof?['attestation'];
      if (keyId is! String || attestation is! String) return;
      await client.functions.invoke(
        'signup-origin',
        body: {
          'action': 'attest',
          'challengeId': challengeId,
          'keyId': keyId,
          'attestation': attestation,
        },
      );
    } catch (_) {
      // OTP verification has already succeeded. An unavailable attestation
      // must not fail the account or invent a Flutter origin.
    }
  }
}
