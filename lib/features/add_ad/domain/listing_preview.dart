import '../../ads/domain/listing_specs.dart';
import '../../listings/domain/listing_models.dart';

/// Local snapshot of a listing form. It is never written to Supabase.
class ListingPreviewData {
  const ListingPreviewData({
    this.title,
    this.amount,
    this.currency,
    this.onBid = false,
    this.category,
    this.subcategory,
    this.country,
    this.city,
    this.district,
    this.description,
    this.specs = const [],
    this.images = const [],
    this.plateCovered = false,
    this.video,
    this.contactPhone,
    this.inspectionName,
    this.pin,
    this.categoryEmoji = '🏷️',
  });

  final String? title;
  final String? amount;
  final String? currency;
  final bool onBid;
  final String? category;
  final String? subcategory;
  final String? country;
  final String? city;
  final String? district;
  final String? description;
  final List<ListingSpec> specs;
  final List<ListingImage> images;
  final bool plateCovered;
  final ListingVideo? video;
  final String? contactPhone;
  final String? inspectionName;
  final ListingPin? pin;
  final String categoryEmoji;
}

/// Drops blank text so the preview never shows an empty row.
String? previewText(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// Definitions understood by the published specification labels.
List<Map<String, Object>> previewAttributeDefinitions(
  List<ListingAttribute> attributes,
) {
  return [
    for (final attribute in attributes)
      {
        'key': attribute.key,
        'label_en': attribute.labelEn,
        'label_ar': attribute.labelAr,
        'options': [
          for (final option in attribute.options)
            {
              'value': option.value,
              'label_en': option.labelEn,
              'label_ar': option.labelAr,
            },
        ],
      },
  ];
}
