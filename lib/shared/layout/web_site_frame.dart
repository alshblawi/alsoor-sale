import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/di/app_scope.dart';
import '../../core/localization/l10n.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/responsive.dart';
import '../../routing/app_routes.dart';
import '../widgets/app_search_field.dart';
import '../widgets/brand_wordmark.dart';
import '../widgets/sidebar_menu_icon.dart';

const _headerIconStyle = ButtonStyle(
  fixedSize: WidgetStatePropertyAll(Size(40, 40)),
  minimumSize: WidgetStatePropertyAll(Size(40, 40)),
  maximumSize: WidgetStatePropertyAll(Size(40, 40)),
  padding: WidgetStatePropertyAll(EdgeInsets.zero),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

const _logoAsset = 'assets/icons/alsoor_sale_icon.png';

/// Desktop, tablet, and mobile-browser frame. It is not used on iOS or Android.
class WebSiteFrame extends StatefulWidget {
  const WebSiteFrame({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  State<WebSiteFrame> createState() => _WebSiteFrameState();
}

class _WebSiteFrameState extends State<WebSiteFrame> {
  bool _open = false;
  late String _path;
  final FocusNode _menuFocus = FocusNode(debugLabel: 'website-menu');

  @override
  void initState() {
    super.initState();
    _path = _currentPath();
    widget.router.routerDelegate.addListener(_onRoute);
  }

  @override
  void didUpdateWidget(covariant WebSiteFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router == widget.router) return;
    oldWidget.router.routerDelegate.removeListener(_onRoute);
    widget.router.routerDelegate.addListener(_onRoute);
    _path = _currentPath();
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRoute);
    _menuFocus.dispose();
    super.dispose();
  }

  String _currentPath() {
    final matches = widget.router.routerDelegate.currentConfiguration;
    return matches.isEmpty ? '' : matches.uri.path;
  }

  void _onRoute() {
    if (!mounted) return;
    final next = _currentPath();
    final changed = next != _path;
    _path = next;
    void apply() {
      if (!mounted) return;
      setState(() {
        if (changed) _open = false;
      });
    }

    final phase = WidgetsBinding.instance.schedulerPhase;
    final duringBuild =
        phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks;
    if (duringBuild) {
      WidgetsBinding.instance.addPostFrameCallback((_) => apply());
      return;
    }
    apply();
  }

  void _toggleDrawer() {
    final next = !_open;
    setState(() => _open = next);
    if (!next) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) _menuFocus.requestFocus();
    });
  }

  void _closeDrawer() {
    if (!_open) return;
    setState(() => _open = false);
  }

  void _openRoute(String route, {required bool replace}) {
    final here = _currentPath() == route;
    setState(() => _open = false);
    if (here) return;
    if (replace) {
      widget.router.go(route);
      return;
    }
    widget.router.push(route);
  }

  @override
  Widget build(BuildContext context) {
    if (_currentPath() == AppRoutes.onboarding) return widget.child;
    final scaffold = Scaffold(
      key: const Key('website-frame'),
      body: Column(
        children: [
          _WebsiteHeader(router: widget.router, onMenu: _toggleDrawer),
          Expanded(
            child: Stack(
              children: [
                widget.child,
                if (_open)
                  _WebsiteDrawer(
                    focusNode: _menuFocus,
                    onClose: _closeDrawer,
                    onOpen: _openRoute,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return _OverlayHost(
      child: Shortcuts(
        shortcuts: _open
            ? const {
                SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
              }
            : const {},
        child: Actions(
          actions: {
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                _closeDrawer();
                return null;
              },
            ),
          },
          child: scaffold,
        ),
      ),
    );
  }
}

/// Gives the header an [Overlay] so tooltips work outside the page navigator.
class _OverlayHost extends StatefulWidget {
  const _OverlayHost({required this.child});

  final Widget child;

  @override
  State<_OverlayHost> createState() => _OverlayHostState();
}

class _OverlayHostState extends State<_OverlayHost> {
  late final OverlayEntry _entry = OverlayEntry(
    builder: (context) => widget.child,
  );

  @override
  void didUpdateWidget(covariant _OverlayHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) {
    return Overlay(initialEntries: [_entry]);
  }
}

class _WebsiteHeader extends StatelessWidget {
  const _WebsiteHeader({required this.router, required this.onMenu});

  final GoRouter router;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final width = context.screenWidth;
    final compact = width < Breakpoints.medium;
    final expanded = width >= Breakpoints.expanded;
    final palette = context.palette;
    return Material(
      key: const Key('website-header'),
      color: palette.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.hairline)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: Breakpoints.maxContentWidth,
                ),
                child: compact
                    ? _CompactHeader(router: router, onMenu: onMenu)
                    : _WideHeader(
                        router: router,
                        onMenu: onMenu,
                        showLabels: expanded,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('website-menu'),
      tooltip: context.l10n.menuOpen,
      style: _headerIconStyle,
      onPressed: onPressed,
      icon: const Icon(Icons.menu_rounded),
    );
  }
}

class _CompactHeader extends StatelessWidget {
  const _CompactHeader({required this.router, required this.onMenu});

  final GoRouter router;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MenuButton(onPressed: onMenu),
        Expanded(
          child: Center(
            child: _Logo(
              height: 44,
              header: true,
              onTap: () => router.go(AppRoutes.home),
            ),
          ),
        ),
        IconButton(
          key: const Key('website-search'),
          tooltip: context.l10n.searchHint,
          style: _headerIconStyle,
          onPressed: () => router.go(AppRoutes.search),
          icon: const Icon(Icons.search_rounded),
        ),
      ],
    );
  }
}

