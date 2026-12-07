import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../routing/app_routes.dart';
import '../../auth/application/auth_controller.dart';
import '../../chats/domain/chat_models.dart';
import '../domain/ad.dart';
import '../domain/listing_share.dart';
import 'listing_share_actions.dart';

class ListingContactSection extends StatefulWidget {
  const ListingContactSection({
    super.key,
    required this.ad,
    this.showContactActions = true,
  }) : _bottomBar = false;

  const ListingContactSection.bottomBar({super.key, required this.ad})
    : showContactActions = true,
      _bottomBar = true;

  final Ad ad;
  final bool showContactActions;
  final bool _bottomBar;

  @override
  State<ListingContactSection> createState() => _ListingContactSectionState();
}

class _ListingContactSectionState extends State<ListingContactSection> {
  var _startingChat = false;

  Future<void> _launch(Uri uri) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (opened || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.listingContactFailed)));
  }

  Future<void> _chat() async {
    if (_startingChat) return;
    final auth = AppScope.of(context).authController;
    if (!auth.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    setState(() => _startingChat = true);
    try {
      final chat = AppScope.of(context).chatRepository;
      final id = await chat.startListingChat(widget.ad.id);
      if (!mounted) return;
      context.push(AppRoutes.conversationPath(id));
    } catch (error) {
      if (!mounted) return;
      final failure = error is ChatFailure ? error : ChatFailure('$error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.unavailable
                ? context.l10n.listingChatUnavailable
                : context.l10n.listingChatFailed,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authController;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) => _body(context, auth),
    );
  }

  Widget _body(BuildContext context, AuthController auth) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ad = widget.ad;
    final phone = ad.contactPhone;
    final mine = auth.isSignedIn && auth.account?.id == ad.ownerId;
    final showChat = ad.inAppChat && ad.ownerId != null && !mine;
    final sellerId = ad.companyId ?? ad.ownerId;
    if (!widget._bottomBar &&
        ad.sellerName.isEmpty &&
        phone == null &&
        !showChat &&
        sellerId == null) {
      return widget.showContactActions
          ? ListingShareActions(ad: ad)
          : const SizedBox.shrink();
    }
    final language = Localizations.localeOf(context).languageCode;
    final company = ad.companyNameFor(language);
    final contactActions = <Widget>[
      if (widget.showContactActions && phone != null)
        _SellerAction(
          key: const Key('listing-call'),
          icon: Icons.call_outlined,
          label: l10n.listingCall,
          filled: true,
          fillColor: const Color(0xFF175CD3),
          onPressed: () => _launch(Uri.parse('tel:$phone')),
        ),
      if (widget.showContactActions && phone != null)
        _SellerAction(
          key: const Key('listing-whatsapp'),
          icon: Icons.chat_outlined,
          mark: const WhatsAppMark(),
          label: l10n.listingWhatsApp,
          filled: true,
          fillColor: const Color(0xFF1B8A3E),
          onPressed: () =>
              _launch(whatsAppListingUri(phone, listingShareMessageFor(ad))),
        ),
    ];
    final messagingActions = <Widget>[
      if (widget.showContactActions && showChat)
        _SellerAction(
          key: const Key('listing-chat'),
          icon: Icons.forum_outlined,
          label: l10n.listingChat,
          filled: true,
          onPressed: _startingChat ? null : _chat,
        ),
      if (!widget._bottomBar && widget.showContactActions)
        ListingShareActions(ad: ad),
    ];
    if (widget._bottomBar) {
      final actions = [...contactActions, ...messagingActions];
      if (actions.isEmpty) return const SizedBox.shrink();
      return DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surface,
          border: Border(top: BorderSide(color: context.palette.silver100)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: _SellerActionRow(
              key: const Key('listing-contact-bar'),
              actions: actions,
            ),
          ),
        ),
      );
    }
    return DecoratedBox(
      key: const Key('listing-seller'),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: context.palette.silver100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.listingSeller,
              textAlign: TextAlign.start,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _SellerAvatar(name: ad.sellerName, url: ad.sellerAvatarUrl),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (ad.sellerName.isNotEmpty)
                            Expanded(child: _SellerName(ad: ad))
                          else
                            const Spacer(),
                          if (phone != null) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  phone,
                                  textAlign: TextAlign.end,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (company.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          company,
                          textAlign: TextAlign.start,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ],
                      if (ad.sellerBio.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          ad.sellerBio,
                          textAlign: TextAlign.start,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (widget.showContactActions) ...[
              const SizedBox(height: AppSpacing.md),
              Column(
                key: const Key('listing-seller-actions'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (contactActions.isNotEmpty) ...[
                    _SellerActionRow(actions: contactActions),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  _SellerActionRow(actions: messagingActions),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SellerActionRow extends StatelessWidget {
  const _SellerActionRow({super.key, required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < actions.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: actions[index]),
        ],
      ],
    );
  }
}

class _SellerAvatar extends StatelessWidget {
  const _SellerAvatar({required this.name, required this.url});

  final String name;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initials = _initials(name);
    final image = url;
    return CircleAvatar(
      key: const Key('listing-seller-avatar'),
      radius: 24,
      backgroundColor: palette.silver100,
      foregroundColor: palette.textPrimary,
      backgroundImage: image == null ? null : NetworkImage(image),
      onBackgroundImageError: image == null ? null : (_, _) {},
      child: Text(initials, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part.characters.first)
      .toList();
  if (parts.isEmpty) return '';
  return parts.join();
}

class _SellerAction extends StatelessWidget {
  const _SellerAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.mark,
    this.filled = false,
    this.fillColor,
  });

  final IconData icon;
  final Widget? mark;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          mark ?? Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Text(label, maxLines: 1, softWrap: false),
        ],
      ),
    );
    final style = ButtonStyle(
      alignment: Alignment.center,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50)),
      maximumSize: const WidgetStatePropertyAll(Size.fromHeight(50)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      backgroundColor: fillColor == null
          ? null
          : WidgetStatePropertyAll(fillColor),
      foregroundColor: fillColor == null
          ? null
          : const WidgetStatePropertyAll(Colors.white),
    );
    if (filled) {
      return FilledButton(style: style, onPressed: onPressed, child: child);
    }
    return OutlinedButton(style: style, onPressed: onPressed, child: child);
  }
}

