import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../routing/app_routes.dart';
import '../../../account/domain/account_failure.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/pressable.dart';
import '../../../listings/domain/image_only_listing.dart';
import '../../../categories/domain/ad_category.dart';
import '../../domain/ad.dart';
import '../../domain/relative_time.dart';
import '../listing_photo_viewer.dart';
import '../listing_price_label.dart';
import '../relative_publication_time.dart';

/// Clear red for a listing an administrator has pinned.
const Color pinnedListingRed = Color(0xFFD32F2F);

/// Icon plus the gap under it. Reserved on every tile so a pin cannot
/// overflow a card sized for the unpinned footer.
const double pinnedListingMarkHeight = 18;

/// Photo ratio for a listing card. Width divided by this value is the
/// photo height.
const double listingCardImageAspect = 3 / 2;

/// Shorter photo used only by Home recommended cards. Cover-fit keeps the
/// picture from stretching.
const double listingCardCompactImageAspect = 2.15;

/// Taller photo used only by home cards that pass [AdCard.frameColor].
const double listingCardPremiumImageAspect = 1.62;

const double _frameWidth = 1;
const double _photoInset = 3;
const double _homeTitleInset = 6;
const double _homePlaceGap = 9;

class AdCard extends StatelessWidget {
  const AdCard({
    super.key,
    required this.ad,
    this.onTap,
    this.width = 200,
    this.caption,
    this.compact = false,
    this.frameColor,
    this.showFavorite = false,
    this.horizontal = false,
  });

  final Ad ad;
  final VoidCallback? onTap;
  final double width;
  final String? caption;

  /// Shorter Home recommended card. Other surfaces keep the regular size.
  final bool compact;

  /// Ice-blue card edge used by the home feed.
  final Color? frameColor;

