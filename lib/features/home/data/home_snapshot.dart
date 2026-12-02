import 'dart:convert';
import 'dart:io';

import '../../ads/data/banner_repository.dart';
import '../../ads/data/public_image_store.dart';
import '../../ads/domain/ad.dart';
import '../../categories/domain/ad_category.dart';

/// The last above-the-fold Home payload, so the next cold launch can paint
/// before the network listing and banner queries return.
class HomeSnapshot {
  HomeSnapshot._();

  static final List<Ad> ads = [];
  static final List<HomeBanner> banners = [];

  static List<String> get imageUrls {
    final urls = <String>[];
    for (final banner in banners) {
      if (banner.imageUrl.isNotEmpty) urls.add(banner.imageUrl);
    }
    for (final ad in ads) {
      final url = ad.imageUrl;
      if (url != null) urls.add(url);
    }
    return urls;
  }

  static Future<void> restore() async {
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) return;
      ads
        ..clear()
        ..addAll(_ads(decoded['ads']));
      banners
        ..clear()
        ..addAll(_banners(decoded['banners']));
    } catch (_) {}
  }

  static int debugWrites = 0;

  static Future<void> rememberAds(List<Ad> next) async {
    final visible = next.take(6).toList();
    if (_sameAds(ads, visible)) return;
    try {
      await _write(visible, banners);
    } catch (_) {
      return;
    }
    await _dropRemoved(ads, visible);
    ads
      ..clear()
      ..addAll(visible);
  }

  static Future<void> rememberBanners(List<HomeBanner> next) async {
    final visible = next
        .where((banner) => banner.imageUrl.isNotEmpty)
        .take(3)
        .toList();
    try {
      await _write(ads, visible);
    } catch (_) {
      return;
    }
    final previous = banners.map((banner) => banner.imageUrl).toSet();
    final kept = visible.map((banner) => banner.imageUrl).toSet();
    for (final url in previous.difference(kept)) {
      await PublicImageStore.forget(url);
    }
    banners
      ..clear()
      ..addAll(visible);
  }

  static Future<void> _dropRemoved(List<Ad> previous, List<Ad> next) async {
    final kept = next.map((ad) => ad.imageUrl).whereType<String>().toSet();
    for (final ad in previous) {
      final url = ad.imageUrl;
      if (url != null && !kept.contains(url)) {
        await PublicImageStore.forget(url);
      }
    }
  }

  static Future<void> _write(
    List<Ad> nextAds,
    List<HomeBanner> nextBanners,
  ) async {
    final file = await _file();
    final payload = {
      'ads': [
        for (final ad in nextAds)
          {
            'id': ad.id,
            'title': ad.title,
            'price': ad.price,
            'currency': ad.currency,
            'cityEn': ad.cityEn,
            'cityAr': ad.cityAr,
            'category': ad.category.slug,
            'createdAt': ad.createdAt.toIso8601String(),
            'imageUrl': ad.imageUrl,
            'pinned': ad.pinned,
            'sellerVerified': ad.sellerVerified,
            'companyVerified': ad.companyVerified,
            'ownerId': ad.ownerId,
            'companyId': ad.companyId,
            'sellerName': ad.sellerName,
          },
      ],
      'banners': [
        for (final banner in nextBanners)
          {
            'id': banner.id,
            'imageUrl': banner.imageUrl,
            'linkType': banner.linkType,
            'linkValue': banner.linkValue,
            'title': banner.title,
            'intervalSeconds': banner.intervalSeconds,
          },
      ],
    };
    debugWrites += 1;
    await file.writeAsString(jsonEncode(payload), flush: true);
  }

  static bool _sameAds(List<Ad> current, List<Ad> next) {
    if (current.length != next.length) return false;
    for (var index = 0; index < current.length; index++) {
      if (current[index].id != next[index].id) return false;
      if (current[index].imageUrl != next[index].imageUrl) return false;
    }
    return true;
  }

  static Future<File> _file() async {
    final dir = await PublicImageStore.directory();
    return File('${dir.path}/home-snapshot.json');
  }

  static List<Ad> _ads(Object? raw) {
    if (raw is! List) return const [];
    final ads = <Ad>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id'];
      final title = item['title'];
      if (id is! String || title is! String) continue;
      final price = item['price'];
      final created = DateTime.tryParse('${item['createdAt'] ?? ''}');
      final image = item['imageUrl'];
      ads.add(
        Ad(
          id: id,
          title: title,
          price: price is num ? price.toDouble() : 0,
          currency: item['currency'] is String
              ? item['currency'] as String
              : '',
          cityEn: item['cityEn'] is String ? item['cityEn'] as String : '',
          cityAr: item['cityAr'] is String ? item['cityAr'] as String : '',
          category:
              AdCategory.fromSlug(
                item['category'] is String ? item['category'] as String : '',
              ) ??
              AdCategory.miscellaneous,
          createdAt: created ?? DateTime.now(),
          imageUrls: image is String && image.isNotEmpty ? [image] : const [],
          pinned: item['pinned'] == true,
          sellerVerified: item['sellerVerified'] == true,
          companyVerified: item['companyVerified'] == true,
          ownerId: item['ownerId'] is String ? item['ownerId'] as String : null,
          companyId: item['companyId'] is String
              ? item['companyId'] as String
              : null,
          sellerName: item['sellerName'] is String
              ? item['sellerName'] as String
              : '',
        ),
      );
    }
    return ads;
  }

  static List<HomeBanner> _banners(Object? raw) {
    if (raw is! List) return const [];
    final banners = <HomeBanner>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['id'];
      final image = item['imageUrl'];
      final link = item['linkType'];
      if (id is! String || image is! String || link is! String) continue;
      final seconds = item['intervalSeconds'];
      banners.add(
        HomeBanner(
          id: id,
          imageUrl: image,
          linkType: link,
          linkValue: item['linkValue'] is String
              ? item['linkValue'] as String
              : null,
          title: item['title'] is String ? item['title'] as String : '',
          intervalSeconds: seconds is int ? seconds : 6,
        ),
      );
    }
    return banners;
  }
}
