import 'package:flutter/material.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../domain/pin_offer.dart';

const _pinBlue = Color(0xFF2F80ED);
const _strike = Color(0xFFE53935);

/// Opens the pin offer. A system back returns null and publishes nothing.
Future<Object?> showListingPinOffer(BuildContext context) {
  return Navigator.of(context).push<Object>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => const ListingPinOfferScreen(),
    ),
  );
}

class ListingPinOfferScreen extends StatefulWidget {
  const ListingPinOfferScreen({super.key});

  @override
  State<ListingPinOfferScreen> createState() => _ListingPinOfferScreenState();
}

class _ListingPinOfferScreenState extends State<ListingPinOfferScreen> {
  PinPlan? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  AppBackButton(onPressed: () => Navigator.of(context).pop()),
                  const Spacer(),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: _pinBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.push_pin_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.pinOfferTitle,
                    key: const Key('pin-offer-title'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.pinOfferBody,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final plan in pinPlans) ...[
                    _PlanCard(
                      plan: plan,
                      arabic: arabic,
                      selected: _selected?.productId == plan.productId,
                      onTap: () => setState(() => _selected = plan),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      key: const Key('pin-offer-pay'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _pinBlue,
                        disabledBackgroundColor: palette.silver300,
                        foregroundColor: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadii.mdAll,
                        ),
                      ),
                      onPressed: null,
                      child: Text(
                        l10n.pinOfferPay,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('pin-offer-skip'),
                    onPressed: () =>
                        Navigator.of(context).pop(const ListingPinDeclined()),
                    child: Text(l10n.pinOfferSkip),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.arabic,
    required this.selected,
    required this.onTap,
  });

  final PinPlan plan;
  final bool arabic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final days = toEnglishDigits(
      '${plan.days} ${arabic ? 'أيام' : context.l10n.pinOfferDays}',
    );
    final badge = toEnglishDigits(
      arabic
          ? 'خصم ${plan.percentOff}%'
          : '${plan.percentOff}% ${context.l10n.pinOfferOff}',
    );
    return Material(
      color: palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        key: Key('pin-plan-${plan.days}'),
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadii.lgAll,
            border: Border.all(
              color: selected ? AppColors.controlActive : palette.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected
                    ? AppColors.controlActive
                    : palette.textTertiary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      days,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomPaint(
                          key: Key('pin-strike-${plan.days}'),
                          foregroundPainter: const _DiagonalStrike(),
                          child: Text(
                            toEnglishDigits(plan.wasPrice),
                            key: Key('pin-was-${plan.days}'),
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
                              color: palette.textTertiary,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          toEnglishDigits(plan.price),
                          key: Key('pin-price-${plan.days}'),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 22,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                            color: _pinBlue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                constraints: const BoxConstraints(minWidth: 76, minHeight: 28),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                decoration: const BoxDecoration(
                  color: _strike,
                  borderRadius: AppRadii.pillAll,
                ),
                child: Text(
                  badge,
                  key: Key('pin-off-${plan.days}'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin red line through the middle of the previous price.
class _DiagonalStrike extends CustomPainter {
  const _DiagonalStrike();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _strike
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    final tilt = size.height * 0.32;
    canvas.drawLine(
      Offset(0, mid + tilt),
      Offset(size.width, mid - tilt),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalStrike oldDelegate) => false;
}