  /// Heart that saves the listing for the signed-in user.
  final bool showFavorite;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final price = _hidesPrice(ad, home: compact)
        ? ''
        : listingPriceLabel(l10n, ad);
    final premium = compact && frameColor != null;
    final gap = premium ? 6.0 : (compact ? 2.0 : AppSpacing.xxs);
    final seller = compact ? ad.sellerLabel(language) : '';
    return Pressable(
      onTap: onTap,
      pressedScale: 0.97,
      semanticLabel: ad.title,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(_frameWidth),
        foregroundDecoration: BoxDecoration(
          borderRadius: AppRadii.lgAll,
          border: Border.all(
            color: ad.pinned
                ? pinnedListingRed
                : (frameColor ?? context.palette.silver100),
            width: _frameWidth,
          ),
        ),
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: AppRadii.lgAll,
          boxShadow: frameColor == null
              ? AppShadows.subtle
              : const [
                  BoxShadow(
                    color: Color(0x14001A33),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
        clipBehavior: Clip.antiAlias,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.lg - _frameWidth),
          ),
          child: LayoutBuilder(
            builder: (context, cardConstraints) {
              final footer = Padding(
                padding: premium
                    ? const EdgeInsets.fromLTRB(12, _homeTitleInset, 12, 12)
                    : compact
                    ? const EdgeInsets.fromLTRB(8, _homeTitleInset, 8, 6)
                    : const EdgeInsets.all(AppSpacing.xs),
                child: _cardDetails(
                  context,
                  ad: ad,
                  theme: theme,
                  language: language,
                  price: price,
                  seller: seller,
                  compact: compact,
                  gap: gap,
                  caption: caption,
                  bounded: !horizontal && cardConstraints.maxHeight.isFinite,
                  showInlinePin: !horizontal && !compact,
                ),
              );
              final photo = Padding(
                padding: const EdgeInsets.all(_photoInset),
                child: ClipRRect(
                  key: const Key('listing-card-photo-clip'),
                  borderRadius: horizontal
                      ? const BorderRadiusDirectional.only(
                          topStart: Radius.circular(
                            AppRadii.lg - _frameWidth - _photoInset,
                          ),
                          bottomStart: Radius.circular(
                            AppRadii.lg - _frameWidth - _photoInset,
                          ),
                          topEnd: Radius.circular(AppSpacing.xs),
                          bottomEnd: Radius.circular(AppSpacing.xs),
                        ).resolve(Directionality.of(context))
                      : const BorderRadius.vertical(
                          top: Radius.circular(
                            AppRadii.lg - _frameWidth - _photoInset,
                          ),
                          bottom: Radius.circular(AppSpacing.xs),
                        ),
                  clipBehavior: Clip.antiAliasWithSaveLayer,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final laidOut = constraints.maxWidth;
                      final logical = laidOut.isFinite && laidOut > 0
                          ? laidOut
                          : width;
                      final image = ad.imageUrl;
                      const fallback = _ListingLogoFallback();
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          if (image == null)
                            fallback
                          else
                            NetworkListingImage(
                              url: image,
                              cacheWidth: listingCacheWidth(context, logical),
                              filterQuality: FilterQuality.low,
                              fallback: fallback,
                              deferFallback: true,
                            ),
                          if (ad.sold) const SoldRibbon(),
                          if (compact && ad.pinned)
                            const Positioned(
                              left: 4,
                              top: 4,
                              child: _CornerPin(),
                            ),
                          if (showFavorite)
                            PositionedDirectional(
                              bottom: 8,
                              end: 8,
                              child: ListingFavoriteButton(listingId: ad.id),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              );
              if (horizontal) {
                final photoWidth = math.min(
                  cardConstraints.maxWidth * .37,
                  190.0,
                );
                return Stack(
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: photoWidth,
                        end: Directionality.of(context) == TextDirection.rtl
                            ? AppSpacing.lg
                            : 0,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: 132),
                        child: Align(
                          alignment: AlignmentDirectional.topStart,
                          child: footer,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 0,
                      top: 0,
                      bottom: 0,
                      width: photoWidth,
                      child: photo,
                    ),
                    if (ad.pinned)
                      const Positioned(left: 6, top: 6, child: _CornerPin()),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: premium
                        ? listingCardPremiumImageAspect
                        : compact
                        ? listingCardCompactImageAspect
                        : listingCardImageAspect,
                    child: photo,
                  ),
                  if (cardConstraints.maxHeight.isFinite)
                    Expanded(child: footer)
                  else
                    footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CornerPin extends StatelessWidget {
  const _CornerPin();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surface,
        shape: BoxShape.circle,
      ),
      child: const Padding(
        padding: EdgeInsets.all(3),
        child: Icon(
          Icons.push_pin,
          key: Key('pinned-listing'),
          semanticLabel: 'مثبت',
          color: pinnedListingRed,
          size: 14,
        ),
      ),
    );
  }
}

Widget _cardDetails(
  BuildContext context, {
  required Ad ad,
  required ThemeData theme,
  required String language,
  required String price,
  required String seller,
  required bool compact,
  required double gap,
  required String? caption,
  required bool bounded,
  required bool showInlinePin,
}) {
  final vehicle = ad.category == AdCategory.vehicles;
  final top = _cardTop(
    context,
    ad: ad,
    theme: theme,
    language: language,
    seller: vehicle ? '' : seller,
    compact: compact,
    gap: gap,
    caption: caption,
    vehicle: vehicle,
  );
  final bottom = _cardBottom(
    context,
    ad: ad,
    theme: theme,
    language: language,
    price: price,
    vehicle: vehicle,
  );
  if (!bounded) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showInlinePin) _pinSlot(ad, compact: compact),
        top,
        bottom,
      ],
    );
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (showInlinePin) _pinSlot(ad, compact: compact),
      Expanded(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(width: constraints.maxWidth, child: top),
            );
          },
        ),
      ),
      bottom,
    ],
  );
}

Widget _pinSlot(Ad ad, {required bool compact}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (compact || ad.category == AdCategory.vehicles || ad.pinned)
        SizedBox(
          height: pinnedListingMarkHeight,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ad.pinned
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.push_pin,
                        key: Key('pinned-listing'),
                        size: 14,
                        color: pinnedListingRed,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'مثبت',
                        key: Key('pinned-listing-label'),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          color: pinnedListingRed,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          height: 1,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      if (ad.pinned) const SizedBox(height: 8),
    ],
  );
}

