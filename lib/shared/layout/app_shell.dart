import 'dart:math' as math;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/l10n.dart';
import '../../core/theme/app_palette.dart';
import '../../features/chats/application/chat_inbox.dart';
import '../../features/location/presentation/startup_permissions.dart';
import 'active_branch.dart';
import 'keyboard_dismiss.dart';
import 'website_chrome.dart';

class _TabItem {
  const _TabItem(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Hosts the five main tabs. Phones keep the bottom bar. The website uses
/// the desktop header instead.
Color _navigationInk(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? Colors.white
    : Colors.black;

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelect(int index) {
    dismissKeyboard();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  List<_TabItem> _tabs(AppLocalizations l10n) => [
    _TabItem(Icons.home_outlined, Icons.home_rounded, l10n.navHome),
    _TabItem(
      Icons.grid_view_outlined,
      Icons.grid_view_rounded,
      l10n.navCategories,
    ),
    _TabItem(
      Icons.add_circle_outline_rounded,
      Icons.add_circle_rounded,
      l10n.navAddAd,
    ),
    _TabItem(
      Icons.chat_bubble_outline_rounded,
      Icons.chat_bubble_rounded,
      l10n.navChats,
    ),
    _TabItem(
      Icons.person_outline_rounded,
      Icons.person_rounded,
      l10n.navProfile,
    ),
  ];

  Widget _tabIcon(
    BuildContext context,
    IconData icon,
    int index, {
    required bool selected,
  }) {
    if (index == 2) {
      return Container(
        key: const Key('nav-add-button'),
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _navigationInk(context) : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? _navigationInk(context) : const Color(0xFFBDBDBD),
          ),
        ),
        child: Icon(
          Icons.add_rounded,
          size: 18,
          color: selected
              ? (Theme.of(context).brightness == Brightness.dark
                    ? Colors.black
                    : Colors.white)
              : const Color(0xFF757575),
        ),
      );
    }
    return _glyph(context, icon, chats: index == 3);
  }

  Widget _glyph(BuildContext context, IconData icon, {required bool chats}) {
    final glyph = Icon(icon);
    if (!chats) return glyph;
    final count = ChatInboxScope.of(context).unreadTotal;
    if (count <= 0) return glyph;
    final label = count > 99 ? '99+' : '$count';
    return Badge(
      key: const Key('nav-chats-unread'),
      label: Text(label),
      child: glyph,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs(context.l10n);
    final website = WebsiteChrome.isEnabled(context);

    return _withPermissions(
      ActiveBranch(
        index: navigationShell.currentIndex,
        child: Scaffold(
          backgroundColor: context.palette.background,
          body: navigationShell,
          bottomNavigationBar: website
              ? null
              : _GlassTabBar(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final theme = Theme.of(context);
                      final barTheme = theme.navigationBarTheme;
                      final base = theme.textTheme.labelSmall!;
                      final direction = Directionality.of(context);
                      final padding = barTheme.labelPadding?.resolve(direction);
                      final fontSize = _fittedNavLabelFontSize(
                        labels: [for (final tab in tabs) tab.label],
                        style: base.copyWith(fontWeight: FontWeight.w600),
                        slotWidth: constraints.maxWidth / tabs.length,
                        maxTextHeight:
                            (barTheme.height ?? 56) -
                            _navIconBox -
                            (padding?.top ?? 2) -
                            (padding?.bottom ?? 0),
                        textScaler: MediaQuery.textScalerOf(context),
                        textDirection: direction,
                      );
                      return NavigationBarTheme(
                        data: barTheme.copyWith(
                          iconTheme: WidgetStateProperty.resolveWith((states) {
                            final selected = states.contains(
                              WidgetState.selected,
                            );
                            return IconThemeData(
                              size: 24,
                              color: selected
                                  ? _navigationInk(context)
                                  : const Color(0xFF8E8E93),
                            );
                          }),
                          labelTextStyle: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            final selected = states.contains(
                              WidgetState.selected,
                            );
                            return base.copyWith(
                              fontSize: fontSize,
                              color: selected
                                  ? _navigationInk(context)
                                  : const Color(0xFF8E8E93),
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            );
                          }),
                        ),
                        child: DefaultTextStyle.merge(
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          child: NavigationBar(
                            backgroundColor: Colors.transparent,
                            indicatorColor: Colors.transparent,
                            selectedIndex: navigationShell.currentIndex,
                            onDestinationSelected: _onSelect,
                            destinations: [
                              for (final (index, tab) in tabs.indexed)
                                NavigationDestination(
                                  icon: _tabIcon(
                                    context,
                                    tab.icon,
                                    index,
                                    selected: false,
                                  ),
                                  selectedIcon: _tabIcon(
                                    context,
                                    tab.selectedIcon,
                                    index,
                                    selected: true,
                                  ),
                                  label: tab.label,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }

  Widget _withPermissions(Widget child) {
    return Stack(children: [child, const StartupPermissions()]);
  }
}

/// Height of the icon slot. [NavigationIndicator] is 32 tall, and the label
/// is placed directly under that box.
const _navIconBox = 32.0;

/// Largest label size that stays on one line inside its tab.
///
/// The bar clamps text scaling at 1.3. Above that, and on a narrow phone,
/// the unscaled label is reduced until the bold label fits the slot and the
/// remaining space under the icon. A label that already fits keeps
/// [TextStyle.fontSize].
double _fittedNavLabelFontSize({
  required List<String> labels,
  required TextStyle style,
  required double slotWidth,
  required double maxTextHeight,
  required TextScaler textScaler,
  required TextDirection textDirection,
}) {
  final base = style.fontSize ?? 11;
  if (!slotWidth.isFinite || slotWidth <= 0 || maxTextHeight <= 0) {
    return base;
  }
  final scaler = textScaler.clamp(minScaleFactor: 0, maxScaleFactor: 1.3);
  final widthBudget = math.max(1.0, slotWidth - 1);

  bool fits(double fontSize) {
    final probe = style.copyWith(fontSize: fontSize);
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: probe),
        textDirection: textDirection,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final fitsLabel =
          painter.width <= widthBudget && painter.height <= maxTextHeight;
      painter.dispose();
      if (!fitsLabel) return false;
    }
    return true;
  }

  if (fits(base)) return base;
  var low = 1.0;
  var high = base;
  if (!fits(low)) return low;
  for (var i = 0; i < 16; i++) {
    final mid = (low + high) / 2;
    if (fits(mid)) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return low;
}

/// Floating pearl glass. The blur is painted behind the bar, so the
/// destinations keep their own hit targets.
class _GlassTabBar extends StatelessWidget {
  const _GlassTabBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        12 + safe.left,
        0,
        12 + safe.right,
        8 + safe.bottom,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? context.palette.silver200
                    : const Color(0xFFE6E6E6),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: true,
              removeRight: true,
              removeBottom: true,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
