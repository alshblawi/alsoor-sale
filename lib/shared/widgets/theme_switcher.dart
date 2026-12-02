import 'package:flutter/material.dart';

import '../../core/di/app_scope.dart';
import '../../core/localization/l10n.dart';
import '../../core/theme/theme_controller.dart';

/// Light and Dark choices bound to the saved appearance setting.
class ThemeSwitcher extends StatelessWidget {
  const ThemeSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).themeController;
    final l10n = context.l10n;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SegmentedButton<AppThemeSetting>(
          key: const Key('theme-selector'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: AppThemeSetting.light,
              label: Text(l10n.themeLight),
            ),
            ButtonSegment(
              value: AppThemeSetting.dark,
              label: Text(l10n.themeDark),
            ),
            ButtonSegment(
              value: AppThemeSetting.system,
              label: Text(l10n.themeSystem),
            ),
          ],
          selected: {controller.setting},
          onSelectionChanged: (selection) {
            controller.setSetting(selection.first);
          },
        );
      },
    );
  }
}
