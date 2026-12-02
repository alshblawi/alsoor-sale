import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../auth/application/auth_controller.dart';
import '../domain/store_models.dart';

/// Shows [builder] only while `digital_stores.owner_id` is the signed-in user.
/// Suspended and deactivated stores still count. Guests and other members see nothing.
class OwnerStoreGate extends StatefulWidget {
  const OwnerStoreGate({super.key, required this.builder});

  final Widget Function(BuildContext context) builder;

  @override
  State<OwnerStoreGate> createState() => _OwnerStoreGateState();
}

class _OwnerStoreGateState extends State<OwnerStoreGate> {
  AuthController? _auth;
  String? _userId;
  Future<DigitalStore?>? _store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AppScope.of(context).authController;
    if (!identical(_auth, auth)) {
      _auth?.removeListener(_onAuth);
      _auth = auth..addListener(_onAuth);
    }
    _load(notify: false);
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuth);
    super.dispose();
  }

  void _onAuth() {
    if (!mounted) return;
    final phase = WidgetsBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
      return;
    }
    _load();
  }

  void _load({bool notify = true}) {
    final id = _auth != null && _auth!.isSignedIn ? _auth!.account?.id : null;
    if (id == _userId && _store != null) return;
    _userId = id;
    final next = id == null
        ? Future<DigitalStore?>.value(null)
        : AppScope.of(context).storeRepository.mine();
    if (!notify) {
      _store = next;
      return;
    }
    setState(() {
      _store = next;
    });
  }

  void _retry() {
    _userId = null;
    _store = null;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DigitalStore?>(
      future: _store,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        if (snapshot.hasError) {
          return TextButton(
            onPressed: _retry,
            child: Text(context.l10n.storeOwnershipRetry),
          );
        }
        if (snapshot.data == null) return const SizedBox.shrink();
        return widget.builder(context);
      },
    );
  }
}
