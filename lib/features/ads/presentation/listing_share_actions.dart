import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/ad.dart';
import '../domain/listing_share.dart';

class ListingShareActions extends StatelessWidget {
  const ListingShareActions({
    super.key,
    required this.ad,
    this.iconOnly = false,
  });

  final Ad ad;
  final bool iconOnly;

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject();
    await SharePlus.instance.share(
      ShareParams(
        title: ad.title,
        text: listingShareMessageFor(ad),
        sharePositionOrigin: box is RenderBox && box.hasSize
            ? box.localToGlobal(Offset.zero) & box.size
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (iconOnly) {
      return IconButton(
        key: const Key('listing-share'),
        tooltip: context.l10n.listingShare,
        onPressed: () => _share(context),
        icon: const Icon(Icons.ios_share_rounded),
      );
    }
    return OutlinedButton(
      key: const Key('listing-share'),
      onPressed: () => _share(context),
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        minimumSize: const Size.fromHeight(50),
        maximumSize: const Size.fromHeight(50),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.ios_share_rounded, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Text(context.l10n.listingShare, maxLines: 1, softWrap: false),
          ],
        ),
      ),
    );
  }
}