Widget _cardTop(
  BuildContext context, {
  required Ad ad,
  required ThemeData theme,
  required String language,
  required String seller,
  required bool compact,
  required double gap,
  required String? caption,
  required bool vehicle,
}) {
  final l10n = context.l10n;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (ad.simulated)
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(
            l10n.sampleListingBadge,
            key: const Key('sample-listing-badge'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: context.palette.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      Text(
        ad.title,
        key: const Key('listing-card-title'),
        maxLines: vehicle || compact ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: vehicle
            ? listingCardVehicleTitleStyle(theme)
            : listingCardTitleStyle(theme),
      ),
      if (!vehicle && seller.isNotEmpty) ...[
        SizedBox(height: gap),
        Text(
          seller,
          key: const Key('listing-seller'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
      ],
      if (!vehicle) ...[
        SizedBox(height: compact ? _homePlaceGap : gap),
        _ListingPlaceAndTime(
          city: ad.cityFor(language).trim(),
          publishedAt: ad.createdAt,
          style: theme.textTheme.bodySmall,
        ),
      ],
      if (ad.applicationsClosed) ...[
        const SizedBox(height: AppSpacing.xxs),
        Text(
          l10n.jobApplicationsClosed,
          key: const Key('applications-closed'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium,
        ),
      ],
      if (caption != null && caption.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xxs),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
      ],
    ],
  );
}

Widget _cardBottom(
  BuildContext context, {
  required Ad ad,
  required ThemeData theme,
  required String language,
  required String price,
  required bool vehicle,
}) {
  final priceText = price.isEmpty
      ? null
      : Text(
          price,
          key: const Key('listing-card-price'),
          maxLines: 1,
          softWrap: false,
          style: listingCardPriceStyle(
            theme,
            dark: theme.brightness == Brightness.dark,
          ),
        );
  if (!vehicle) {
    if (priceText == null) return const SizedBox.shrink();
    return Align(alignment: Alignment.bottomLeft, child: priceText);
  }
  final meta = _ListingPlaceAndTime(
    city: ad.cityFor(language).trim(),
    publishedAt: ad.createdAt,
    style: theme.textTheme.bodySmall,
  );
  final year = ad.modelYear?.trim() ?? '';
  final mileage = ad.mileageText?.trim() ?? '';
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (year.isNotEmpty || mileage.isNotEmpty)
        _VehicleFacts(year: year, mileage: mileage, theme: theme),
      Divider(height: 6, thickness: 0.6, color: context.palette.hairline),
      const SizedBox(height: 3),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (priceText != null)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: priceText,
                ),
              ),
            const SizedBox(width: 8),
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: Directionality(
                  textDirection: Directionality.of(context),
                  child: meta,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _VehicleFacts extends StatelessWidget {
  const _VehicleFacts({
    required this.year,
    required this.mileage,
    required this.theme,
  });

  final String year;
  final String mileage;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final style = listingCardFactStyle(theme);
    final color = style.color;
    return FittedBox(
      key: const Key('listing-card-facts'),
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (year.isNotEmpty)
            _Fact(
              icon: Icons.calendar_today_outlined,
              label: year,
              style: style,
              color: color,
            ),
          if (year.isNotEmpty && mileage.isNotEmpty) const SizedBox(width: 8),
          if (mileage.isNotEmpty)
            _Fact(
              icon: Icons.speed_outlined,
              label: mileage,
              style: style,
              color: color,
            ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.label,
    required this.style,
    required this.color,
  });

  final IconData icon;
  final String label;
  final TextStyle style;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: style,
          strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
        ),
      ],
    );
  }
}

/// Price stays larger than the title on every listing card.
TextStyle listingCardPriceStyle(ThemeData theme, {required bool dark}) {
  final palette = theme.extension<AppPalette>();
  return (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.05,
    color:
        palette?.textPrimary ??
        (dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000)),
  );
}

/// Title sits above the price and stays smaller.
TextStyle listingCardTitleStyle(ThemeData theme) {
  return (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.15,
  );
}

/// Vehicle titles stay bold and still smaller than the price.
TextStyle listingCardVehicleTitleStyle(ThemeData theme) {
  return (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );
}

TextStyle listingCardFactStyle(ThemeData theme) {
  return (theme.textTheme.titleSmall ?? const TextStyle()).copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
}

/// Red banner shown on a listing the seller has marked sold.
class SoldRibbon extends StatelessWidget {
  const SoldRibbon({super.key});

