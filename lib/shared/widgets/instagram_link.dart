import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/localization/l10n.dart';

const alsoorInstagramUrl = 'https://www.instagram.com/alsoorsale/';

/// Opens the Instagram app when it is installed, otherwise the browser.
Future<void> openAlsoorInstagram() async {
  final web = Uri.parse(alsoorInstagramUrl);
  if (!kIsWeb) {
    final app = Uri.parse('instagram://user?username=alsoorsale');
    try {
      if (await canLaunchUrl(app)) {
        final opened = await launchUrl(
          app,
          mode: LaunchMode.externalApplication,
        );
        if (opened) return;
      }
    } catch (_) {
      // Fall through to the public profile.
    }
  }
  await launchUrl(
    web,
    mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
  );
}

/// Official Instagram brand glyph from Font Awesome, used only as a link.
class InstagramLink extends StatelessWidget {
  const InstagramLink({super.key, this.expand = false});

  final bool expand;

  @override
  Widget build(BuildContext context) {
    final label = Text(context.l10n.instagram);
    final icon = ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0xFFFEDA75),
          Color(0xFFFA7E1E),
          Color(0xFFD62976),
          Color(0xFF962FBF),
          Color(0xFF4F5BD5),
        ],
      ).createShader(bounds),
      child: const FaIcon(
        FontAwesomeIcons.instagram,
        size: 18,
        color: Colors.white,
      ),
    );
    if (!expand) {
      return TextButton.icon(
        key: const Key('instagram-link'),
        onPressed: openAlsoorInstagram,
        icon: icon,
        label: label,
      );
    }
    return ListTile(
      key: const Key('instagram-link'),
      leading: icon,
      title: label,
      onTap: openAlsoorInstagram,
    );
  }
}
