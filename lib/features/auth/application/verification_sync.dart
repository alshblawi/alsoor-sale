import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../application/auth_controller.dart';

/// Keeps the signed-in user's verification badge aligned with the server.
///
/// The profile row and any company the user owns are subscribed for the
/// lifetime of the process. Returning to the app fetches once, so an event
/// missed while the connection was down is still applied.
class VerificationSync with WidgetsBindingObserver {
  VerificationSync._(this._client, this._auth) {
    _auth.addListener(_onAuth);
    WidgetsBinding.instance.addObserver(this);
    _onAuth();
  }

  static VerificationSync? _instance;

  final SupabaseClient _client;
  final AuthController _auth;
  RealtimeChannel? _channel;
  String? _userId;
  var _refreshing = false;

  static void attach(SupabaseClient client, AuthController auth) {
    _instance ??= VerificationSync._(client, auth);
  }

  void _onAuth() {
    final id = _auth.account?.id;
    if (id == _userId && _channel != null) return;
    _userId = id;
    final previous = _channel;
    _channel = null;
    unawaited(previous?.unsubscribe());
    if (id == null) {
      _auth.applyCompanyVerification(false);
      return;
    }
    _channel = _client
        .channel('verification-$id')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: id,
          ),
          callback: (payload) {
            final verified = payload.newRecord['is_verified'];
            if (verified is bool) _auth.applyVerification(verified);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'companies',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'owner_id',
            value: id,
          ),
          callback: (payload) {
            final verified = payload.newRecord['is_verified'];
            if (verified is bool) _auth.applyCompanyVerification(verified);
          },
        )
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            unawaited(_reconcile());
          }
        });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_reconcile());
  }

  Future<void> _reconcile() async {
    final id = _userId;
    if (id == null || _refreshing) return;
    _refreshing = true;
    try {
      await _auth.refreshProfile();
      final rows = await _client
          .from('companies')
          .select('is_verified')
          .eq('owner_id', id);
      final verified = rows.any((row) => row['is_verified'] == true);
      _auth.applyCompanyVerification(verified);
    } catch (_) {
    } finally {
      _refreshing = false;
    }
  }
}
