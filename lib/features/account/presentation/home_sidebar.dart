import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/brand_wordmark.dart';

Page<void> buildMenuPage(GoRouterState state) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    opaque: false,
    barrierDismissible: false,
    barrierColor: const Color(0x00000000),
    transitionDuration: AppDurations.medium,
    reverseTransitionDuration: AppDurations.medium,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
    child: const HomeSidebarPage(),
  );
}

class HomeSidebarPage extends StatefulWidget {
  const HomeSidebarPage({super.key});

  @override
  State<HomeSidebarPage> createState() => _HomeSidebarPageState();
}

class _HomeSidebarPageState extends State<HomeSidebarPage> {
  Animation<Offset>? _slide;
  CurvedAnimation? _curve;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_slide != null) return;
    final routeAnimation = ModalRoute.of(context)?.animation;
    if (routeAnimation == null) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    _curve = CurvedAnimation(parent: routeAnimation, curve: AppCurves.standard);
    _slide = Tween<Offset>(
      begin: Offset(rtl ? 1 : -1, 0),
      end: Offset.zero,
    ).animate(_curve!);
  }

  @override
  void dispose() {
    _curve?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panel = _SidebarPanel(onClose: () => context.pop());
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => context.pop(),
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Color(0x59000000)),
          ),
        ),
        SlideTransition(
          position: _slide ?? const AlwaysStoppedAnimation(Offset.zero),
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              final rtl = Directionality.of(context) == TextDirection.rtl;
              final dismiss = rtl ? velocity > 250 : velocity < -250;
              if (dismiss) context.pop();
            },
            child: panel,
          ),
        ),
      ],
    );
  }
}

class _SidebarPanel extends StatelessWidget {
  const _SidebarPanel({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final auth = AppScope.of(context).authController;
    final width = math.min(332.0, MediaQuery.sizeOf(context).width * 0.86);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Material(
        color: context.palette.surface,
        elevation: 12,
        shadowColor: const Color(0x33000000),
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: BorderDirectional(
                end: BorderSide(color: context.palette.hairline),
              ),
            ),
            child: SafeArea(
              child: ListenableBuilder(
                listenable: auth,
                builder: (context, _) {
                  final signedIn = auth.isSignedIn;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.md,
                          end: AppSpacing.xxs,
                        ),
                        child: Row(
                          children: [
                            const Expanded(
                              child: BrandWordmark(fontSize: 24, prominent: true),
                            ),
                            IconButton(
                              key: const Key('menu-close'),
                              tooltip: l10n.menuClose,
                              onPressed: onClose,
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: DefaultTextStyle.merge(
                          textAlign: TextAlign.start,
                          child: ListView(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.lg,
                            ),
                            children: [
                              for (final item in _items(l10n))
                                ListTile(
                                  key: item.key,
                                  leading: Icon(item.icon),
                                  title: Text(
                                    item.label,
                                    textAlign: TextAlign.start,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  onTap: () => context.push(item.route),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (!signedIn)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Text(
                            l10n.menuGuestHint,
                            textAlign: TextAlign.start,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem({
    required this.key,
    required this.icon,
    required this.label,
    required this.route,
  });

  final Key key;
  final IconData icon;
  final String label;
  final String route;
}

List<_MenuItem> _items(AppLocalizations l10n) {
  return [
    _MenuItem(
      key: const Key('menu-about'),
      icon: Icons.info_outline_rounded,
      label: l10n.menuAbout,
      route: AppRoutes.about,
    ),
    _MenuItem(
      key: const Key('menu-find-it'),
      icon: Icons.travel_explore_rounded,
      label: l10n.findItTitle,
      route: AppRoutes.findIt,
    ),
    _MenuItem(
      key: const Key('menu-web-qr'),
      icon: Icons.qr_code_rounded,
      label: l10n.menuWebQr,
      route: AppRoutes.webQr,
    ),
    _MenuItem(
      key: const Key('menu-support'),
      icon: Icons.support_agent_rounded,
      label: l10n.menuSupport,
      route: AppRoutes.support,
    ),
    _MenuItem(
      key: const Key('menu-live-support'),
      icon: Icons.headset_mic_rounded,
      label: l10n.menuLiveSupport,
      route: AppRoutes.liveSupport,
    ),
    _MenuItem(
      key: const Key('menu-contact-administration'),
      icon: Icons.campaign_rounded,
      label: l10n.menuContactAdministration,
      route: AppRoutes.administration,
    ),
    _MenuItem(
      key: const Key('menu-add-dealership'),
      icon: Icons.storefront_outlined,
      label: l10n.localeName == 'ar' ? 'إضافة مكتب سيارات' : 'Add a car dealership',
      route: AppRoutes.addDealership,
    ),
    _MenuItem(
      key: const Key('menu-add-agency'),
      icon: Icons.verified_outlined,
      label: l10n.localeName == 'ar' ? 'إضافة وكالة سيارات' : 'Add an official car agency',
      route: AppRoutes.addAgency,
    ),
    _MenuItem(
      key: const Key('menu-add-rental'),
      icon: Icons.car_rental_outlined,
      label: l10n.localeName == 'ar' ? 'إضافة مكتب تأجير سيارات' : 'Add a car rental office',
      route: AppRoutes.addRentalOffice,
    ),
    _MenuItem(
      key: const Key('menu-terms'),
      icon: Icons.description_outlined,
      label: l10n.menuTerms,
      route: AppRoutes.terms,
    ),
    _MenuItem(
      key: const Key('menu-privacy'),
      icon: Icons.privacy_tip_outlined,
      label: l10n.menuPrivacy,
      route: AppRoutes.privacy,
    ),
  ];
}