class _WideHeader extends StatelessWidget {
  const _WideHeader({
    required this.router,
    required this.onMenu,
    required this.showLabels,
  });

  final GoRouter router;
  final VoidCallback onMenu;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MenuButton(onPressed: onMenu),
        const SizedBox(width: AppSpacing.xs),
        _Logo(height: 48, header: true, onTap: () => router.go(AppRoutes.home)),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _PrimaryNav(router: router)),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          height: 48,
          width: showLabels ? 280 : 200,
          child: AppSearchField(
            key: const Key('website-search'),
            hintText: context.l10n.searchHint,
            onSubmitted: (value) {
              final query = value.trim();
              router.go(
                query.isEmpty
                    ? AppRoutes.search
                    : '${AppRoutes.search}?q=${Uri.encodeQueryComponent(query)}',
              );
            },
          ),
        ),
        const _HeaderTools(),
      ],
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.onTap, required this.height, this.header = false});

  final VoidCallback onTap;
  final double height;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: header ? const Key('website-logo') : null,
      onTap: onTap,
      borderRadius: AppRadii.mdAll,
      child: SizedBox(
        width: height,
        height: height,
        child: Image.asset(
          _logoAsset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          semanticLabel: AppConstants.appName,
        ),
      ),
    );
  }
}

class _HeaderTools extends StatelessWidget {
  const _HeaderTools();

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final theme = AppScope.of(context).themeController;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('website-language'),
          tooltip: context.l10n.changeLanguage,
          style: _headerIconStyle,
          onPressed: () {
            final next = code == 'ar' ? 'en' : 'ar';
            final scope = AppScope.of(context);
            scope.localeController.setLocale(Locale(next));
            scope.authController.syncPreferredLanguage(next);
          },
          icon: const Icon(Icons.translate_rounded),
        ),
        ListenableBuilder(
          listenable: theme,
          builder: (context, _) => IconButton(
            key: const Key('website-theme'),
            tooltip: context.l10n.homeThemeToggle,
            style: _headerIconStyle,
            onPressed: () => theme.setSetting(
              dark ? AppThemeSetting.light : AppThemeSetting.dark,
            ),
            icon: Icon(
              dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
        ),
      ],
    );
  }
}

class _PrimaryNav extends StatelessWidget {
  const _PrimaryNav({required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final matches = router.routerDelegate.currentConfiguration;
    final path = matches.isEmpty ? '' : matches.uri.path;
    final items = <(String, String)>[
      (AppRoutes.home, l10n.navHome),
      (AppRoutes.categories, l10n.navCategories),
      (AppRoutes.addAd, l10n.navAddAd),
      (AppRoutes.chats, l10n.navChats),
      (AppRoutes.profile, l10n.navProfile),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.xxs),
              child: TextButton(
                key: Key('website-nav-${item.$1}'),
                onPressed: () => router.go(item.$1),
                style: TextButton.styleFrom(
                  foregroundColor: _selected(path, item.$1)
                      ? context.palette.textPrimary
                      : context.palette.textTertiary,
                ),
                child: Text(item.$2),
              ),
            ),
        ],
      ),
    );
  }

  bool _selected(String path, String route) {
    if (route == AppRoutes.home) return path == route;
    return path == route || path.startsWith('$route/');
  }
}

