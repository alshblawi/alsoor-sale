import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/ad.dart';
import '../domain/listing_share.dart';

class ListingShareActions extends StatelessWidget {
  const ListingShareActions({super.key, required this.ad});

  final Ad ad;

  Future<void> _share() async {
    await SharePlus.instance.share(
      ShareParams(title: ad.title, text: listingShareMessageFor(ad)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const Key('listing-share'),
      onPressed: _share,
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
