import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/localization/l10n.dart';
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
    return Center(
      child: OutlinedButton.icon(
        key: const Key('listing-share'),
        onPressed: _share,
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: Size.zero,
        ),
        icon: const Icon(Icons.ios_share_rounded, size: 18),
        label: Text(context.l10n.listingShare),
      ),
    );
  }
}
