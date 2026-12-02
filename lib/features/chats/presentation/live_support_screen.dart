import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../routing/app_routes.dart';
import '../domain/chat_models.dart';

/// Opens the signed-in user's conversation with the official support account.
///
/// Guests go through the existing sign-in screen and return here. The screen
/// does not invent a reply or an online status.
class LiveSupportScreen extends StatefulWidget {
  const LiveSupportScreen({super.key});

  @override
  State<LiveSupportScreen> createState() => _LiveSupportScreenState();
}

class _LiveSupportScreenState extends State<LiveSupportScreen> {
  String? _error;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (!mounted) return;
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.go(AppRoutes.signInReturn(AppRoutes.liveSupport));
      return;
    }
    try {
      final id = await AppScope.of(context).chatRepository.startSupportChat();
      if (!mounted) return;
      context.pushReplacement(AppRoutes.conversationPath(id));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(context.l10n, error));
    }
  }

  String _message(AppLocalizations l10n, Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('support_not_configured')) {
      return l10n.liveSupportUnavailable;
    }
    if (error is ChatFailure &&
        error.message.toLowerCase().contains('support_not_configured')) {
      return l10n.liveSupportUnavailable;
    }
    return l10n.liveSupportFailed;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.menuLiveSupport)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _error == null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      key: Key('live-support-loading'),
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.liveSupportOpening, textAlign: TextAlign.center),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      key: const Key('live-support-error'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      key: const Key('live-support-retry'),
                      onPressed: () {
                        setState(() => _error = null);
                        _open();
                      },
                      child: Text(l10n.authRetry),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
