import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/format/english_digits.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/app_field.dart';
import '../../ads/presentation/listing_photo_viewer.dart';
import '../../ads/presentation/listing_watermark.dart';
import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import '../../categories/domain/category_groups.dart';
import '../../categories/domain/category_hub.dart';
import '../../categories/presentation/widgets/category_glyph.dart';
import '../../categories/presentation/filter_fields.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../listings/domain/image_only_listing.dart';
import '../../listings/domain/listing_failure.dart';
import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_media.dart';
import '../../listings/domain/listing_models.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/category_fields.dart';
import '../../listings/domain/vehicle_brand_origin.dart';
import '../../listings/domain/vehicle_fields.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../../chats/presentation/leave_draft_dialog.dart';
import '../../listings/presentation/job_language_field.dart';
import '../../listings/presentation/listing_phone_field.dart';
import '../../listings/presentation/plate_privacy_sheet.dart';
import '../../listings/presentation/manufacturer_origin_field.dart';
import '../../listings/presentation/mileage_field.dart';
import '../../listings/presentation/year_field.dart';
import '../data/device_image_picker.dart';
import 'form_scroll.dart';
import 'listing_map_section.dart';
import 'listing_messages.dart';
import 'required_fields.dart';
import 'video_duration.dart';
import 'video_limit_alert.dart';

class EditListingScreen extends StatefulWidget {
  const EditListingScreen({super.key, required this.id});

  final String id;

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _PhotoSlot {
  _PhotoSlot.existing(StoredListingImage image, {this.hasOriginal = false})
    : id = image.id,
      url = image.url,
      file = null,
      plateOriginal = null;

  _PhotoSlot.file(this.file, {this.plateOriginal})
    : id = null,
      url = null,
      hasOriginal = false;

  final String? id;
  final String? url;
  final bool hasOriginal;
  ListingImage? file;
  ListingImage? plateOriginal;
}

class _EditListingScreenState extends State<EditListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _offer = TextEditingController();
  var _onBid = false;
  var _priceOnRequest = false;
  final _phone = TextEditingController();
  final _picker = ImagePicker();
  final _photos = <_PhotoSlot>[];
  final _attributeControllers = <String, TextEditingController>{};
  final _selectValues = <String, String?>{};
  final _booleans = <String, bool>{};
  final _multi = <String, List<String>>{};
  var _vehicleStep = vehicleStepBasic;
  String? _condition;
  String? _manufacturerOrigin;
  ListingFieldIssue? _stepIssue;
  String? _inspectionName;
  ListingInspectionUpload? _inspection;
  var _removeInspection = false;

  EditableListing? _listing;
  List<ListingCity> _cities = const [];
  List<ListingAttribute> _attributes = const [];
  AdCategory? _category;
  String? _selectedSlug;
  String? _countryId;
  String? _cityId;
  String _dialCode = '+965';
  var _consent = false;
  ListingPin? _pin;
  ListingVideo? _newVideo;
  var _keepVideo = false;
  var _loading = true;
  var _started = false;
  var _saving = false;
  ListingFailure? _failure;
  ListingFieldIssue? _mediaIssue;
  List<String> _missingNames = const [];
  var _leaving = false;

  @override
  void initState() {
    super.initState();
    for (final controller in [_title, _description, _price, _offer]) {
      controller.addListener(_onDraft);
    }
  }

  void _onDraft() {
    if (mounted) setState(() {});
  }

  bool get _dirty {
    final listing = _listing;
    if (listing == null) return false;
    return _title.text.trim() != listing.title.trim() ||
        _description.text.trim() != listing.description.trim() ||
        _onBid != listing.onBid ||
        _offer.text.trim() != (listing.offerKwd?.toString() ?? '') ||
        _price.text.trim() != (listing.priceKwd?.toString() ?? '');
  }

