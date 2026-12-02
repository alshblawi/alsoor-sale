import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../auth/presentation/auth_required_view.dart';
import 'create_ad_form.dart';

class AddAdScreen extends StatelessWidget {
  const AddAdScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        if (!auth.isSignedIn) {
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: AppBackButton(),
            ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: AuthRequiredView(
                icon: Icons.add_circle_outline_rounded,
                title: context.l10n.authRequiredTitle,
                message: context.l10n.addAdAuthMessage,
              ),
            ),
          );
        }
        if (auth.profile?.isRestricted == true) {
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: AppBackButton(),
            ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: AuthRequiredView(
                icon: Icons.lock_outline_rounded,
                title: context.l10n.authAccountRestricted,
                message: context.l10n.authAccountRestrictedMessage,
                actionLabel: context.l10n.navProfile,
                onAction: () => context.go(AppRoutes.profile),
              ),
            ),
          );
        }
        return const CreateAdForm();
      },
    );
  }
}