class _SellerName extends StatelessWidget {
  const _SellerName({required this.ad});

  final Ad ad;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    return Row(
      key: const Key('listing-seller-name'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            ad.sellerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.start,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// White WhatsApp glyph for the green contact button.
class WhatsAppMark extends StatelessWidget {
  const WhatsAppMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _WhatsAppMarkPainter(),
    );
  }
}

class _WhatsAppMarkPainter extends CustomPainter {
  const _WhatsAppMarkPainter();

  static final Path _path = _svgPath(_whatsAppPath);

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = _path.getBounds();
    final scale = size.shortestSide / math.max(bounds.width, bounds.height);
    canvas.save();
    canvas.translate(
      (size.width - bounds.width * scale) / 2 - bounds.left * scale,
      (size.height - bounds.height * scale) / 2 - bounds.top * scale,
    );
    canvas.scale(scale);
    canvas.drawPath(_path, Paint()..color = const Color(0xFFFFFFFF));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

const _whatsAppPath =
    'M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 0 1-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 0 1-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 0 1 2.893 6.994c-.003 5.45-4.435 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0 0 12.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 0 0 5.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 0 0-3.48-8.413z';

Path _svgPath(String source) {
  final path = Path();
  final tokens = RegExp(
    r'[MmLlHhVvCcAaZz]|-?\d*\.?\d+(?:e[-+]?\d+)?',
  ).allMatches(source).map((match) => match.group(0)!).toList();
  var index = 0;
  var cx = 0.0;
  var cy = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  var command = '';
  double number() => double.parse(tokens[index++]);
  while (index < tokens.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(tokens[index]))
      command = tokens[index++];
    switch (command) {
      case 'M':
        cx = number();
        cy = number();
        path.moveTo(cx, cy);
        startX = cx;
        startY = cy;
        command = 'L';
      case 'm':
        cx += number();
        cy += number();
        path.moveTo(cx, cy);
        startX = cx;
        startY = cy;
        command = 'l';
      case 'L':
        cx = number();
        cy = number();
        path.lineTo(cx, cy);
      case 'l':
        cx += number();
        cy += number();
        path.lineTo(cx, cy);
      case 'H':
        cx = number();
        path.lineTo(cx, cy);
      case 'h':
        cx += number();
        path.lineTo(cx, cy);
      case 'V':
        cy = number();
        path.lineTo(cx, cy);
      case 'v':
        cy += number();
        path.lineTo(cx, cy);
      case 'C':
        final x1 = number();
        final y1 = number();
        final x2 = number();
        final y2 = number();
        cx = number();
        cy = number();
        path.cubicTo(x1, y1, x2, y2, cx, cy);
      case 'c':
        final x1 = cx + number();
        final y1 = cy + number();
        final x2 = cx + number();
        final y2 = cy + number();
        final x = cx + number();
        final y = cy + number();
        path.cubicTo(x1, y1, x2, y2, x, y);
        cx = x;
        cy = y;
      case 'A':
      case 'a':
        final rx = number();
        final ry = number();
        final rotation = number();
        final large = number() != 0;
        final sweep = number() != 0;
        final rawX = number();
        final rawY = number();
        final x = command == 'a' ? cx + rawX : rawX;
        final y = command == 'a' ? cy + rawY : rawY;
        _svgArc(path, cx, cy, rx, ry, rotation, large, sweep, x, y);
        cx = x;
        cy = y;
      case 'Z':
      case 'z':
        path.close();
        cx = startX;
        cy = startY;
      default:
        break;
    }
  }
  return path;
}

void _svgArc(
  Path path,
  double x1,
  double y1,
  double rx,
  double ry,
  double rotation,
  bool large,
  bool sweep,
  double x2,
  double y2,
) {
  if ((x1 - x2).abs() < 1e-6 && (y1 - y2).abs() < 1e-6) return;
  if (rx == 0 || ry == 0) {
    path.lineTo(x2, y2);
    return;
  }
  rx = rx.abs();
  ry = ry.abs();
  final phi = rotation * math.pi / 180;
  final cos = math.cos(phi);
  final sin = math.sin(phi);
  final dx = (x1 - x2) / 2;
  final dy = (y1 - y2) / 2;
  final x1p = cos * dx + sin * dy;
  final y1p = -sin * dx + cos * dy;
  var rx2 = rx * rx;
  var ry2 = ry * ry;
  final lambda = x1p * x1p / rx2 + y1p * y1p / ry2;
  if (lambda > 1) {
    final scale = math.sqrt(lambda);
    rx *= scale;
    ry *= scale;
    rx2 = rx * rx;
    ry2 = ry * ry;
  }
  final sign = large == sweep ? -1.0 : 1.0;
  final coef =
      sign *
      math.sqrt(
        math.max(
          0,
          (rx2 * ry2 - rx2 * y1p * y1p - ry2 * x1p * x1p) /
              (rx2 * y1p * y1p + ry2 * x1p * x1p),
        ),
      );
  final cxp = coef * rx * y1p / ry;
  final cyp = coef * -ry * x1p / rx;
  final centerX = cos * cxp - sin * cyp + (x1 + x2) / 2;
  final centerY = sin * cxp + cos * cyp + (y1 + y2) / 2;
  double angle(double ux, double uy, double vx, double vy) {
    final dot =
        (ux * vx + uy * vy) /
        (math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy));
    final ang = math.acos(dot.clamp(-1.0, 1.0));
    return ux * vy - uy * vx < 0 ? -ang : ang;
  }

