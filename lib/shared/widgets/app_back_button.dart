import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_palette.dart';
import '../../routing/app_routes.dart';
import '../../routing/category_back.dart';

/// One back arrow for every screen except Home.
///
/// The icon follows the current text direction, so it points left in English
/// and right in Arabic. A route that was pushed is popped, which keeps the
/// screen underneath. A main tab with nothing to pop returns to Home without
/// clearing that tab.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.color,
    this.onPressed,
    this.inset = true,
  });

  static const Key buttonKey = Key('app-back');

  /// Distance from the safe screen edge to the button.
  static const double edgeInset = 20;

  static const double buttonSize = 40;

  /// App-bar slot that holds [edgeInset] plus the button, with no extra gap.
  static const double slotWidth = edgeInset + buttonSize;

  final Color? color;

  /// When set, the arrow runs this instead of leaving the route.
  /// Car listing step 2 uses it to return to step 1.
  final VoidCallback? onPressed;

  /// App bars use this inset. Overlays that already pad to [edgeInset] pass false.
  final bool inset;

  static GoRouterState? _routerState(BuildContext context) {
    try {
      return GoRouterState.of(context);
    } catch (_) {
      return null;
    }
  }

  static void goBack(BuildContext context) {
    final state = _routerState(context);
    final fromLevel = state?.extra == categoryLevelExtra;
    final parent = state == null ? null : categoryBackLocation(state.uri);
    final navigator = Navigator.of(context);
    if (fromLevel && navigator.canPop()) {
      navigator.pop();
      return;
    }
    if (parent != null) {
      context.go(parent);
      return;
    }
    if (navigator.canPop()) {
      navigator.maybePop();
      return;
    }
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell != null && shell.currentIndex != 0) {
      shell.goBranch(0);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    final path = state?.uri.path ?? '';
    if (path != AppRoutes.home) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final palette = context.palette;
    // Light stays a white circle and a black arrow. Dark uses a dark disc
    // so the white arrow is not lost on a white plate.
    final button = IconButton(
      key: buttonKey,
      color: color,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      style: IconButton.styleFrom(
        backgroundColor: dark ? palette.silver100 : const Color(0xFFFFFFFF),
        foregroundColor:
            color ?? (dark ? palette.textPrimary : const Color(0xFF000000)),
        side: BorderSide(
          color: dark ? palette.silver300 : const Color(0xFFE6E6E6),
        ),
        shape: const CircleBorder(),
        fixedSize: const Size(buttonSize, buttonSize),
        minimumSize: const Size(buttonSize, buttonSize),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: () {
        final override = onPressed;
        if (override != null) {
          override();
          return;
        }
        goBack(context);
      },
      icon: const Icon(Icons.arrow_back, size: 22),
    );
    if (!inset) return button;
    // Start padding follows RTL, so the circle sits on the right in Arabic.
    // The app bar already applies SafeArea, so this is not added again.
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: edgeInset),
      child: Align(alignment: AlignmentDirectional.centerStart, child: button),
    );
  }
}

/// Keeps system Back and the edge swipe on the same parent as the header.
class CategoryRouteScope extends StatelessWidget {
  const CategoryRouteScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final state = GoRouterState.of(context);
    final parent = categoryBackLocation(state.uri);
    final fromLevel = state.extra == categoryLevelExtra;
    final intercept = parent != null && !fromLevel;
    return PopScope(
      canPop: !intercept,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) AppBackButton.goBack(context);
      },
      child: child,
    );
  }
}

/// Platform page transition, including the iOS edge swipe that pops.
Widget appPlatformTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final route = ModalRoute.of(context);
  if (route is! PageRoute<dynamic>) return child;
  return Theme.of(context).pageTransitionsTheme.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    child,
  );
}
