import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../routing/app_routes.dart';
import '../widgets/app_back_button.dart';
import '../widgets/empty_state.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: AppBackButton(),
      ),
      body: Center(
        child: EmptyState(
          icon: Icons.explore_off_rounded,
          title: l10n.notFoundTitle,
          message: l10n.notFoundMessage,
          actionLabel: l10n.backToHome,
          onAction: () => context.go(AppRoutes.home),
        ),
      ),
    );
  }
}