  static const label = 'تم البيع';

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    return PositionedDirectional(
      top: 8,
      start: 8,
      child: DecoratedBox(
        key: const Key('sold-ribbon'),
        decoration: BoxDecoration(
          color: const Color(0xFFB42318),
          borderRadius: BorderRadius.circular(6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 6,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            english ? 'SOLD' : label,
            style: const TextStyle(
              inherit: false,
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _ListingLogoFallback extends StatelessWidget {
  const _ListingLogoFallback();

  static const asset = 'assets/icons/alsoor_icon.png';

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF4F7FC),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Image.asset(
            asset,
            key: Key('listing-logo-fallback'),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}

/// City and relative time share one row. A missing place omits the separator.
class _ListingPlaceAndTime extends StatelessWidget {
  const _ListingPlaceAndTime({
    required this.city,
    required this.publishedAt,
    required this.style,
  });

  final String city;
  final DateTime publishedAt;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final time = RelativePublicationTime(
      publishedAt: publishedAt,
      style: style,
    );
    if (city.isEmpty) return time;
    final separator = Text(
      '|',
      key: const Key('listing-card-meta-separator'),
      style: style,
    );
    return Row(
      key: const Key('listing-card-meta'),
      children: [
        Flexible(
          flex: 2,
          child: Text(
            city,
            key: const Key('listing-card-city'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        const SizedBox(width: 5),
        separator,
        const SizedBox(width: 5),
        Flexible(child: time),
      ],
    );
  }
}

/// Outer height of a Home recommended card, measured from the same text,
/// padding, and border that [AdCard] paints when [AdCard.compact] is set.
///
/// A fixed footer estimate clips Arabic titles and the publication line
/// once the text scale grows. This lays out the real strings at the card's
/// text width and rounds up to a physical pixel.
double compactHomeCardHeight(
  BuildContext context,
  Ad ad,
  double cardWidth, {
  bool premium = true,
}) {
  final theme = Theme.of(context);
  final direction = Directionality.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  final language = Localizations.localeOf(context).languageCode;
  final gap = premium ? 6.0 : 2.0;
  const padTop = _homeTitleInset;
  final padBottom = premium ? 12.0 : 6.0;
  const border = 2.0;
  final textWidth = math.max(1.0, cardWidth - border - (premium ? 24 : 16));
  final vehicle = ad.category == AdCategory.vehicles;
  final titleStyle = vehicle
      ? listingCardVehicleTitleStyle(theme)
      : listingCardTitleStyle(theme);
  final priceStyle = listingCardPriceStyle(
    theme,
    dark: theme.brightness == Brightness.dark,
  );
  final body = theme.textTheme.bodySmall;
  final price = _hidesPrice(ad, home: true)
      ? ''
      : listingPriceLabel(context.l10n, ad);
  final seller = vehicle ? '' : ad.sellerLabel(language);
  var footer = padTop + padBottom;
  footer += _paintedLine(ad.title, titleStyle, textWidth, 2, direction, scaler);
  final year = ad.modelYear?.trim() ?? '';
  final mileage = ad.mileageText?.trim() ?? '';
  if (vehicle && (year.isNotEmpty || mileage.isNotEmpty)) {
    footer += gap;
    footer += math.max(
      16,
      _paintedLine(
        '$year $mileage',
        listingCardFactStyle(theme),
        textWidth,
        1,
        direction,
        scaler,
      ),
    );
  }
  if (seller.isNotEmpty) {
    footer += gap;
    footer += _paintedLine(seller, body, textWidth, 1, direction, scaler);
  }
  final city = ad.cityFor(language).trim();
  final published = relativePublicationTime(
    publishedAt: ad.createdAt,
    now: DateTime.now(),
    languageCode: language,
  );
  final placeWidth = city.isEmpty
      ? _paintedLine(published, body, textWidth, 1, direction, scaler)
      : math.max(
          _paintedLine(city, body, textWidth, 1, direction, scaler),
          _paintedLine(published, body, textWidth, 1, direction, scaler),
        );
  if (vehicle) {
    footer += 9;
    final priceHeight = price.isEmpty
        ? 0.0
        : _paintedLine(price, priceStyle, textWidth, 1, direction, scaler);
    footer += math.max(priceHeight, placeWidth);
  } else {
    footer += _homePlaceGap;
    footer += placeWidth;
    if (price.isNotEmpty) {
      footer += _paintedLine(
        price,
        priceStyle,
        textWidth,
        1,
        direction,
        scaler,
      );
    }
  }
  if (ad.applicationsClosed) {
    footer += AppSpacing.xxs;
    footer += _paintedLine(
      context.l10n.jobApplicationsClosed,
      theme.textTheme.labelMedium,
      textWidth,
      1,
      direction,
      scaler,
    );
  }
  final image =
      math.max(0.0, cardWidth - border) /
      (premium ? listingCardPremiumImageAspect : listingCardCompactImageAspect);
  final raw = image + footer + border;
  final pixelRatio = MediaQuery.devicePixelRatioOf(context);
  return (raw * pixelRatio).ceilToDouble() / pixelRatio;
}

bool _hidesPrice(Ad ad, {required bool home}) {
  return ad.price == null &&
      ((home && !ad.onBid && ad.category != AdCategory.vehicles) ||
          adIsImageOnly(
            categorySlug: ad.category.slug,
            subcategorySlug: ad.subcategorySlug,
          ));
}

double _paintedLine(
  String text,
  TextStyle? style,
  double maxWidth,
  int maxLines,
  TextDirection direction,
  TextScaler scaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: text.isEmpty ? ' ' : text, style: style),
    textDirection: direction,
    textScaler: scaler,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  final height = painter.height;
  painter.dispose();
  return height;
}

/// Heart on a listing photo. A guest is sent to sign in. A signed-in member
/// saves or removes the real favorites row.
class ListingFavoriteButton extends StatefulWidget {
  const ListingFavoriteButton({
    super.key,
    required this.listingId,
    this.bookmark = false,
  });

  final String listingId;
  final bool bookmark;

  @override
  State<ListingFavoriteButton> createState() => _ListingFavoriteButtonState();
}

class _ListingFavoriteButtonState extends State<ListingFavoriteButton> {
  var _saved = false;
  var _busy = false;
  var _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _load();
  }

  Future<void> _load() async {
    final scope = AppScope.of(context);
    if (!scope.authController.isSignedIn) {
      if (_saved && mounted) setState(() => _saved = false);
      return;
    }
    try {
      final saved = await scope.accountRepository.listingIsFavorite(
        widget.listingId,
      );
      if (mounted) setState(() => _saved = saved);
    } catch (_) {}
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final scope = AppScope.of(context);
    if (!scope.authController.isSignedIn) {
      context.push(AppRoutes.signIn);
      return;
    }
    final next = !_saved;
    setState(() {
      _busy = true;
      _saved = next;
    });
    try {
      await scope.accountRepository.setFavorite(
        listingId: widget.listingId,
        saved: next,
      );
    } on AccountFailure {
      if (mounted) setState(() => _saved = !next);
    } catch (_) {
      if (mounted) setState(() => _saved = !next);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookmark) {
      final palette = context.palette;
      final color = _saved ? AppColors.controlActive : palette.textPrimary;
      return Tooltip(
        message: context.l10n.favorites,
        child: SizedBox(
          width: listingActionButtonSize.width,
          height: listingActionButtonSize.height,
          child: OutlinedButton(
            key: Key('favorite-${widget.listingId}'),
            onPressed: _busy ? null : _toggle,
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              disabledForegroundColor: color,
              backgroundColor: _saved
                  ? AppColors.controlActive.withValues(alpha: 0.12)
                  : Colors.transparent,
              side: BorderSide(
                color: _saved ? AppColors.controlActive : palette.silver200,
              ),
              shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
              padding: EdgeInsets.zero,
              minimumSize: listingActionButtonSize,
              maximumSize: listingActionButtonSize,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Icon(
              _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 18,
              color: color,
            ),
          ),
        ),
      );
    }
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: dark ? palette.silver100 : const Color(0xF2F6FAFD),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        key: Key('favorite-${widget.listingId}'),
        tooltip: context.l10n.favorites,
        onPressed: _busy ? null : _toggle,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        icon: Icon(
          _saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: 18,
          color: _saved ? const Color(0xFFD32F2F) : palette.textPrimary,
        ),
      ),
    );
  }
}
