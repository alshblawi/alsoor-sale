import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scalloped verification seal with a white check.
///
/// A verified person uses the blue seal. A verified company uses the gold
/// seal. A verified individual administrator uses the gray seal. Callers set
/// the flags from server data. The mark is only the symbol.
class BlueVerifiedBadge extends StatelessWidget {
  const BlueVerifiedBadge({
    super.key,
    this.size = nameSize,
    this.administrator = false,
    this.company = false,
    this.lift = false,
  });

  /// Instagram-scale seal beside a username.
  static const double nameSize = 17;

  /// Space between the username and the seal.
  static const double nameGap = 6;

  final double size;

  /// True only when this verified account is a server-authorized administrator.
  final bool administrator;

  /// True when the verified account is a company.
  final bool company;

  /// Sits the seal slightly above a name's baseline.
  final bool lift;

  static const Color blue = Color(0xFF3897F0);
  static const Color administratorGray = Color(0xFF8B9AA3);
  static const Color companyGold = Color(0xFFC6A15B);

  @override
  Widget build(BuildContext context) {
    final color = administrator
        ? administratorGray
        : (company ? companyGold : blue);
    final name = administrator
        ? 'admin-verified-badge'
        : (company ? 'gold-verified-badge' : 'blue-verified-badge');
    final seal = SizedBox(
      key: Key(name),
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VerifiedSealPainter(color),
        child: Icon(
          Icons.check_rounded,
          color: Colors.white,
          size: size * 0.62,
        ),
      ),
    );
    if (!lift) return seal;
    return Transform.translate(offset: const Offset(0, -2), child: seal);
  }
}

class _VerifiedSealPainter extends CustomPainter {
  const _VerifiedSealPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.84;
    const bumps = 12;
    final path = Path();
    for (var index = 0; index < bumps; index++) {
      final startAngle = -math.pi / 2 + index * 2 * math.pi / bumps;
      final endAngle = startAngle + 2 * math.pi / bumps;
      final middle = (startAngle + endAngle) / 2;
      final start = Offset(
        center.dx + outer * math.cos(startAngle),
        center.dy + outer * math.sin(startAngle),
      );
      final end = Offset(
        center.dx + outer * math.cos(endAngle),
        center.dy + outer * math.sin(endAngle),
      );
      final control = Offset(
        center.dx + inner * math.cos(middle),
        center.dy + inner * math.sin(middle),
      );
      if (index == 0) path.moveTo(start.dx, start.dy);
      path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VerifiedSealPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
