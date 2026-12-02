import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';

/// Opens the ALSOOR TikTok profile. Nothing is followed or liked.
class AlsoorTikTok {
  const AlsoorTikTok._();

  static const username = 'alsoorsale';

  /// App link. It only opens the profile.
  static final appUri = Uri.parse('tiktok://user?username=$username');

  /// Browser fallback when the TikTok app is not installed.
  static final webUri = Uri.parse('https://www.tiktok.com/@$username');

  /// Widget tests replace the device launcher. Production leaves this null.
  static Future<bool> Function(Uri uri)? debugLaunch;

  static Future<bool> open() async {
    final launch = debugLaunch;
    if (launch != null) {
      try {
        if (await launch(appUri)) return true;
      } catch (_) {}
      try {
        return await launch(webUri);
      } catch (_) {
        return false;
      }
    }

    if (!kIsWeb) {
      try {
        if (await canLaunchUrl(appUri)) {
          final opened = await launchUrl(
            appUri,
            mode: LaunchMode.externalApplication,
          );
          if (opened) return true;
        }
      } catch (_) {}
    }

    try {
      return await launchUrl(
        webUri,
        mode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Profile row directly under the WhatsApp contact. The username stays hidden.
class AlsoorTikTokLink extends StatelessWidget {
  const AlsoorTikTokLink({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      key: const Key('settings-tiktok'),
      leading: const FaIcon(FontAwesomeIcons.tiktok, size: 22),
      title: Text(l10n.tiktokFollow),
      onTap: () async {
        final opened = await AlsoorTikTok.open();
        if (opened || !context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.settingsTiktokFailed)));
      },
    );
  }
}