class _DrawerLink {
  const _DrawerLink({
    required this.route,
    required this.label,
    required this.replace,
    this.icon,
    this.iconAsset,
  });

  final String route;
  final String label;
  final IconData? icon;
  final String? iconAsset;
  final bool replace;
}

/// Menu painted inside the frame.
///
/// The frame is a parent of GoRouter's navigator, so a Material [Drawer]
/// has no route to close and its item taps never navigate.
class _WebsiteDrawer extends StatelessWidget {
  const _WebsiteDrawer({
    required this.focusNode,
    required this.onClose,
    required this.onOpen,
  });

  final FocusNode focusNode;
  final VoidCallback onClose;
  final void Function(String route, {required bool replace}) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = math.min(332.0, MediaQuery.sizeOf(context).width * 0.86);
    final links = <_DrawerLink>[
      _DrawerLink(
        route: AppRoutes.home,
        label: l10n.navHome,
        icon: Icons.home_rounded,
        replace: true,
      ),
      _DrawerLink(
        route: AppRoutes.categories,
        label: l10n.navCategories,
        icon: Icons.grid_view_rounded,
        replace: true,
      ),
      _DrawerLink(
        route: AppRoutes.addAd,
        label: l10n.navAddAd,
        icon: Icons.add_circle_rounded,
        replace: true,
      ),
      _DrawerLink(
        route: AppRoutes.chats,
        label: l10n.navChats,
        icon: Icons.chat_bubble_rounded,
        replace: true,
      ),
      _DrawerLink(
        route: AppRoutes.profile,
        label: l10n.navProfile,
        icon: Icons.person_rounded,
        replace: true,
      ),
      _DrawerLink(
        route: AppRoutes.about,
        label: l10n.menuAbout,
        iconAsset: 'about',
        replace: false,
      ),
      _DrawerLink(
        route: AppRoutes.webQr,
        label: l10n.menuWebQr,
        iconAsset: 'web-qr',
        replace: false,
      ),
      _DrawerLink(
        route: AppRoutes.support,
        label: l10n.menuSupport,
        iconAsset: 'support',
        replace: false,
      ),
      _DrawerLink(
        route: AppRoutes.terms,
        label: l10n.menuTerms,
        iconAsset: 'terms',
        replace: false,
      ),
      _DrawerLink(
        route: AppRoutes.privacy,
        label: l10n.menuPrivacy,
        iconAsset: 'privacy',
        replace: false,
      ),
    ];
    return Stack(
      key: const Key('website-drawer'),
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const Key('website-drawer-barrier'),
            onTap: onClose,
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Color(0x59000000)),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Focus(
            focusNode: focusNode,
            autofocus: true,
            onKeyEvent: (node, event) {
              if (event is! KeyDownEvent ||
                  event.logicalKey != LogicalKeyboardKey.escape) {
                return KeyEventResult.ignored;
              }
              onClose();
              return KeyEventResult.handled;
            },
            child: Material(
              color: context.palette.surface,
              elevation: 12,
              shadowColor: const Color(0x33000000),
              child: SizedBox(
                width: width,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      end: BorderSide(color: context.palette.hairline),
                    ),
                  ),
                  child: DefaultTextStyle.merge(
                    textAlign: TextAlign.start,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.xs,
                            AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              _Logo(
                                height: 48,
                                onTap: () =>
                                    onOpen(AppRoutes.home, replace: true),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              const Expanded(
                                child: BrandWordmark(
                                  fontSize: 22,
                                  prominent: true,
                                ),
                              ),
                              IconButton(
                                key: const Key('website-drawer-close'),
                                tooltip: l10n.menuClose,
                                onPressed: onClose,
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ),
                        for (final (index, link) in links.indexed) ...[
                          if (index == 5) const Divider(),
                          ListTile(
                            key: Key('website-drawer-${link.route}'),
                            leading: link.iconAsset != null
                                ? SidebarMenuIcon(link.iconAsset!)
                                : Icon(link.icon),
                            title: Text(
                              link.label,
                              textAlign: TextAlign.start,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () =>
                                onOpen(link.route, replace: link.replace),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