  @override
  void dispose() {
    for (final controller in [_title, _description, _price, _offer]) {
      controller.removeListener(_onDraft);
    }
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _offer.dispose();
    _phone.dispose();
    for (final controller in _attributeControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final repository = AppScope.of(context).listingsRepository;
    try {
      final listing = await repository.fetchEditable(widget.id);
      final countryId = listing.countryId;
      final cities = countryId == null
          ? const <ListingCity>[]
          : await repository.fetchCities(countryId);
      final remote = await repository.fetchRequiredAttributes(
        listing.categorySlug,
      );
      final local = categoryAttributeCatalog(listing.categorySlug);
      final attributes = attributesForCategory(
        listing.categorySlug,
        local ??
            (_vehicleForm(listing.categorySlug, remote)
                ? mergeVehicleAttributes(remote)
                : remote),
      );
      if (!mounted) return;
      final phone = listing.contactPhone;
      final split = phone == null ? null : GccPhone.split(phone);
      _title.text = listing.title;
      _description.text = listing.description;
      _price.text = listing.onBid ? '' : (listing.priceKwd?.toString() ?? '');
      _offer.text = listing.offerKwd?.toString() ?? '';
      _onBid = listing.onBid;
      _priceOnRequest = !listing.onBid && listing.priceKwd == null;
      _phone.text = split?.national ?? '';
      setState(() {
        _listing = listing;
        _cities = cities;
        _attributes = attributes;
        _category = AdSubcategory.parentOf(listing.categorySlug);
        _selectedSlug = listing.categorySlug;
        _countryId = listing.countryId;
        _cityId = listing.cityId;
        _dialCode = split?.dial ?? '+965';
        _consent = phone != null;
        _pin = listing.latitude == null || listing.longitude == null
            ? null
            : ListingPin(
                latitude: listing.latitude!,
                longitude: listing.longitude!,
              );
        _photos
          ..clear()
          ..addAll(
            listing.images.map(
              (image) => _PhotoSlot.existing(
                image,
                hasOriginal: listing.plateOriginalMediaIds.contains(image.id),
              ),
            ),
          );
        _keepVideo = listing.video != null;
        _condition = listing.condition;
        _inspectionName = listing.inspectionName;
        _loading = false;
        _attributes = attributes;
        _replaceAttributes(attributes, listing.attributes);
        if (listing.categorySlug == jobSeekerSlug) {
          final years = listing.attributes['experience_years'];
          _selectValues['has_experience'] = years is num && years > 0
              ? 'yes'
              : 'no';
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failure = ListingFailure.from(error);
      });
    }
  }

  String _formSlug() {
    final selected = _selectedSlug;
    if (selected != null && selected.isNotEmpty) return selected;
    return _listing?.categorySlug ?? '';
  }

  bool _vehicleForm(String slug, List<ListingAttribute> attributes) {
    if (!isVehicleListingSlug(slug)) return false;
    if (isCarSaleSlug(slug) || slug == AdCategory.vehicles.slug) return true;
    return attributes.any((attribute) => attribute.key == 'make');
  }

  void _replaceAttributes(
    List<ListingAttribute> attributes,
    Map<String, Object> values,
  ) {
    final retiring = List<TextEditingController>.of(
      _attributeControllers.values,
    );
    _attributeControllers.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in retiring) {
        controller.dispose();
      }
    });
    _selectValues.clear();
    _booleans.clear();
    _multi.clear();
    for (final attribute in attributes) {
      final value = values[attribute.key];
      if (attribute.type == ListingAttributeType.multiSelect) {
        _multi[attribute.key] = value is List
            ? [for (final item in value) '$item']
            : <String>[];
      } else if (attribute.type == ListingAttributeType.boolean) {
        _booleans[attribute.key] = value == true;
      } else if (attribute.type == ListingAttributeType.select) {
        _selectValues[attribute.key] = value is String ? value : null;
      } else if (attribute.key == 'make') {
        final text = value == null ? '' : '$value'.trim();
        final choices = _makeChoices();
        if (choices.any((choice) => choice.value == text)) {
          _selectValues['make'] = text;
        } else if (text.isNotEmpty) {
          _selectValues['make'] = attributeOtherValue;
          _attributeControllers['other:make'] = TextEditingController(
            text: text,
          );
        }
      } else {
        final text =
            attribute.key == 'nationality' ||
                attribute.key == 'nationality_choice'
            ? nationalityFieldText(value)
            : value == null
            ? ''
            : '$value';
        _attributeControllers[attribute.key] = TextEditingController(
          text: attribute.key == 'mileage_km'
              ? formatGroupedInteger(text)
              : text.trim(),
        );
      }
    }
    final slug = _formSlug();
    for (var pass = 0; pass < 2; pass++) {
      final parent =
          _selectValues['make'] ??
          _selectValues['manufacturer'] ??
          _selectValues['brand'] ??
          _selectValues['species'];
      for (final attribute in attributes) {
        if (attribute.type != ListingAttributeType.text ||
            attribute.key == 'make') {
          continue;
        }
        final text = _attributeControllers[attribute.key]?.text.trim() ?? '';
        if (text.isEmpty) continue;
        final choices = attributeChoices(
          categorySlug: slug,
          key: attribute.key,
          make: parent,
        );
        if (choices.any((choice) => choice.value == text)) {
          _selectValues[attribute.key] = text;
        }
      }
    }
    final entered = values['mileage_value'];
    if (entered != null) {
      _attributeControllers['mileage_km']?.text = '$entered';
    }
    final unit = values['mileage_unit'];
    if (unit == 'km' || unit == 'mi') {
      _selectValues['mileage_unit'] = '$unit';
    }
    final brand = _selectedBrand();
    _manufacturerOrigin = restoredManufacturerOrigin(
      carSale: isCarSaleSlug(_listing?.categorySlug),
      saved: values[manufacturerOriginKey],
      brand: brand,
    );
  }

  Future<void> _addPhotos(Future<List<XFile>> Function() pick) async {
    if (_saving) return;
    final room = ListingImage.maxCount - _photos.length;
    if (room <= 0) {
      setState(() => _mediaIssue = ListingFieldIssue.tooManyPhotos);
      return;
    }
    try {
      final files = await pick();
      if (!mounted || files.isEmpty) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      final overflow = files.length > room;
      final slots = <_PhotoSlot>[];
      for (final file in files.take(room)) {
        final Uint8List bytes;
        try {
          bytes = await file.readAsBytes();
        } catch (error) {
          if (!mounted) return;
          setState(
            () => _mediaIssue =
                mediaSelectionIssue(error) ??
                ListingFieldIssue.imageUnavailable,
          );
          return;
        }
        final prepared = await prepareListingImage(
          bytes,
          name: file.name,
          reported: file.mimeType,
        );
        if (!mounted) return;
        if (prepared.issue != null || prepared.image == null) {
          setState(
            () => _mediaIssue = prepared.issue ?? ListingFieldIssue.imageType,
          );
          return;
        }
        final slug = _formSlug();
        var image = prepared.image!;
        ListingImage? original;
        if (asksForPlatePrivacy(slug)) {
          final choice = await showPlatePrivacySheet(context, image: image);
          if (!mounted) return;
          if (choice == null) continue;
          if (choice.hidden) original = image;
          image = choice.image;
        }
        slots.add(_PhotoSlot.file(image, plateOriginal: original));
      }
      setState(() {
        _photos.addAll(slots);
        _mediaIssue = overflow ? ListingFieldIssue.tooManyPhotos : null;
      });
    } catch (error) {
      final issue = mediaSelectionIssue(error);
      if (issue != null && mounted) setState(() => _mediaIssue = issue);
    }
  }

  Future<void> _revealStoredPlate() async {
    final index = _photos.indexWhere(
      (photo) => photo.hasOriginal && photo.id != null,
    );
    if (index < 0 || _saving) return;
    final photo = _photos[index];
    final bytes = await AppScope.of(
      context,
    ).listingsRepository.plateOriginal(photo.id!);
    if (!mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.plateOriginalMissing)),
      );
      return;
    }
    final png = bytes.length > 3 && bytes[0] == 0x89;
    final image = ListingImage(
      bytes: bytes,
      mimeType: png ? 'image/png' : 'image/jpeg',
    );
    setState(() {
      _photos[index] = _PhotoSlot.file(image, plateOriginal: image);
      _failure = null;
    });
  }

  Future<void> _pickVideo() async {
    if (_saving) return;
    try {
      final file = await pickListingVideo(
        picker: _picker,
        source: ImageSource.gallery,
      );
      if (file == null || !mounted) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (error) {
        final issue = mediaSelectionIssue(error, video: true);
        if (issue != null && mounted) setState(() => _mediaIssue = issue);
        return;
      }
      final mime = videoMime(bytes, name: file.name);
      if (mime == null) {
        if (!mounted) return;
        setState(() => _mediaIssue = ListingFieldIssue.videoType);
        return;
      }
      final duration = await videoDurationSeconds(file.path);
      if (!mounted) return;
      if (duration == null) {
        setState(() => _mediaIssue = ListingFieldIssue.videoUnavailable);
        return;
      }
      final issue = ListingInput.videoIssue(
        byteLength: bytes.length,
        mimeType: mime,
        durationSeconds: duration,
      );
      setState(() {
        if (issue != null) {
          _mediaIssue = issue;
        } else {
          _newVideo = ListingVideo(
            bytes: bytes,
            mimeType: mime,
            durationSeconds: duration,
          );
          _keepVideo = false;
          _mediaIssue = null;
        }
      });
      if (issue == ListingFieldIssue.videoTooLong && mounted) {
        await showVideoTooLongAlert(context);
      }
    } catch (error) {
      final issue = mediaSelectionIssue(error, video: true);
      if (issue != null && mounted) setState(() => _mediaIssue = issue);
    }
  }

  void _continueVehicle() {
    final valid = _formKey.currentState?.validate() ?? false;
    final issue = _vehicleIssue();
    if (!valid || issue != null) {
      setState(() {
        _stepIssue = issue;
        if (issue != null &&
            (issue == ListingFieldIssue.imageRequired ||
                issue == ListingFieldIssue.imageType ||
                issue == ListingFieldIssue.imageTooLarge ||
                issue == ListingFieldIssue.tooManyPhotos ||
                issue == ListingFieldIssue.videoTooLarge ||
                issue == ListingFieldIssue.videoType ||
                issue == ListingFieldIssue.videoTooLong ||
                issue == ListingFieldIssue.videoUnavailable)) {
          _mediaIssue = issue;
        }
      });
      final form = _formKey.currentState;
      if (form != null) revealFirstInvalidField(form);
      return;
    }
    setState(() {
      _stepIssue = null;
      _mediaIssue = null;
      _vehicleStep = vehicleStepAdvanced;
    });
  }

  ListingFieldIssue? _vehicleIssue() {
    final video = _newVideo;
    final brand = _selectedBrand();
    final step = validateVehicleStepOne(
      hasCategory:
          _category != null || (_listing?.categorySlug.isNotEmpty ?? false),
      brand: brand,
      model: _textFor('model'),
      year: digitsOnly(_attributeControllers['year']?.text ?? ''),
      price: _price.text,
      title: _title.text,
      description: _description.text,
      hasCountry: _countryId != null,
      hasCity: _cityId != null,
      phoneValid:
          GccPhone.phoneFormIssue(
            dialCode: _dialCode,
            national: _phone.text,
            consent: _consent,
          ) !=
          ListingFieldIssue.phoneInvalid,
      consent:
          GccPhone.phoneFormIssue(
            dialCode: _dialCode,
            national: _phone.text,
            consent: _consent,
          ) !=
          ListingFieldIssue.phoneConsent,
      photoCount: _photos.length,
      videoIssue: video == null
          ? null
          : ListingInput.videoIssue(
              byteLength: video.bytes.length,
              mimeType: video.mimeType,
              durationSeconds: video.durationSeconds,
            ),
    );
    if (step != null) return step;
    if (!isCarSaleSlug(_listing?.categorySlug)) return null;
    return manufacturerOriginIssue(brand: brand, origin: _manufacturerOrigin);
  }

  String _textFor(String key) {
    final selected = _selectValues[key];
    if (selected == attributeOtherValue) {
      return _attributeControllers['other:$key']?.text ?? '';
    }
    if (selected != null && selected.isNotEmpty) return selected;
    return _attributeControllers[key]?.text ?? '';
  }

  String _selectedBrand() {
    final selectedMake = _selectValues['make'];
    if (selectedMake == attributeOtherValue) {
      return _attributeControllers['other:make']?.text ?? '';
    }
    if (selectedMake != null && selectedMake.isNotEmpty) return selectedMake;
    return _attributeControllers['make']?.text ?? '';
  }

  void _applyOriginSuggestion() {
    _manufacturerOrigin = suggestedManufacturerOrigin(_selectedBrand());
  }

  Widget _originField() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.md),
        AppFieldCaption(
          label: l10n.vehicleManufacturerOrigin,
          requiredField: false,
        ),
        const SizedBox(height: AppSpacing.xs),
        ManufacturerOriginField(
          value: _manufacturerOrigin,
          brand: _selectedBrand(),
          onChanged: (selected) =>
              setState(() => _manufacturerOrigin = selected),
        ),
      ],
    );
  }

  Widget _conditionField() {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final values = ['new', 'used', 'scrap'];
    final stored = _condition;
    if (stored != null && stored.isNotEmpty && !values.contains(stored)) {
      values.insert(0, stored);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: DropdownButtonFormField<String>(
        key: const Key('vehicle-condition'),
        initialValue: values.contains(_condition) ? _condition : null,
        isExpanded: true,
        decoration: appFieldDecoration(
          context,
          labelText: l10n.vehicleCondition,
        ),
        items: [
          for (final value in values)
            DropdownMenuItem(
              value: value,
              child: Text(
                language == 'ar'
                    ? vehicleConditionLabels(value)?.$2 ?? value
                    : vehicleConditionLabels(value)?.$1 ?? value,
              ),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) => setState(() => _condition = value),
      ),
    );
  }

  Future<void> _makeAvailable() async {
    if (_saving) return;
    final repository = AppScope.of(context).listingsRepository;
    setState(() => _saving = true);
    try {
      await repository.markAvailable(widget.id);
      if (!mounted) return;
      AppScope.of(context).listingsRefresh.changed();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.markAvailableSuccess)),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = ListingFailure.from(error);
      });
    }
  }

  String? _optionalAttributeMessage(ListingAttribute attribute, String raw) {
    if (raw.trim().isEmpty) return null;
    final issue = ListingInput.attributeIssue(attribute, raw);
    return issue == null ? null : context.l10n.listingFieldMessage(issue);
  }

  List<String> _missingRequired(AppLocalizations l10n, String slug) {
    final names = <String>[];
    void add(String name) {
      if (!names.contains(name)) names.add(name);
    }

    final parent = _category;
    if (parent != null &&
        AdSubcategory.forParent(parent).isNotEmpty &&
        (_selectedSlug == null ||
            _selectedSlug == parent.slug ||
            directChildSlugs(_selectedSlug!).isNotEmpty)) {
      add(l10n.addAdFieldSubcategory);
    }
    if (_photos.isEmpty) add(l10n.editAdPhotos);
    return names;
  }

  Future<void> _applyCategory(AdCategory parent, String slug) async {
    if (_saving || (parent == _category && slug == _formSlug())) return;
    final listing = _listing;
    if (listing == null) return;
    final previous = <String, Object>{
      ...listing.attributes,
      for (final entry in _selectValues.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
      for (final entry in _attributeControllers.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: entry.value.text.trim(),
    };
    final repository = AppScope.of(context).listingsRepository;
    final remote = await repository.fetchRequiredAttributes(slug);
    if (!mounted) return;
    final local = categoryAttributeCatalog(slug);
    final loaded = attributesForCategory(
      slug,
      local ??
          (_vehicleForm(slug, remote)
              ? mergeVehicleAttributes(remote)
              : remote),
    );
    final kept = <String, Object>{
      for (final entry in previous.entries)
        if (loaded.any((attribute) => attribute.key == entry.key))
          entry.key: entry.value,
    };
    final dropped = previous.keys.where((key) => !kept.containsKey(key));
    if (dropped.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.discardAttributesTitle),
          content: Text(context.l10n.discardAttributesBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.browseCancel),
            ),
            TextButton(
              key: const Key('confirm-discard-attributes'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.discardAttributesConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      _category = parent;
      _selectedSlug = slug;
      _attributes = loaded;
      _replaceAttributes(loaded, kept);
    });
  }

  List<AdSubcategory> _editCategoryChoices(
    AdCategory parent,
    String? selected,
  ) {
    final choices = [
      for (final item in AdSubcategory.forParent(parent))
        if (directChildSlugs(item.slug).isEmpty) item,
    ];
    final current = AdSubcategory.values
        .where((item) => item.slug == selected)
        .firstOrNull;
    if (current != null &&
        current.parent == parent &&
        choices.every((item) => item.slug != current.slug)) {
      return [current, ...choices];
    }
    return choices;
  }

  String _editCategoryLabel(AdSubcategory item, String language) {
    final owner = nestedCategoryParent(item.slug);
    final transaction = AdSubcategory.values
        .where((candidate) => candidate.slug == owner)
        .firstOrNull;
    final name = item.labelFor(language);
    if (transaction == null) return name;
    return '${transaction.labelFor(language)} · $name';
  }

  Future<void> _save() async {
    if (_saving) return;
    final listing = _listing;
    if (listing == null) return;
    final slug = _formSlug();
    _missingNames = _missingRequired(context.l10n, slug);
    final vehicleEdit = _vehicleForm(_formSlug(), _attributes);
    if (vehicleEdit && _vehicleStep == vehicleStepAdvanced) {
      final issue = _vehicleIssue();
      if (issue != null) {
        setState(() {
          _stepIssue = issue;
          if (issue == ListingFieldIssue.imageRequired ||
              issue == ListingFieldIssue.videoTooLarge ||
              issue == ListingFieldIssue.videoType ||
              issue == ListingFieldIssue.videoTooLong ||
              issue == ListingFieldIssue.videoUnavailable) {
            _mediaIssue = issue;
          }
        });
        return;
      }
    }
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || _missingNames.isNotEmpty) {
      final form = _formKey.currentState;
      if (form != null) revealFirstInvalidField(form);
      setState(() {});
      return;
    }
    final phoneIssue = GccPhone.phoneFormIssue(
      dialCode: _dialCode,
      national: _phone.text,
      consent: _consent,
    );
    if (phoneIssue != null) {
      final form = _formKey.currentState;
      if (form != null) {
        form.validate();
        revealFirstInvalidField(form);
      }
      setState(() {});
      return;
    }
    final phone = GccPhone.listingContactPhone(
      dialCode: _dialCode,
      national: _phone.text,
      consent: _consent,
    );
    num? price;
    num? offer;
    if (_priceOnRequest) {
      price = null;
    } else if (_onBid && !isJobListingSlug(slug)) {
      if (_offer.text.trim().isNotEmpty) {
        final issue = ListingInput.priceIssue(_offer.text);
        if (issue != null) {
          setState(
            () => _failure = const ListingFailure(
              ListingFailureKind.missingAttribute,
            ),
          );
          return;
        }
        offer = ListingInput.parsePrice(_offer.text);
      }
      price = null;
    } else if (_price.text.trim().isEmpty) {
      price = null;
    } else {
      final issue = ListingInput.priceIssue(_price.text);
      if (issue != null) {
        setState(
          () => _failure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
      price = ListingInput.parsePrice(_price.text);
    }
    if (isJobListingSlug(slug)) {
      if (slug == jobSeekerSlug && _selectValues['has_experience'] == 'yes') {
        final rawYears =
            _attributeControllers['experience_years']?.text.trim() ?? '';
        final years = int.tryParse(rawYears);
        if (rawYears.isNotEmpty && (years == null || years < 1 || years > 60)) {
          setState(
            () => _failure = const ListingFailure(
              ListingFailureKind.missingAttribute,
            ),
          );
          return;
        }
      }
      final salaryIssue = jobSalaryIssue(
        salaryType: _selectValues['salary_type'],
        minimum: _attributeControllers['salary_min']?.text ?? '',
        maximum: _attributeControllers['salary_max']?.text ?? '',
      );
      if (salaryIssue != null) {
        setState(
          () => _failure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
    }
    final vehicle = vehicleEdit;
    final attributes = <String, Object>{};
    String? condition;
    if (vehicle) {
      final compiled = compileVehicleAttributes(
        textValues: {
          for (final entry in _attributeControllers.entries)
            entry.key: entry.key == 'mileage_km'
                ? digitsOnly(entry.value.text)
                : entry.value.text,
        },
        selectValues: _selectValues,
        flags: _booleans,
        multi: _multi,
        preserved: listing.attributes,
      );
      if (compiled.issue != null) {
        setState(
          () => _failure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
      attributes.addAll(compiled.attributes);
      if (isCarSaleSlug(slug)) {
        final origin = _manufacturerOrigin;
        if (origin != null) {
          attributes[manufacturerOriginKey] = origin;
        } else {
          attributes.remove(manufacturerOriginKey);
        }
      }
      condition = _condition;
    } else {
      for (final attribute in _attributes) {
        if (isVehicleListingSlug(slug) &&
            isHiddenVehicleAttribute(attribute.key)) {
          final existing = listing.attributes[attribute.key];
          if (existing != null) attributes[attribute.key] = existing;
          continue;
        }
        if (!categoryAttributeVisible(
          attribute.key,
          _selectValues,
          slug: _formSlug(),
        )) {
          continue;
        }
        if (attribute.key == 'salary_min' || attribute.key == 'salary_max') {
          continue;
        }
        if (attribute.key == 'nationality' ||
            attribute.key == 'nationality_choice') {
          final original = listing.attributes[attribute.key];
          final text = (_attributeControllers[attribute.key]?.text ?? '')
              .trim();
          if (original is List && text == nationalityFieldText(original)) {
            attributes[attribute.key] = original;
            continue;
          }
        }
        if (attribute.type == ListingAttributeType.multiSelect) {
          final selected = _multi[attribute.key] ?? const <String>[];
          if (selected.isNotEmpty) attributes[attribute.key] = selected;
          continue;
        }
        final raw = switch (attribute.type) {
          ListingAttributeType.boolean =>
            (_booleans[attribute.key] ?? false) ? 'true' : 'false',
          ListingAttributeType.select => _selectValues[attribute.key] ?? '',
          _ => _storedAttributeText(attribute),
        };
        if (raw.trim().isEmpty) continue;
        final value = ListingInput.encodeAttribute(attribute, raw);
        if (value == null) {
          setState(
            () => _failure = const ListingFailure(
              ListingFailureKind.missingAttribute,
            ),
          );
          return;
        }
        attributes[attribute.key] = value;
      }
      if (isJobListingSlug(slug)) {
        final salaryType = _selectValues['salary_type'] ?? '';
        if (salaryType.isNotEmpty) attributes['salary_type'] = salaryType;
        attributes.addAll(
          jobSalaryAttributes(
            salaryType: salaryType,
            minimum: _attributeControllers['salary_min']?.text ?? '',
            maximum: _attributeControllers['salary_max']?.text ?? '',
          ),
        );
        final stated = attributes['salary_min'];
        if (stated is num) price = stated;
      }
    }
    final sameCategory = (_formSlug()) == listing.categorySlug;
    final stored = <String, Object>{
      if (sameCategory)
        for (final entry in listing.attributes.entries)
          if (entry.key != 'nationality_privacy' &&
              !_attributes.any((attribute) => attribute.key == entry.key))
            entry.key: entry.value,
      ...attributes,
    };
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await AppScope.of(context).listingsRepository.save(
        ListingUpdate(
          id: listing.id,
          title: storedListingTitle(
            typed: _title.text,
            slug: slug,
            languageCode: Localizations.localeOf(context).languageCode,
          ),
          description: _description.text.trim(),
          priceKwd: price,
          onBid: _onBid && !_priceOnRequest && !isJobListingSlug(slug),
          offerKwd: offer,
          cityId: _cityId,
          contactPhone: phone,
          categorySlug: _formSlug(),
          countryId: listing.coreFieldsLocked ? listing.countryId : _countryId,
          attributes: publicListingAttributes(stored),
          condition: condition,
          inspection: _inspection,
          removeInspection: _removeInspection,
          latitude: _pin?.latitude,
          longitude: _pin?.longitude,
          photos: [
            for (final photo in _photos)
              if (photo.id != null)
                ListingPhotoChange.existing(photo.id!)
              else
                ListingPhotoChange.file(photo.file!),
          ],
          plateOriginals: [for (final photo in _photos) photo.plateOriginal],
          video: _newVideo != null
              ? ListingVideoChange.set(_newVideo!)
              : _keepVideo
              ? const ListingVideoChange.keep()
              : const ListingVideoChange.delete(),
        ),
      );
      if (!mounted) return;
      AppScope.of(context).listingsRefresh.changed();
      final messenger = ScaffoldMessenger.of(context);
      final saved = context.l10n.myAdsSaved;
      messenger.showSnackBar(SnackBar(content: Text(saved)));
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failure = ListingFailure.from(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final listing = _listing;
    final onVehicleDetails =
        _listing != null &&
        _vehicleForm(_formSlug(), _attributes) &&
        _vehicleStep == vehicleStepAdvanced;
    return PopScope(
      canPop: !_dirty && !onVehicleDetails,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _leaving) return;
        if (onVehicleDetails) {
          setState(() {
            _vehicleStep = vehicleStepBasic;
            _stepIssue = null;
          });
          return;
        }
        _leaving = true;
        final leave = await confirmLeaveDraft(context);
        _leaving = false;
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: AppBackButton(
            onPressed: onVehicleDetails
                ? () => setState(() {
                    _vehicleStep = vehicleStepBasic;
                    _stepIssue = null;
                  })
                : null,
          ),
          title: Text(l10n.editAdTitle),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator.adaptive())
            : listing == null
            ? Center(child: Text(l10n.listingNotFoundMessage))
            : SafeArea(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: context.contentPadding.copyWith(
                    top: AppSpacing.lg,
                    bottom: AppSpacing.xxxl,
                  ),
                  child: MaxWidthBox(
                    maxWidth: 640,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_vehicleForm(_formSlug(), _attributes))
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: Text(
                                l10n.vehicleStepProgress(_vehicleStep),
                                key: const Key('vehicle-step-label'),
                              ),
                            ),
                          if (_missingNames.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: MissingFieldsNotice(names: _missingNames),
                            ),
                          if (_stepIssue != null)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: Text(
                                l10n.listingFieldMessage(_stepIssue!),
                                key: const Key('vehicle-step-issue'),
                              ),
                            ),
                          if (!_vehicleForm(_formSlug(), _attributes) ||
                              _vehicleStep == vehicleStepBasic) ...[
                            TextFormField(
                              controller: _title,
                              enabled: !_saving,
                              decoration: appFieldDecoration(
                                context,
                                labelText: l10n.addAdFieldTitle,
                                helperText: l10n.fieldOptional,
                              ),
                              validator: (value) {
                                final text = (value ?? '').trim();
                                if (text.isEmpty) return null;
                                final issue = ListingInput.titleIssue(text);
                                return issue == null
                                    ? null
                                    : l10n.listingFieldMessage(issue);
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _description,
                              enabled: !_saving,
                              minLines: 4,
                              maxLines: 8,
                              decoration: appFieldDecoration(
                                context,
                                labelText: l10n.addAdFieldDescription,
                              ),
                              validator: (value) {
                                final issue = ListingInput.descriptionIssue(
                                  value ?? '',
                                );
                                return issue == null
                                    ? null
                                    : l10n.listingFieldMessage(issue);
                              },
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (_vehicleForm(_formSlug(), _attributes))
                              _conditionField(),
                            if (!isJobListingSlug(_formSlug()))
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<bool>(
                                    segments: [
                                      ButtonSegment(
                                        value: false,
                                        label: Text(l10n.listingPriceNormal),
                                      ),
                                      ButtonSegment(
                                        value: true,
                                        label: Text(l10n.listingOnBid),
                                      ),
                                    ],
                                    selected: {_onBid},
                                    onSelectionChanged: _saving
                                        ? null
                                        : (value) => setState(() {
                                            _onBid = value.first;
                                            if (_onBid) _priceOnRequest = false;
                                          }),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                              ),
                            if (!isJobListingSlug(_formSlug()) && _onBid)
                              TextFormField(
                                controller: _offer,
                                enabled: !_saving,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: const [
                                  EnglishDigitFormatter(),
                                ],
                                decoration: appFieldDecoration(
                                  context,
                                  labelText: l10n.listingCurrentOfferField,
                                ),
                                validator: (value) {
                                  final text = value ?? '';
                                  if (text.trim().isEmpty) return null;
                                  final issue = ListingInput.priceIssue(text);
                                  return issue == null
                                      ? null
                                      : l10n.listingFieldMessage(issue);
                                },
                              )
                            else if (!isJobListingSlug(_formSlug())) ...[
                              TextFormField(
                                controller: _price,
                                enabled: !_saving && !_priceOnRequest,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: const [
                                  EnglishDigitFormatter(),
                                ],
                                decoration: appFieldDecoration(
                                  context,
                                  labelText: l10n.addAdFieldPrice,
                                ),
                                onChanged: (value) {
                                  if (value.trim().isNotEmpty &&
                                      _priceOnRequest) {
                                    setState(() => _priceOnRequest = false);
                                  }
                                },
                                validator: (value) {
                                  if (_priceOnRequest) return null;
                                  final text = value ?? '';
                                  if (text.trim().isEmpty) return null;
                                  final issue = ListingInput.priceIssue(text);
                                  return issue == null
                                      ? null
                                      : l10n.listingFieldMessage(issue);
                                },
                              ),
                              CheckboxListTile(
                                key: const Key('price-on-request'),
                                value: _priceOnRequest,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                dense: true,
                                title: Text(l10n.listingPriceOnRequest),
                                onChanged: _saving
                                    ? null
                                    : (value) => setState(() {
                                        _priceOnRequest = value ?? false;
                                        if (_priceOnRequest) _price.clear();
                                      }),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<AdCategory>(
                              key: ValueKey('edit-category-${_category?.slug}'),
                              initialValue: _category,
                              isExpanded: true,
                              decoration: appFieldDecoration(
                                context,
                                labelText: l10n.addAdSelectCategory,
                                helperText: l10n.fieldRequired,
                              ),
                              items: [
                                for (final category in AdCategory.classified)
                                  DropdownMenuItem(
                                    value: category,
                                    child: Row(
                                      children: [
                                        CategoryGlyph(
                                          category: category,
                                          size: 20,
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Text(
                                            category.label(l10n),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      final current = _formSlug();
                                      final next =
                                          AdSubcategory.parentOf(current) ==
                                              value
                                          ? current
                                          : value.slug;
                                      _applyCategory(value, next);
                                    },
                            ),
                            if (_category != null &&
                                AdSubcategory.forParent(
                                  _category!,
                                ).isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              DropdownButtonFormField<String>(
                                key: ValueKey(
                                  'edit-subcategory-${_category!.slug}-$_selectedSlug',
                                ),
                                initialValue: _editCategoryChoices(
                                  _category!,
                                  _selectedSlug,
                                ).any((item) => item.slug == _selectedSlug)
                                    ? _selectedSlug
                                    : null,
                                isExpanded: true,
                                decoration: appFieldDecoration(
                                  context,
                                  labelText: l10n.addAdSelectCategory,
                                ),
                                items: [
                                  for (final item in _editCategoryChoices(
                                    _category!,
                                    _selectedSlug,
                                  ))
                                    DropdownMenuItem(
                                      value: item.slug,
                                      child: Text(
                                        _editCategoryLabel(
                                          item,
                                          Localizations.localeOf(
                                            context,
                                          ).languageCode,
                                        ),
                                      ),
                                    ),
                                ],
                                onChanged: _saving
                                    ? null
                                    : (value) {
                                        if (value == null ||
                                            _category == null) {
                                          return;
                                        }
                                        _applyCategory(_category!, value);
                                      },
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<String>(
                              initialValue:
                                  _cities.any((city) => city.id == _cityId)
                                  ? _cityId
                                  : null,
                              isExpanded: true,
                              decoration: appFieldDecoration(
                                context,
                                labelText: l10n.addAdFieldLocation,
                                helperText: l10n.fieldOptional,
                              ),
                              items: [
                                for (final city in _cities)
                                  DropdownMenuItem(
                                    value: city.id,
                                    child: Text(
                                      city.labelFor(
                                        Localizations.localeOf(
                                          context,
                                        ).languageCode,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) => setState(() => _cityId = value),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ListingMapSection(
                              pin: _pin,
                              interactive: !_saving,
                              onChanged: (pin) => setState(() => _pin = pin),
                              onClear: () => setState(() => _pin = null),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            ListingPhoneField(
                              dialCode: _dialCode,
                              national: _phone,
                              consent: _consent,
                              enabled: !_saving,
                              onConsent: (value) =>
                                  setState(() => _consent = value),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              l10n.editAdPhotos,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            SizedBox(
                              height: 132,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _photos.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: AppSpacing.sm),
                                itemBuilder: (context, index) {
                                  final photo = _photos[index];
                                  return _PhotoPreview(
                                    photo: photo,
                                    onRemove: _saving
                                        ? null
                                        : () => setState(
                                            () => _photos.removeAt(index),
                                          ),
                                    onBack: index == 0 || _saving
                                        ? null
                                        : () => _move(index, -1),
                                    onForward:
                                        index == _photos.length - 1 || _saving
                                        ? null
                                        : () => _move(index, 1),
                                  );
                                },
                              ),
                            ),
                            if (_photos.any((photo) => photo.hasOriginal))
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  key: const Key('show-stored-plate'),
                                  onPressed: _saving
                                      ? null
                                      : _revealStoredPlate,
                                  child: Text(l10n.plateOriginalShow),
                                ),
                              ),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                TextButton(
                                  onPressed:
                                      _saving ||
                                          _photos.length >=
                                              ListingImage.maxCount
                                      ? null
                                      : () => _addPhotos(
                                          () => pickListingGallery(
                                            picker: _picker,
                                            limit:
                                                ListingImage.maxCount -
                                                _photos.length,
                                          ),
                                        ),
                                  child: Text(l10n.editAdAddPhoto),
                                ),
                                TextButton(
                                  onPressed:
                                      _saving ||
                                          _photos.length >=
                                              ListingImage.maxCount
                                      ? null
                                      : () => _addPhotos(() async {
                                          final file = await pickListingCamera(
                                            picker: _picker,
                                          );
                                          return file == null ? [] : [file];
                                        }),
                                  child: Text(l10n.addAdTakePhoto),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              l10n.editAdVideo,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (_newVideo != null || _keepVideo)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(() {
                                          _newVideo = null;
                                          _keepVideo = false;
                                        }),
                                  child: Text(l10n.editAdRemove),
                                ),
                              ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: _saving ? null : _pickVideo,
                                child: Text(l10n.editAdAddVideo),
                              ),
                            ),
                          ],
                          ..._editAttributeWidgets(listing),
                          if (_mediaIssue != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              l10n.listingFieldMessage(_mediaIssue!),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          if (_failure != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              l10n.listingFailureMessage(_failure!),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          if ((_vehicleForm(_formSlug(), _attributes)) &&
                              _vehicleStep == vehicleStepAdvanced) ...[
                            const SizedBox(height: AppSpacing.md),
                            Text(l10n.vehicleInspection),
                            Text(l10n.vehicleInspectionHint),
                            if ((_inspectionName != null &&
                                    !_removeInspection) ||
                                _inspection != null)
                              Text(
                                l10n.vehicleInspectionReady,
                                key: const Key('vehicle-inspection-ready'),
                              ),
                            TextButton(
                              key: const Key('vehicle-inspection'),
                              onPressed: _saving ? null : _pickInspection,
                              child: Text(l10n.vehicleInspection),
                            ),
                            if (_inspectionName != null || _inspection != null)
                              TextButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _inspection = null;
                                        _inspectionName = null;
                                        _removeInspection = true;
                                      }),
                                child: Text(l10n.vehicleInspectionRemove),
                              ),
                          ],
                          const SizedBox(height: AppSpacing.xl),
                          if ((_vehicleForm(_formSlug(), _attributes)) &&
                              _vehicleStep == vehicleStepBasic)
                            FilledButton(
                              key: const Key('vehicle-continue'),
                              onPressed: _saving ? null : _continueVehicle,
                              child: Text(l10n.vehicleStepContinue),
                            )
                          else ...[
                            if (_vehicleForm(_formSlug(), _attributes))
                              OutlinedButton(
                                key: const Key('vehicle-back'),
                                onPressed: _saving
                                    ? null
                                    : () => setState(
                                        () => _vehicleStep = vehicleStepBasic,
                                      ),
                                child: Text(l10n.vehicleStepBack),
                              ),
                            if (listing.status == 'sold')
                              OutlinedButton(
                                key: const Key('edit-mark-available'),
                                onPressed: _saving ? null : _makeAvailable,
                                child: Text(l10n.markAvailable),
                              ),
                            FilledButton(
                              key: const Key('edit-listing-save'),
                              onPressed: _saving ? null : _save,
                              child: Text(
                                _saving ? l10n.editAdSaving : l10n.editAdSave,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _editAttributeWidgets(EditableListing listing) {
    final widgets = <Widget>[];
    String? group;
    final vehicle = _vehicleForm(_formSlug(), _attributes);
    for (final attribute in _attributes) {
      if (!_showEditAttribute(listing, attribute)) continue;
      if (vehicle && _vehicleStep == vehicleStepAdvanced) {
        final next = vehicleSpecGroup(attribute.key);
        if (next != group && next != vehicleSpecOverview) {
          group = next;
          widgets.add(AppFormSection(title: _sectionTitle(next)));
        }
      }
      widgets.add(const SizedBox(height: AppSpacing.md));
      widgets.add(_attributeField(attribute));
      if (isCarSaleSlug(listing.categorySlug) &&
          attribute.key == 'make' &&
          _vehicleStep == vehicleStepBasic) {
        widgets.add(_originField());
      }
    }
    return widgets;
  }

  String _sectionTitle(String group) {
    final l10n = context.l10n;
    return switch (group) {
      vehicleSpecAppearance => l10n.vehicleSectionAppearance,
      vehicleSpecMechanical => l10n.vehicleSectionMechanical,
      vehicleSpecEquipment => l10n.vehicleSectionEquipment,
      _ => l10n.vehicleSectionSale,
    };
  }

  bool _showEditAttribute(EditableListing listing, ListingAttribute attribute) {
    final vehicle = _vehicleForm(_formSlug(), _attributes);
    if (!vehicle) {
      return categoryAttributeVisible(
        attribute.key,
        _selectValues,
        slug: _formSlug(),
      );
    }
    final basic = vehicleBasicKeys.contains(attribute.key);
    if (_vehicleStep == vehicleStepBasic) return basic;
    return !basic &&
        (attribute.key == 'fuel_type' ||
            !isHiddenVehicleAttribute(attribute.key));
  }

  Future<void> _pickInspection() async {
    const group = XTypeGroup(
      label: 'inspection',
      extensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      mimeTypes: ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'],
    );
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    final mime = normalizeInspectionMime(file.mimeType, file.name);
    final issue = mime == null
        ? ListingFieldIssue.imageType
        : inspectionIssue(
            InspectionFile(
              bytesLength: bytes.length,
              mimeType: mime,
              fileName: file.name,
            ),
          );
    if (!mounted) return;
    setState(() {
      if (issue != null || mime == null) {
        _mediaIssue = issue ?? ListingFieldIssue.imageType;
      } else {
        _inspection = ListingInspectionUpload(
          bytes: bytes,
          mimeType: mime,
          fileName: file.name,
        );
        _removeInspection = false;
        _mediaIssue = null;
      }
    });
  }

  void _move(int index, int delta) {
    final next = index + delta;
    if (next < 0 || next >= _photos.length) return;
    setState(() {
      final photo = _photos.removeAt(index);
      _photos.insert(next, photo);
    });
  }

  String _storedAttributeText(ListingAttribute attribute) {
    if (attribute.key == 'mileage_km') {
      return digitsOnly(_attributeControllers[attribute.key]?.text ?? '');
    }
    if (attribute.key == 'make' && _selectValues.containsKey('make')) {
      return _selectValues['make'] == attributeOtherValue
          ? _attributeControllers['other:make']?.text ?? ''
          : _selectValues['make'] ?? '';
    }
    if (_selectValues.containsKey(attribute.key)) {
      final selected = _selectValues[attribute.key];
      if (selected == attributeOtherValue) {
        return _attributeControllers['other:${attribute.key}']?.text ?? '';
      }
      return selected ?? '';
    }
    return _attributeControllers[attribute.key]?.text ?? '';
  }

  List<AttributeChoice> _makeChoices() {
    return attributeChoices(categorySlug: _formSlug(), key: 'make', make: null);
  }

  Widget _attributeField(ListingAttribute attribute) {
    final l10n = context.l10n;
    final label = showsVehicleModelLabel(_listing?.categorySlug, attribute.key)
        ? l10n.vehicleModel
        : attribute.labelFor(Localizations.localeOf(context).languageCode);
    if (attribute.key == 'languages') {
      final selected = _multi[attribute.key] ?? const <String>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label),
          const SizedBox(height: AppSpacing.xs),
          JobLanguageField(
            stored: selected,
            enabled: !_saving,
            onChanged: (next) => setState(() => _multi[attribute.key] = next),
          ),
        ],
      );
    }
    if (attribute.type == ListingAttributeType.multiSelect) {
      final selected = _multi[attribute.key] ?? const <String>[];
      final language = Localizations.localeOf(context).languageCode;
      return Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final option in optionsWithSaved(attribute.options, selected))
            FilterChip(
              label: Text(option.labelFor(language)),
              selected: selected.contains(option.value),
              onSelected: _saving
                  ? null
                  : (value) => setState(() {
                      final next = [...selected];
                      if (value) {
                        next.add(option.value);
                      } else {
                        next.remove(option.value);
                      }
                      _multi[attribute.key] = next;
                    }),
            ),
        ],
      );
    }
    if (attribute.type == ListingAttributeType.boolean) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: _booleans[attribute.key] ?? false,
        onChanged: _saving
            ? null
            : (value) => setState(() => _booleans[attribute.key] = value),
      );
    }
    if (attribute.type == ListingAttributeType.select) {
      final selected = _selectValues[attribute.key];
      final current =
          attribute.options.any((option) => option.value == selected)
          ? selected
          : null;
      return DropdownButtonFormField<String>(
        initialValue: current,
        isExpanded: true,
        decoration: appFieldDecoration(
          context,
          labelText: label,
          helperText: l10n.fieldOptional,
        ),
        items: [
          for (final option in attribute.options)
            DropdownMenuItem(
              value: option.value,
              child: Text(
                option.labelFor(Localizations.localeOf(context).languageCode),
              ),
            ),
        ],
        onChanged: _saving
            ? null
            : (value) => setState(() => _selectValues[attribute.key] = value),
      );
    }
    if (attribute.key == 'make') {
      final choices = _makeChoices();
      if (choices.isNotEmpty) {
        final current =
            choices.any((choice) => choice.value == _selectValues['make'])
            ? _selectValues['make']
            : null;
        final other = current == attributeOtherValue;
        if (other) {
          _attributeControllers.putIfAbsent(
            'other:make',
            TextEditingController.new,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              key: const ValueKey('attribute-make'),
              initialValue: current,
              isExpanded: true,
              decoration: appFieldDecoration(
                context,
                labelText: label,
                helperText: l10n.fieldOptional,
              ),
              items: [
                for (final choice in choices)
                  DropdownMenuItem(
                    value: choice.value,
                    child: Text(
                      choice.labelFor(
                        Localizations.localeOf(context).languageCode,
                      ),
                    ),
                  ),
              ],
              validator: (value) => _optionalAttributeMessage(
                attribute,
                value == attributeOtherValue
                    ? _attributeControllers['other:make']?.text ?? ''
                    : value ?? '',
              ),
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      _selectValues['make'] = value;
                      if (value == attributeOtherValue) {
                        _attributeControllers.putIfAbsent(
                          'other:make',
                          TextEditingController.new,
                        );
                      }
                      _applyOriginSuggestion();
                    }),
            ),
            if (other) ...[
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                key: const ValueKey('attribute-make-other'),
                controller: _attributeControllers['other:make'],
                enabled: !_saving,
                onChanged: _saving
                    ? null
                    : (_) => setState(_applyOriginSuggestion),
                decoration: appFieldDecoration(
                  context,
                  labelText: l10n.attributeOther,
                ),
                validator: (value) =>
                    _optionalAttributeMessage(attribute, value ?? ''),
              ),
            ],
          ],
        );
      }
    }
    final controller = _attributeControllers[attribute.key];
    if (attribute.key == 'mileage_km' && controller != null) {
      return MileageField(
        controller: controller,
        enabled: !_saving,
        decoration: appFieldDecoration(
          context,
          labelText: label,
          helperText: l10n.fieldOptional,
        ),
        validator: (value) => _optionalAttributeMessage(
          attribute,
          digitsOnly(value ?? ''),
        ),
      );
    }
    if (attribute.key == 'year' && controller != null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: ManufacturingYearField(
          attribute: attribute,
          controller: controller,
          enabled: !_saving,
          decoration: appFieldDecoration(
            context,
            labelText: label,
            helperText: l10n.fieldOptional,
          ),
        ),
      );
    }
    final preset = attributeChoices(
      categorySlug: _formSlug(),
      key: attribute.key,
      make: choiceParentOf((key) => _selectValues[key]),
    );
    if (attribute.type == ListingAttributeType.text &&
        attribute.key != 'make' &&
        preset.isNotEmpty) {
      final current =
          preset.any((choice) => choice.value == _selectValues[attribute.key])
          ? _selectValues[attribute.key]
          : null;
      final language = Localizations.localeOf(context).languageCode;
      void apply(String? value) {
        setState(() {
          _selectValues[attribute.key] = value;
          if (attribute.key == 'manufacturer' ||
              attribute.key == 'brand' ||
              attribute.key == 'platform') {
            final childKey = attribute.key == 'platform' ? 'edition' : 'model';
            final model = _selectValues[childKey];
            final models = attributeChoices(
              categorySlug: _formSlug(),
              key: childKey,
              make: value,
            );
            if (model != null &&
                !models.any((choice) => choice.value == model)) {
              _selectValues.remove(childKey);
            }
          }
          if (attribute.key == 'species') {
            final breed = _selectValues['breed'];
            final breeds = attributeChoices(
              categorySlug: _formSlug(),
              key: 'breed',
              make: value,
            );
            if (breed != null &&
                !breeds.any((choice) => choice.value == breed)) {
              _selectValues.remove('breed');
            }
          }
        });
      }

      final decoration = appFieldDecoration(
        context,
        labelText: label,
        helperText: l10n.fieldOptional,
      );
      if (preset.length > 8) {
        return SearchableChoiceFormField(
          key: ValueKey(
            'attribute-${attribute.key}-${choiceParentOf((key) => _selectValues[key])}',
          ),
          choices: preset,
          languageCode: language,
          value: current,
          enabled: !_saving,
          decoration: decoration,
          onChanged: apply,
        );
      }
      return DropdownButtonFormField<String>(
        key: ValueKey(
          'attribute-${attribute.key}-${choiceParentOf((key) => _selectValues[key])}',
        ),
        initialValue: current,
        isExpanded: true,
        decoration: decoration,
        items: [
          for (final choice in preset)
            DropdownMenuItem(
              value: choice.value,
              child: Text(choice.labelFor(language)),
            ),
        ],
        onChanged: _saving ? null : apply,
      );
    }
    return TextFormField(
      key: ValueKey('attribute-${attribute.key}'),
      controller: controller,
      enabled: !_saving,
      decoration: appFieldDecoration(
        context,
        labelText: label,
        helperText: l10n.fieldOptional,
      ),
      validator: (value) =>
          _optionalAttributeMessage(attribute, value ?? ''),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({
    required this.photo,
    required this.onRemove,
    required this.onBack,
    required this.onForward,
  });

  final _PhotoSlot photo;
  final VoidCallback? onRemove;
  final VoidCallback? onBack;
  final VoidCallback? onForward;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final file = photo.file;
    final url = photo.url;
    return SizedBox(
      width: 148,
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: AppRadii.mdAll,
              child: file != null
                  ? ListingWatermarkedPhoto(
                      child: Image.memory(
                        file.bytes,
                        fit: BoxFit.cover,
                        width: 148,
                        cacheWidth: listingCacheWidth(context, 148),
                        errorBuilder: (context, error, stackTrace) =>
                            const ColoredBox(color: Colors.black12),
                      ),
                    )
                  : url == null
                  ? const SizedBox.shrink()
                  : NetworkListingImage(
                      url: url,
                      cacheWidth: listingCacheWidth(context, 148),
                      fallback: const ColoredBox(color: Colors.black12),
                    ),
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: l10n.editAdMoveBack,
                onPressed: onBack,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              IconButton(
                tooltip: l10n.editAdRemove,
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded),
              ),
              IconButton(
                tooltip: l10n.editAdMoveForward,
                onPressed: onForward,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