  final theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
  var delta = angle(
    (x1p - cxp) / rx,
    (y1p - cyp) / ry,
    (-x1p - cxp) / rx,
    (-y1p - cyp) / ry,
  );
  if (!sweep && delta > 0) delta -= math.pi * 2;
  if (sweep && delta < 0) delta += math.pi * 2;
  final segments = math.max(1, (delta.abs() / (math.pi / 2)).ceil());
  final step = delta / segments;
  for (var part = 0; part < segments; part++) {
    final t1 = theta1 + part * step;
    final alpha =
        math.sin(step) *
        (math.sqrt(4 + 3 * math.pow(math.tan(step / 2), 2)) - 1) /
        3;
    Offset point(double theta) {
      final unitX = math.cos(theta) * rx;
      final unitY = math.sin(theta) * ry;
      return Offset(
        centerX + cos * unitX - sin * unitY,
        centerY + sin * unitX + cos * unitY,
      );
    }

    Offset derivative(double theta) {
      final unitX = -math.sin(theta) * rx;
      final unitY = math.cos(theta) * ry;
      return Offset(cos * unitX - sin * unitY, sin * unitX + cos * unitY);
    }

    final p1 = point(t1);
    final p2 = point(t1 + step);
    final d1 = derivative(t1);
    final d2 = derivative(t1 + step);
    path.cubicTo(
      p1.dx + d1.dx * alpha,
      p1.dy + d1.dy * alpha,
      p2.dx - d2.dx * alpha,
      p2.dy - d2.dy * alpha,
      p2.dx,
      p2.dy,
    );
  }
}
