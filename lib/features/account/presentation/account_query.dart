import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../shared/widgets/empty_state.dart';
import '../domain/account_failure.dart';
import 'account_messages.dart';

/// Loads one account query and shows a failure instead of an empty success.
class AccountQuery<T> extends StatefulWidget {
  const AccountQuery({
    super.key,
    required this.load,
    required this.builder,
    this.reloadToken = 0,
  });

  final Future<T> Function() load;
  final int reloadToken;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;

  @override
  State<AccountQuery<T>> createState() => _AccountQueryState<T>();
}

class _AccountQueryState<T> extends State<AccountQuery<T>> {
  Future<T>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= widget.load();
  }

  @override
  void didUpdateWidget(AccountQuery<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      _reload();
    }
  }

  Future<void> _reload() {
    final future = widget.load();
    setState(() {
      _future = future;
    });
    return future.then((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          final error = snapshot.error;
          final failure = error is AccountFailure
              ? error
              : AccountFailure.from(error ?? 'unknown');
          return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: context.l10n.menuCouldNotLoad,
            message: accountFailureMessage(context.l10n, failure),
            actionLabel: context.l10n.authRetry,
            onAction: _reload,
          );
        }
        return widget.builder(context, snapshot.data as T, _reload);
      },
    );
  }
}
