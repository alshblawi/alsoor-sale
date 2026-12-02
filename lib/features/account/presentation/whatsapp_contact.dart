import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';

/// Opens a WhatsApp chat with ALSOOR administration. Nothing is sent.
class AlsoorWhatsApp {
  const AlsoorWhatsApp._();

  static const countryCode = '+965';
  static const number = '69663320';
  static const phone = '96569663320';

  /// App link. No `text` parameter, so WhatsApp does not prefill a message.
  static final appUri = Uri.parse('whatsapp://send?phone=$phone');

  /// Browser fallback when the WhatsApp app is not installed.
  static final webUri = Uri.parse('https://wa.me/$phone');

  /// Widget tests replace the device launcher. Production leaves this null.
  static Future<bool> Function(Uri uri)? debugLaunch;

  /// Opens WhatsApp with a draft. WhatsApp does not send it.
  static Future<bool> openDraft(String? message) {
    final text = message?.trim() ?? '';
    if (text.isEmpty) return open();
    return _open(
      Uri.parse('whatsapp://send?phone=$phone&text=${Uri.encodeComponent(text)}'),
      Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(text)}'),
    );
  }

  static Future<bool> open() {
    return _open(appUri, webUri);
  }

  static Future<bool> _open(Uri app, Uri web) async {
    final launch = debugLaunch;
    if (launch != null) {
      try {
        if (await launch(app)) return true;
      } catch (_) {}
      try {
        return await launch(web);
      } catch (_) {
        return false;
      }
    }

    if (!kIsWeb) {
      try {
        if (await canLaunchUrl(app)) {
          final opened = await launchUrl(
            app,
            mode: LaunchMode.externalApplication,
          );
          if (opened) return true;
        }
      } catch (_) {}
    }

    try {
      return await launchUrl(
        web,
        mode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Settings row directly under Instagram. The number stays off the row.
class AlsoorWhatsAppLink extends StatelessWidget {
  const AlsoorWhatsAppLink({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      key: const Key('settings-whatsapp'),
      leading: const FaIcon(
        FontAwesomeIcons.whatsapp,
        size: 22,
        color: Color(0xFF25D366),
      ),
      title: Text(l10n.settingsContactUs),
      onTap: () async {
        final opened = await AlsoorWhatsApp.open();
        if (opened || !context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.settingsWhatsappFailed)));
      },
    );
  }
}
