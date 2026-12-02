import 'package:file_selector/file_selector.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/format/english_digits.dart';
import '../../../core/format/kwd_amount.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/keyboard_dismiss.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../car_businesses/domain/car_business.dart';
import '../../../shared/widgets/app_field.dart';
import '../../../shared/widgets/fade_slide_in.dart';
import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import '../../listings/domain/attribute_choices.dart';
import '../../categories/domain/category_hub.dart';
import '../../categories/presentation/category_hub_screen.dart';
import '../../categories/presentation/filter_fields.dart';
import '../../categories/presentation/widgets/category_glyph.dart';
import '../../categories/presentation/widgets/category_tile.dart';
import '../../listings/data/listings_repository.dart';
import '../../listings/data/pin_purchase.dart';
import '../../listings/domain/pin_offer.dart';
import '../../listings/presentation/pin_offer_screen.dart';
import '../../listings/domain/listing_failure.dart';
import '../../listings/domain/image_only_listing.dart';
import '../../listings/domain/listing_input.dart';
import '../../ads/presentation/listing_watermark.dart';
import '../../listings/domain/listing_media.dart';
import '../../listings/domain/listing_models.dart';
import '../../listings/domain/vehicle_brand_origin.dart';
import '../../listings/domain/vehicle_fields.dart';
import '../../ads/domain/listing_specs.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/category_fields.dart';
import '../../listings/domain/vehicle_listing.dart';
import '../../listings/presentation/mileage_field.dart';
import '../../account/presentation/service_price_notice.dart';
import '../../listings/presentation/job_language_field.dart';
import '../../listings/presentation/listing_phone_field.dart';
import '../../listings/presentation/plate_privacy_sheet.dart';
import '../../listings/presentation/year_field.dart';
import '../data/device_image_picker.dart';
import '../domain/listing_preview.dart';
import 'form_scroll.dart';
import 'listing_preview_screen.dart';
import 'listing_map_section.dart';
import 'listing_messages.dart';
import 'required_fields.dart';
import 'video_duration.dart';
import 'video_limit_alert.dart';

/// Ad composer for a signed-in, unrestricted account.
///
/// Guests never reach this widget. Publishing still checks the Supabase
/// session, and a failed write never reports that the ad is live.
class CreateAdForm extends StatefulWidget {
  const CreateAdForm({super.key, this.initialPhotos = const []});

  /// Photos already chosen. Tests use this so Continue can be checked without
  /// the device photo picker. Empty in the published form.
  final List<ListingImage> initialPhotos;

  @override
  State<CreateAdForm> createState() => _CreateAdFormState();
}

class _CreateAdFormState extends State<CreateAdForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _offer = TextEditingController();
  final _onBid = false;
  var _priceOnRequest = false;
  CarBusinessKind? _ownedBusinessKind;
  var _checkedCarBusiness = false;
  final _phone = TextEditingController();
  var _dialCode = '+965';
  var _phoneConsent = false;
  final _attributeControllers = <String, TextEditingController>{};
  final _retiredControllers = <TextEditingController>[];
  final _selectValues = <String, String?>{};
  final _booleans = <String, bool>{};
  final _multi = <String, List<String>>{};
  var _vehicleStep = vehicleStepBasic;
  var _vehicleStepReached = vehicleStepBasic;
  String? _condition;
  String? _manufacturerOrigin;
  ListingInspectionUpload? _inspection;

  ListingsRepository? _repository;
  List<ListingCountry> _countries = const [];
  List<ListingCity> _cities = const [];
  List<ListingAttribute> _attributes = const [];
  final _picker = ImagePicker();
  AdCategory? _category;
  String? _subcategorySlug;
  String? _countryId;
  String? _cityId;
  String? _districtId;
  List<ListingDistrict> _districts = const [];
  var _districtRequest = 0;
  final List<ListingImage> _photos = [];

  /// Unprotected originals kept only in memory when the seller hid the plate.
  /// Publish reads [_photos], never this list.
  final List<ListingImage?> _plateOriginals = [];
  ListingVideo? _video;
  ListingPin? _pin;
  ListingFieldIssue? _mediaIssue;
  ListingFieldIssue? _stepIssue;
  List<String> _missingNames = const [];
  Set<String> _missingKeys = const {};
  var _revealRequired = false;
  var _uploadCompleted = 0;
  var _uploadTotal = 0;
  ListingFailure? _loadFailure;
  ListingFailure? _publishFailure;
  var _formVersion = 0;
  var _cityVersion = 0;
  var _cityRequest = 0;
  var _attributeRequest = 0;
  var _attributesLoading = false;
  var _submitting = false;
  String? _paidDraftId;

  @override
  void initState() {
    super.initState();
    _photos.addAll(widget.initialPhotos);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = AppScope.of(context).listingsRepository;
    if (!identical(repository, _repository)) {
      _repository = repository;
      _loadCountries();
    }
    if (!_checkedCarBusiness) {
      _checkedCarBusiness = true;
      _loadCarBusiness();
    }
  }

  Future<void> _loadCarBusiness() async {
    try {
      final business = await AppScope.of(context).carBusinesses.mine();
      if (!mounted) return;
      setState(() => _ownedBusinessKind = business?.kind);
    } catch (_) {
      if (!mounted) return;
      setState(() => _ownedBusinessKind = null);
    }
  }

  bool get _businessVehicle {
    final kind = _ownedBusinessKind;
    return kind != null &&
        _category == AdCategory.vehicles &&
        listingMatchesBusiness(_subcategorySlug, CarBusiness.kindValue(kind));
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _offer.dispose();
    _phone.dispose();
    for (final controller in _attributeControllers.values) {
      controller.dispose();
    }
    for (final controller in _retiredControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  String get _languageCode =>
      Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

  Future<void> _loadCountries() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      final countries = await repository.fetchCountries();
      if (!mounted) return;
      final countryId = _countryId ?? _kuwaitCountryId(countries);
      setState(() {
        _countries = countries;
        _loadFailure = null;
        _countryId = countryId;
      });
      if (countryId != null) await _loadCities(countryId);
    } on ListingFailure catch (error) {
      if (!mounted) return;
      setState(() => _loadFailure = error);
    }
  }

  String? _kuwaitCountryId(List<ListingCountry> countries) {
    for (final country in countries) {
      if (country.code.trim().toUpperCase() == 'KW') return country.id;
    }
    return null;
  }

  Future<void> _loadCities(String countryId) async {
    final repository = _repository;
    if (repository == null) return;
    final request = ++_cityRequest;
    try {
      final cities = await repository.fetchCities(countryId);
      if (!mounted || request != _cityRequest) return;
      setState(() {
        _cities = cities;
        _cityVersion++;
      });
    } on ListingFailure catch (error) {
      if (!mounted || request != _cityRequest) return;
      setState(() => _loadFailure = error);
    }
  }

  Future<void> _loadDistricts(String cityId) async {
    final repository = _repository;
    if (repository == null) return;
    final request = ++_districtRequest;
    try {
      final districts = await repository.fetchDistricts(cityId);
      if (!mounted || request != _districtRequest) return;
      setState(() {
        _districts = districts;
        if (!districts.any((district) => district.id == _districtId)) {
          _districtId = null;
        }
      });
    } on ListingFailure catch (error) {
      if (!mounted || request != _districtRequest) return;
      setState(() => _loadFailure = error);
    }
  }

  Future<void> _loadAttributes(AdCategory category) async {
    final repository = _repository;
    if (repository == null) {
      final local = categoryAttributeCatalog(_subcategorySlug ?? category.slug);
      if (local != null && mounted) {
        setState(() => _applyAttributes(local));
      }
      return;
    }
    final request = ++_attributeRequest;
    setState(() => _attributesLoading = true);
    try {
      final attributes = await repository.fetchRequiredAttributes(
        _subcategorySlug ?? category.slug,
      );
      if (!mounted || request != _attributeRequest) return;
      setState(() {
        _applyAttributes(attributes);
        _attributesLoading = false;
      });
    } on ListingFailure catch (error) {
      if (!mounted || request != _attributeRequest) return;
      final local = categoryAttributeCatalog(_subcategorySlug ?? category.slug);
      setState(() {
        _applyAttributes(local ?? const []);
        _attributesLoading = false;
        if (local == null) _publishFailure = error;
      });
    }
  }

  bool get _isCarSale => isCarSaleSlug(_subcategorySlug);
  String? _attributeValuesSlug;

  void _applyAttributes(List<ListingAttribute> next) {
    final slug = _attributeSlug;
    if (_attributeValuesSlug != null && _attributeValuesSlug != slug) {
      for (final controller in _attributeControllers.values) {
        controller.clear();
      }
      _selectValues.clear();
      _booleans.clear();
      _multi.clear();
    }
    _attributeValuesSlug = slug;
    final local = categoryAttributeCatalog(_attributeSlug);
    if (local != null) next = local;
    final merged = local == null && _isCarSale
        ? mergeVehicleAttributes(next)
        : next;
    next = attributesForCategory(_attributeSlug, merged);
    final keys = next.map((attribute) => attribute.key).toSet();
    final retired = <TextEditingController>[];
    for (final key in _attributeControllers.keys.toList()) {
      final bare = key.startsWith('other:') ? key.substring(6) : key;
      if (!keys.contains(key) && !keys.contains(bare)) {
        retired.add(_attributeControllers.remove(key)!);
      }
    }
    for (final attribute in next) {
      if (_usesText(attribute)) {
        _attributeControllers.putIfAbsent(
          attribute.key,
          TextEditingController.new,
        );
      }
    }
    _selectValues.removeWhere((key, _) => !keys.contains(key));
    _booleans.removeWhere((key, _) => !keys.contains(key));
    _multi.removeWhere((key, _) => !keys.contains(key));
    for (final attribute in next) {
      if (attribute.type == ListingAttributeType.boolean) {
        _booleans.putIfAbsent(attribute.key, () => false);
      }
      if (attribute.type == ListingAttributeType.multiSelect) {
        _multi.putIfAbsent(attribute.key, () => <String>[]);
      }
    }
    _attributes = next;
    _retire(retired);
  }

  void _retire(List<TextEditingController> controllers) {
    if (controllers.isEmpty) return;
    _retiredControllers.addAll(controllers);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in controllers) {
        if (_retiredControllers.remove(controller)) controller.dispose();
      }
    });
  }

  bool _usesText(ListingAttribute attribute) {
    if (_choicesFor(attribute).isNotEmpty) return false;
    return switch (attribute.type) {
      ListingAttributeType.text ||
      ListingAttributeType.integer ||
      ListingAttributeType.number ||
      ListingAttributeType.date => true,
      _ => false,
    };
  }

  Future<AdCategory?> _pickCategory() {
    return showModalBottomSheet<AdCategory>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _CategoryPickerSheet(),
    );
  }

  Future<void> _pickGalleryPhotos() async {
    final remaining = ListingImage.maxCount - _photos.length;
    if (remaining <= 0) {
      setState(() => _mediaIssue = ListingFieldIssue.tooManyPhotos);
      return;
    }
    try {
      final files = await pickListingGallery(picker: _picker, limit: remaining);
      if (!mounted || files.isEmpty) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      await _addPhotos(files);
    } catch (error) {
      _mediaFailed(error);
    }
  }

  Future<void> _takePhoto() async {
    if (_photos.length >= ListingImage.maxCount) {
      setState(() => _mediaIssue = ListingFieldIssue.tooManyPhotos);
      return;
    }
    try {
      final file = await pickListingCamera(picker: _picker);
      if (file == null || !mounted) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      await _addPhotos([file]);
    } catch (error) {
      _mediaFailed(error);
    }
  }

  Future<void> _addPhotos(List<XFile> files) async {
    final next = [..._photos];
    final originals = [..._plateOriginals];
    while (originals.length < next.length) {
      originals.add(null);
    }
    ListingFieldIssue? issue;
    for (final file in files) {
      if (next.length >= ListingImage.maxCount) {
        issue = ListingFieldIssue.tooManyPhotos;
        break;
      }
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (error) {
        issue =
            mediaSelectionIssue(error) ?? ListingFieldIssue.imageUnavailable;
        continue;
      }
      if (!mounted) return;
      final prepared = await prepareListingImage(
        bytes,
        name: file.name,
        reported: file.mimeType,
      );
      if (!mounted) return;
      final image = prepared.image;
      if (prepared.issue != null || image == null) {
        issue = prepared.issue ?? ListingFieldIssue.imageType;
        if (kDebugMode) {
          debugPrint(
            'forsale media: rejected photo name=${file.name} bytes=${bytes.length} issue=$issue',
          );
        }
        continue;
      }
      if (kDebugMode) {
        debugPrint(
          'forsale media: accepted photo name=${file.name} mime=${image.mimeType} bytes=${image.bytes.length}',
        );
      }
      final accepted = await _withPlateChoice(image);
      if (!mounted) return;
      if (accepted == null) continue;
      next.add(accepted.image);
      originals.add(accepted.hidden ? image : null);
    }
    setState(() {
      _photos
        ..clear()
        ..addAll(next);
      _plateOriginals
        ..clear()
        ..addAll(originals);
      _mediaIssue = issue;
      if (next.isNotEmpty) {
        _missingKeys = {..._missingKeys}..remove('photos');
      }
    });
  }

  Future<PlatePrivacyChoice?> _withPlateChoice(ListingImage image) {
    if (!asksForPlatePrivacy(_attributeSlug)) {
      return Future.value(PlatePrivacyChoice(image: image, hidden: false));
    }
    return showPlatePrivacySheet(context, image: image);
  }

  Future<void> _recordVideo() async {
    final l10n = context.l10n;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.addAdRecordVideo, textAlign: TextAlign.center),
        content: Text(l10n.addAdVideoRecordLimit, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.authCancel),
          ),
          FilledButton(
            key: const Key('video-record-continue'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.addAdRecordVideo),
          ),
        ],
      ),
    );
    if (proceed == true && mounted) await _pickVideo(ImageSource.camera);
  }

  Widget _priceMode(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
          _labeled(
            label: l10n.addAdFieldPrice,
            requiredField: false,
            child: TextFormField(
              key: const Key('price-field'),
              controller: _price,
              enabled: !_priceOnRequest && !_submitting,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const [EnglishDigitFormatter()],
              textInputAction: TextInputAction.next,
              decoration: _input(helper: l10n.addAdPriceHelper),
              onChanged: (value) {
                if (value.trim().isNotEmpty && _priceOnRequest) {
                  setState(() => _priceOnRequest = false);
                }
              },
              validator: (value) {
                if (_priceOnRequest) return null;
                final text = value ?? '';
                if (text.trim().isEmpty) return null;
                return _fieldError(
                  'price',
                  ListingInput.priceIssue(text),
                  empty: false,
                );
              },
            ),
          ),
          CheckboxListTile(
            key: const Key('price-on-request'),
            value: _priceOnRequest,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
            title: Text(l10n.listingPriceOnRequest),
            onChanged: _submitting
                ? null
                : (value) => setState(() {
                    _priceOnRequest = value ?? false;
                    if (_priceOnRequest) _price.clear();
                  }),
          ),
      ],
    );
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final file = await pickListingVideo(picker: _picker, source: source);
      if (file == null || !mounted) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } catch (error) {
        _mediaFailed(error, video: true);
        return;
      }
      if (!mounted) return;
      final mime = videoMime(bytes, name: file.name, reported: file.mimeType);
      if (mime == null) {
        if (kDebugMode) {
          debugPrint(
            'forsale media: rejected video name=${file.name} bytes=${bytes.length}',
          );
        }
        setState(() => _mediaIssue = ListingFieldIssue.videoType);
        return;
      }
      if (kDebugMode) {
        debugPrint(
          'forsale media: accepted video name=${file.name} mime=$mime bytes=${bytes.length}',
        );
      }
      final duration = await videoDurationSeconds(file.path);
      if (!mounted) return;
      if (duration == null) {
        setState(() => _mediaIssue = ListingFieldIssue.videoUnavailable);
        return;
      }
      final video = ListingVideo(
        bytes: bytes,
        mimeType: mime,
        durationSeconds: duration,
      );
      final issue = ListingInput.videoIssue(
        byteLength: bytes.length,
        mimeType: mime,
        durationSeconds: duration,
      );
      setState(() {
        if (issue != null) {
          _mediaIssue = issue;
        } else {
          _video = video;
          _mediaIssue = null;
        }
      });
      if (issue == ListingFieldIssue.videoTooLong && mounted) {
        await showVideoTooLongAlert(context);
      }
    } catch (error) {
      _mediaFailed(error, video: true);
    }
  }

  void _mediaFailed(Object error, {bool video = false}) {
    if (!mounted) return;
    final issue = mediaSelectionIssue(error, video: video);
    if (issue == null) return;
    setState(() => _mediaIssue = issue);
  }

  String? _fieldError(
    String key,
    ListingFieldIssue? issue, {
    required bool empty,
  }) {
    return requiredFieldError(
      empty: empty,
      listed: _missingKeys.contains(key),
      invalidMessage: issue == null
          ? null
          : context.l10n.listingFieldMessage(issue),
    );
  }

  bool _needsLeafCategory(AdCategory? parent, String? slug) {
    if (parent == null || AdSubcategory.forParent(parent).isEmpty) {
      return false;
    }
    if (slug == null || slug.isEmpty || slug == parent.slug) return true;
    return directChildSlugs(slug).isNotEmpty;
  }

  List<MissingField> _missingRequired(AppLocalizations l10n) {
    final items = <MissingField>[];
    void add(String key, String name) {
      if (items.any((item) => item.key == key)) return;
      items.add(MissingField(key: key, name: name));
    }

    if (_category == null) add('category', l10n.addAdSectionCategory);
    final parent = _category;
    if (_needsLeafCategory(parent, _subcategorySlug)) {
      add('subcategory', l10n.addAdFieldSubcategory);
    }
    if (_photos.isEmpty) add('photos', l10n.editAdPhotos);
    return items;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    _revealRequired = true;
    _applyOriginSuggestion();
    final missing = _missingRequired(context.l10n);
    _missingKeys = {for (final item in missing) item.key};
    _missingNames = [for (final item in missing) item.name];
    final formValid = _formKey.currentState?.validate() ?? false;
    final photoIssue = ListingInput.photosIssue(_photos);
    final video = _video;
    final videoIssue = video == null
        ? null
        : ListingInput.videoIssue(
            byteLength: video.bytes.length,
            mimeType: video.mimeType,
            durationSeconds: video.durationSeconds,
          );
    final blockingPhoto =
        photoIssue != null && photoIssue != ListingFieldIssue.imageRequired;
    if (blockingPhoto || videoIssue != null) {
      setState(() => _mediaIssue = blockingPhoto ? photoIssue : videoIssue);
    } else {
      setState(() => _mediaIssue = null);
    }
    if (!formValid || missing.isNotEmpty) {
      final form = _formKey.currentState;
      if (form != null) revealFirstInvalidField(form);
    }
    if (!formValid ||
        missing.isNotEmpty ||
        blockingPhoto ||
        videoIssue != null ||
        _submitting) {
      if (mounted) setState(() {});
      return;
    }

    final category = _category;
    final countryId = _countryId;
    final cityId = _cityId;
    final repository = _repository;
    if (category == null || repository == null) {
      setState(
        () => _publishFailure = ListingFailure(
          repository == null
              ? ListingFailureKind.notConfigured
              : ListingFailureKind.missingAttribute,
        ),
      );
      return;
    }

    String? condition;
    ListingInspectionUpload? inspection;
    final attributes = <String, Object>{};
    if (_isCarSale) {
      final stepIssue = _vehicleIssue();
      if (stepIssue != null) {
        setState(() {
          _stepIssue = stepIssue;
          _mediaIssue = _isMediaIssue(stepIssue) ? stepIssue : null;
          if (stepIssue == ListingFieldIssue.imageRequired) {
            _missingKeys = {..._missingKeys, 'photos'};
            _vehicleStep = vehicleStepBasic;
          }
        });
        return;
      }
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
      );
      if (compiled.issue != null) {
        setState(
          () => _publishFailure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
      attributes.addAll(compiled.attributes);
      final origin = _manufacturerOrigin;
      if (origin != null) {
        attributes[manufacturerOriginKey] = origin;
      } else {
        attributes.remove(manufacturerOriginKey);
      }
      condition = _condition;
      inspection = _inspection;
    }
    num? price;
    num? offer;
    if (_priceOnRequest) {
      price = null;
    } else if (_onBid && !isJobListingSlug(_attributeSlug)) {
      if (_offer.text.trim().isNotEmpty) {
        final offerIssue = ListingInput.priceIssue(_offer.text);
        if (offerIssue != null) {
          setState(
            () => _publishFailure = const ListingFailure(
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
      final priceIssue = ListingInput.priceIssue(_price.text);
      if (priceIssue != null) {
        setState(
          () => _publishFailure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
      price = ListingInput.parsePrice(_price.text);
    }
    if (isJobListingSlug(_attributeSlug)) {
      if (_attributeSlug == jobSeekerSlug &&
          _selectValues['has_experience'] == 'yes') {
        final rawYears =
            _attributeControllers['experience_years']?.text.trim() ?? '';
        final years = int.tryParse(rawYears);
        if (rawYears.isNotEmpty && (years == null || years < 1 || years > 60)) {
          setState(
            () => _publishFailure = const ListingFailure(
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
          () => _publishFailure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
    }
    for (final attribute
        in _isCarSale ? const <ListingAttribute>[] : _attributes) {
      if (isVehicleListingSlug(_attributeSlug) &&
          isHiddenVehicleAttribute(attribute.key)) {
        continue;
      }
      if (!categoryAttributeVisible(
        attribute.key,
        _selectValues,
        slug: _attributeSlug,
      )) {
        continue;
      }
      if (attribute.key == 'salary_min' || attribute.key == 'salary_max') {
        continue;
      }
      if (attribute.type == ListingAttributeType.multiSelect) {
        final selected = _multi[attribute.key] ?? const <String>[];
        if (selected.isEmpty) continue;
        attributes[attribute.key] = selected;
        continue;
      }
      if (attribute.type == ListingAttributeType.boolean) {
        if (_booleans[attribute.key] == true) {
          attributes[attribute.key] = true;
        }
        continue;
      }
      final raw = _attributeRaw(attribute);
      if (raw.trim().isEmpty) continue;
      final value = ListingInput.encodeAttribute(attribute, raw);
      if (value == null) {
        setState(
          () => _publishFailure = const ListingFailure(
            ListingFailureKind.missingAttribute,
          ),
        );
        return;
      }
      attributes[attribute.key] = value;
    }
    if (isJobListingSlug(_attributeSlug)) {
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

    final phoneIssue = GccPhone.phoneFormIssue(
      dialCode: _dialCode,
      national: _phone.text,
      consent: _phoneConsent,
    );
    if (phoneIssue != null) {
      final form = _formKey.currentState;
      if (form != null) {
        form.validate();
        revealFirstInvalidField(form);
      }
      if (mounted) setState(() {});
      return;
    }
    final slug = _subcategorySlug ?? category.slug;
    final selectedCity = cityId == null || cityId.isEmpty ? null : cityId;
    final draft = ListingDraft(
      categorySlug: slug,
      title: storedListingTitle(
        typed: _title.text,
        slug: slug,
        languageCode: _languageCode,
      ),
      description: _description.text.trim(),
      priceKwd: price,
      onBid: _onBid && !_priceOnRequest && !isJobListingSlug(_attributeSlug),
      offerKwd: offer,
      countryId: selectedCity == null ? null : countryId,
      cityId: selectedCity,
      attributes: publicListingAttributes(attributes),
      images: List<ListingImage>.of(_photos),
      plateOriginals: [
        for (var index = 0; index < _photos.length; index++)
          index < _plateOriginals.length ? _plateOriginals[index] : null,
      ],
      video: _video,
      condition: condition,
      inspection: inspection,
      latitude: _pin?.latitude,
      longitude: _pin?.longitude,
      districtId: selectedCity == null ? null : _districtId,
      allowEmptyPhotos: _businessVehicle,
      contactPhone: GccPhone.listingContactPhone(
        dialCode: _dialCode,
        national: _phone.text,
        consent: _phoneConsent,
      ),
    );
    final pinChoice = await showListingPinOffer(context);
    if (!mounted || pinChoice == null) return;
    setState(() {
      _submitting = true;
      _publishFailure = null;
      _uploadCompleted = 0;
      _uploadTotal = _photos.length + (video == null ? 0 : 1);
    });
    var succeeded = false;
    try {
      if (pinChoice is ListingPinSelected) {
        if (!pinPurchasesOnThisDevice) {
          if (!mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.pinOfferIos)));
          return;
        }
        _paidDraftId ??= await repository.saveDraft(
          draft,
          onProgress: (completed, total) {
            if (!mounted) return;
            setState(() {
              _uploadCompleted = completed;
              _uploadTotal = total;
            });
          },
        );
        final outcome = await const PinPurchaseClient().buy(
          listingId: _paidDraftId!,
          plan: pinChoice.plan,
        );
        if (!mounted) return;
        if (outcome != PinPurchaseOutcome.verified) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(pinPurchaseMessage(context.l10n, outcome))),
          );
          return;
        }
      } else if (_paidDraftId == null) {
        await repository.publish(
          draft,
          onProgress: (completed, total) {
            if (!mounted) return;
            setState(() {
              _uploadCompleted = completed;
              _uploadTotal = total;
            });
          },
        );
      } else {
        await repository.publishExisting(_paidDraftId!);
      }
      if (!mounted) return;
      succeeded = true;
      _paidDraftId = null;
      final messenger = ScaffoldMessenger.of(context);
      final published = pinChoice is ListingPinSelected
          ? context.l10n.pinOfferPinned
          : context.l10n.addAdPublished;
      AppScope.of(context).listingsRefresh.published();
      messenger.showSnackBar(SnackBar(content: Text(published)));
      _reset();
      if (!mounted) return;
      context.go(AppRoutes.myAds);
    } on ListingFailure catch (error) {
      if (!mounted) return;
      setState(() => _publishFailure = error);
    } catch (error) {
      if (!mounted) return;
      setState(() => _publishFailure = ListingFailure.from(error));
    } finally {
      if (mounted && !succeeded) setState(() => _submitting = false);
    }
  }

  String get _attributeSlug => _subcategorySlug ?? _category?.slug ?? '';

  List<AttributeChoice> _choicesFor(ListingAttribute attribute) {
    if (isFreeTextVehicleAttribute(attribute.key)) return const [];
    if (attribute.type != ListingAttributeType.text) return const [];
    return attributeChoices(
      categorySlug: _attributeSlug,
      key: attribute.key,
      make: choiceParentOf((key) => _selectValues[key]),
    );
  }

  void _applyStructuredChoice(String key, String? selected) {
    setState(() {
      _selectValues[key] = selected;
      if (key == 'make') _applyOriginSuggestion();
      if (key == 'make' ||
          key == 'manufacturer' ||
          key == 'brand' ||
          key == 'platform') {
        final childKey = key == 'platform' ? 'edition' : 'model';
        final current = _selectValues[childKey];
        final next = attributeChoices(
          categorySlug: _attributeSlug,
          key: childKey,
          make: selected,
        );
        if (current != null && !next.any((choice) => choice.value == current)) {
          _selectValues.remove(childKey);
        }
      }
      if (key == 'species') {
        final current = _selectValues['breed'];
        final breeds = attributeChoices(
          categorySlug: _attributeSlug,
          key: 'breed',
          make: selected,
        );
        if (current != null &&
            !breeds.any((choice) => choice.value == current)) {
          _selectValues.remove('breed');
        }
      }
    });
  }

  String _attributeRaw(ListingAttribute attribute) {
    final choices = _choicesFor(attribute);
    if (choices.isNotEmpty) {
      final selected = _selectValues[attribute.key];
      if (selected == attributeOtherValue) {
        return _attributeControllers['other:${attribute.key}']?.text ?? '';
      }
      return selected ?? '';
    }
    return switch (attribute.type) {
      ListingAttributeType.boolean =>
        (_booleans[attribute.key] ?? false) ? 'true' : 'false',
      ListingAttributeType.select => _selectValues[attribute.key] ?? '',
      _ =>
        attribute.key == 'mileage_km'
            ? digitsOnly(_attributeControllers[attribute.key]?.text ?? '')
            : _attributeControllers[attribute.key]?.text ?? '',
    };
  }

  void _reset() {
    _title.clear();
    _description.clear();
    _price.clear();
    _phone.clear();
    final retired = _attributeControllers.values.toList();
    _attributeControllers.clear();
    _retire(retired);
    setState(() {
      _formVersion++;
      _cityVersion++;
      _category = null;
      _subcategorySlug = null;
      _countryId = _kuwaitCountryId(_countries);
      _cityId = null;
      _cities = const [];
      _districtId = null;
      _districts = const [];
      _attributes = const [];
      _selectValues.clear();
      _booleans.clear();
      _multi.clear();
      _vehicleStep = vehicleStepBasic;
      _vehicleStepReached = vehicleStepBasic;
      _condition = null;
      _inspection = null;
      _photos.clear();
      _plateOriginals.clear();
      _video = null;
      _stepIssue = null;
      _pin = null;
      _dialCode = '+965';
      _phoneConsent = false;
      _mediaIssue = null;
      _uploadCompleted = 0;
      _uploadTotal = 0;
      _publishFailure = null;
      _attributesLoading = false;
    });
    final countryId = _countryId;
    if (countryId != null) _loadCities(countryId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final basicStep = !_isCarSale || _vehicleStep == vehicleStepBasic;

    return PopScope(
      canPop: !_onVehicleDetails,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _backToVehicleBasics();
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: AppBackButton(
            onPressed: _onVehicleDetails ? _backToVehicleBasics : null,
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: context.contentPadding.copyWith(
              top: AppSpacing.lg,
              bottom: AppSpacing.xxxl,
            ),
            child: MaxWidthBox(
              maxWidth: 640,
              child: FadeSlideIn(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.addAdTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.addAdSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const ServicePriceNotice(
                        serviceKey: 'individual_listing',
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        decoration: BoxDecoration(
                          gradient: context.palette.heroGradient,
                          borderRadius: AppRadii.xlAll,
                          border: Border.all(color: context.palette.silver100),
                          boxShadow: AppShadows.soft,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_isCarSale) _vehicleProgress(l10n, theme),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: Column(
                                key: ValueKey(
                                  _isCarSale ? _vehicleStep : 'listing',
                                ),
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                            if (basicStep) ...[
                              _categoryField(),
                              if (_category != null) _subcategoryField(),
                            ],
                            if (_missingNames.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              MissingFieldsNotice(names: _missingNames),
                            ],
                            if (basicStep)
                              AppFormSection(title: l10n.addAdSectionDetails),
                            if (basicStep)
                              _labeled(
                                label: isJobListingSlug(_attributeSlug)
                                    ? (_attributeSlug == jobSeekerSlug
                                          ? l10n.jobSeekerTitle
                                          : l10n.jobVacancyTitle)
                                    : l10n.addAdFieldTitle,
                                requiredField: false,
                                child: TextFormField(
                                  key: const Key('title-field'),
                                  controller: _title,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.next,
                                  decoration: _input(),
                                  validator: (value) {
                                    final text = (value ?? '').trim();
                                    if (text.isEmpty) return null;
                                    return _fieldError(
                                      'title',
                                      ListingInput.titleIssue(text),
                                      empty: false,
                                    );
                                  },
                                ),
                              ),
                            ..._attributeList(),
                            if (_isCarSale && basicStep) _conditionField(),
                            if (basicStep) ...[
                              _labeled(
                                label: l10n.addAdFieldDescription,
                                requiredField: false,
                                child: TextFormField(
                                  key: const Key('description-field'),
                                  controller: _description,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  textInputAction: TextInputAction.newline,
                                  minLines: 4,
                                  maxLines: 8,
                                  keyboardType: TextInputType.multiline,
                                  decoration: _input(),
                                  validator: (value) {
                                    final text = value ?? '';
                                    return _fieldError(
                                      'description',
                                      ListingInput.descriptionIssue(text),
                                      empty: text.trim().isEmpty,
                                    );
                                  },
                                ),
                              ),
                              if (!isJobListingSlug(_attributeSlug))
                                _priceMode(l10n),
                              _cityField(),
                              if (_districts.isNotEmpty) _districtField(),
                              _labeled(
                                label: l10n.addAdFieldMap,
                                requiredField: false,
                                child: ListingMapSection(
                                  pin: _pin,
                                  interactive: !_submitting,
                                  onChanged: (pin) =>
                                      setState(() => _pin = pin),
                                  onClear: () => setState(() => _pin = null),
                                ),
                              ),
                              AppFormSection(title: l10n.addAdSectionContact),
                              ListingPhoneField(
                                key: ValueKey('phone-$_formVersion'),
                                dialCode: _dialCode,
                                national: _phone,
                                consent: _phoneConsent,
                                enabled: !_submitting,
                                onConsent: (value) =>
                                    setState(() => _phoneConsent = value),
                              ),
                            ],
                            if (basicStep) ...[
                              const SizedBox(height: AppSpacing.lg),
                              _mediaField(),
                            ],
                            if (_isCarSale && !basicStep) _inspectionField(),
                            if (_loadFailure != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              _failureText(
                                l10n.listingFailureMessage(_loadFailure!),
                              ),
                              if (_countries.isEmpty)
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton(
                                    onPressed: _loadCountries,
                                    child: Text(l10n.addAdRetry),
                                  ),
                                ),
                            ],
                            if (_publishFailure != null) ...[
                              const SizedBox(height: AppSpacing.md),
                              _failureText(
                                l10n.listingFailureMessage(_publishFailure!),
                              ),
                            ],
                            if (_submitting && _uploadTotal > 0) ...[
                              const SizedBox(height: AppSpacing.md),
                              LinearProgressIndicator(
                                value: _uploadCompleted / _uploadTotal,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                l10n.addAdUploadProgress(
                                  _uploadCompleted,
                                  _uploadTotal,
                                ),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                            const SizedBox(height: AppSpacing.xl),
                            if (_stepIssue != null) ...[
                              _failureText(
                                l10n.listingFieldMessage(_stepIssue!),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            if (_isCarSale && basicStep) ...[
                              FilledButton(
                                key: const Key('vehicle-continue'),
                                onPressed: _submitting
                                    ? null
                                    : _continueVehicle,
                                child: Text(l10n.vehicleStepContinue),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            if (_isCarSale && !basicStep) ...[
                              OutlinedButton(
                                key: const Key('vehicle-back'),
                                onPressed: _submitting
                                    ? null
                                    : () => setState(
                                        () => _vehicleStep = vehicleStepBasic,
                                      ),
                                child: Text(l10n.vehicleStepBack),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            OutlinedButton(
                              key: const Key('listing-preview'),
                              onPressed: _submitting
                                  ? null
                                  : () => _previewListing(context),
                              child: Text(l10n.addAdPreview),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            FilledButton(
                              key: const Key('publish-ad-button'),
                              onPressed: _submitting ? null : _submit,
                              child: Text(
                                _submitting
                                    ? l10n.addAdPublishing
                                    : l10n.addAdPublish,
                              ),
                            ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Iterable<ListingAttribute> get _visibleAttributes sync* {
    for (final attribute in _attributes) {
      if (attribute.key == 'payment_method') continue;
      if (!categoryAttributeVisible(
        attribute.key,
        _selectValues,
        slug: _attributeSlug,
      )) {
        continue;
      }
      if (!_isCarSale) {
        if (!(isVehicleListingSlug(_attributeSlug) &&
            isHiddenVehicleAttribute(attribute.key))) {
          yield attribute;
        }
        continue;
      }
      final basic = vehicleBasicKeys.contains(attribute.key);
      if (_vehicleStep == vehicleStepBasic && basic) yield attribute;
      if (_vehicleStep == vehicleStepAdvanced &&
          !basic &&
          (attribute.key == 'fuel_type' ||
              !isHiddenVehicleAttribute(attribute.key))) {
        yield attribute;
      }
    }
  }

  List<Widget> _attributeList() {
    final widgets = <Widget>[];
    final notice = categoryListingNoticeFor(_attributeSlug);
    if (notice != null) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(
            notice == CategoryListingNotice.accountSafety
                ? context.l10n.categoryAccountSafetyNotice
                : notice == CategoryListingNotice.animalClaim
                ? context.l10n.categoryAnimalClaimNotice
                : notice == CategoryListingNotice.authenticity
                ? context.l10n.categoryAuthenticityNotice
                : notice == CategoryListingNotice.jobPreference
                ? context.l10n.categoryJobPreferenceNotice
                : context.l10n.categorySensitiveServiceNotice,
            key: Key('category-notice-$_attributeSlug'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    String? group;
    for (final attribute in _visibleAttributes) {
      if (_isCarSale && _vehicleStep == vehicleStepAdvanced) {
        final next = vehicleSpecGroup(attribute.key);
        if (next != group && next != vehicleSpecOverview) {
          group = next;
          widgets.add(AppFormSection(title: _sectionTitle(next)));
        }
      }
      widgets.add(_attributeField(attribute));
    }
    return widgets;
  }

  Widget _vehicleProgress(AppLocalizations l10n, ThemeData theme) {
    const activeColor = Color(0xFF34C759);
    final idle = context.palette.silver300;
    final lineDone = _vehicleStepReached >= vehicleStepAdvanced;
    Widget circle(int step) {
      final done = step <= _vehicleStepReached;
      return AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done ? activeColor : idle,
          shape: BoxShape.circle,
        ),
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          style: (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
            color: done ? Colors.white : context.palette.textSecondary,
            fontWeight: FontWeight.w800,
            fontSize: 13,
            height: 1,
          ),
          child: Text('$step', key: Key('vehicle-step-circle-$step')),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        children: [
          Text(
            l10n.vehicleStepProgress(_vehicleStep),
            key: const Key('vehicle-step-label'),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              circle(vehicleStepBasic),
              AnimatedContainer(
                key: const Key('vehicle-step-line'),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: 36,
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: lineDone ? activeColor : idle,
              ),
              circle(vehicleStepAdvanced),
            ],
          ),
        ],
      ),
    );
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

  Widget _conditionField() {
    final l10n = context.l10n;
    const values = ['new', 'used', 'scrap'];
    return _labeled(
      label: l10n.vehicleCondition,
      requiredField: false,
      child: DropdownButtonFormField<String>(
        key: const Key('vehicle-condition'),
        initialValue: values.contains(_condition) ? _condition : null,
        isExpanded: true,
        decoration: _input(),
        items: [
          for (final value in values)
            DropdownMenuItem(
              value: value,
              child: Text(
                _languageCode == 'ar'
                    ? vehicleConditionLabels(value)!.$2
                    : vehicleConditionLabels(value)!.$1,
              ),
            ),
        ],
        onChanged: _submitting
            ? null
            : (value) => setState(() => _condition = value),
      ),
    );
  }

  Widget _inspectionField() {
    final l10n = context.l10n;
    final file = _inspection;
    return _labeled(
      label: l10n.vehicleInspection,
      requiredField: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.vehicleInspectionHint),
          const SizedBox(height: AppSpacing.sm),
          if (file != null)
            Text(
              l10n.vehicleInspectionReady,
              key: const Key('vehicle-inspection-ready'),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('vehicle-inspection'),
              onPressed: _submitting ? null : _pickInspection,
              child: Text(l10n.vehicleInspection),
            ),
          ),
          if (file != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _submitting
                    ? null
                    : () => setState(() => _inspection = null),
                child: Text(l10n.vehicleInspectionRemove),
              ),
            ),
        ],
      ),
    );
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
    final upload = mime == null
        ? null
        : ListingInspectionUpload(
            bytes: bytes,
            mimeType: mime,
            fileName: file.name,
          );
    final issue = upload == null
        ? ListingFieldIssue.imageType
        : inspectionIssue(
            InspectionFile(
              bytesLength: bytes.length,
              mimeType: upload.mimeType,
              fileName: file.name,
            ),
          );
    if (!mounted) return;
    setState(() {
      if (issue != null) {
        _mediaIssue = issue;
        _inspection = null;
      } else {
        _inspection = upload;
        _mediaIssue = null;
      }
    });
  }

  bool get _onVehicleDetails =>
      _isCarSale && _vehicleStep == vehicleStepAdvanced;

  void _backToVehicleBasics() {
    if (!_onVehicleDetails) return;
    setState(() {
      _vehicleStep = vehicleStepBasic;
      _stepIssue = null;
    });
  }

  void _continueVehicle() {
    _revealRequired = true;
    _applyOriginSuggestion();
    final formValid = _formKey.currentState?.validate() ?? false;
    final issue = _vehicleIssue();
    final parent = _category;
    final missingSubcategory = _needsLeafCategory(parent, _subcategorySlug);
    if (!formValid || issue != null || missingSubcategory) {
      if (missingSubcategory) {
        _missingKeys = {'subcategory'};
        _missingNames = [context.l10n.addAdFieldSubcategory];
      }
      setState(() {
        _stepIssue = issue;
        _mediaIssue = issue != null && _isMediaIssue(issue) ? issue : null;
        if (issue == ListingFieldIssue.imageRequired) {
          _missingKeys = {..._missingKeys, 'photos'};
        }
      });
      final form = _formKey.currentState;
      if (form != null) revealFirstInvalidField(form);
      return;
    }
    setState(() {
      _vehicleStep = vehicleStepAdvanced;
      _vehicleStepReached = vehicleStepAdvanced;
      _stepIssue = null;
      _mediaIssue = null;
      _missingKeys = {};
      _missingNames = const [];
    });
  }

  bool _isMediaIssue(ListingFieldIssue issue) {
    return switch (issue) {
      ListingFieldIssue.imageRequired ||
      ListingFieldIssue.imageType ||
      ListingFieldIssue.imageTooLarge ||
      ListingFieldIssue.imageUnavailable ||
      ListingFieldIssue.tooManyPhotos ||
      ListingFieldIssue.videoTooLarge ||
      ListingFieldIssue.videoType ||
      ListingFieldIssue.videoTooLong ||
      ListingFieldIssue.videoUnavailable => true,
      _ => false,
    };
  }

  ListingFieldIssue? _vehicleIssue() {
    _applyOriginSuggestion();
    final video = _video;
    final step = validateVehicleStepOne(
      hasCategory: _category != null,
      brand: _resolvedMake(),
      model: _textFor('model'),
      year: digitsOnly(_textFor('year')),
      price: _price.text,
      title: _title.text,
      description: _description.text,
      hasCountry: _countryId != null,
      hasCity: _cityId != null,
      phoneValid:
          GccPhone.phoneFormIssue(
            dialCode: _dialCode,
            national: _phone.text,
            consent: _phoneConsent,
          ) !=
          ListingFieldIssue.phoneInvalid,
      consent:
          GccPhone.phoneFormIssue(
            dialCode: _dialCode,
            national: _phone.text,
            consent: _phoneConsent,
          ) !=
          ListingFieldIssue.phoneConsent,
      photoCount: _photos.length,
      requirePhoto: !_businessVehicle,
      videoIssue: video == null
          ? null
          : ListingInput.videoIssue(
              byteLength: video.bytes.length,
              mimeType: video.mimeType,
              durationSeconds: video.durationSeconds,
            ),
    );
    if (step != null) return step;
    return manufacturerOriginIssue(
      brand: _resolvedMake(),
      origin: _manufacturerOrigin,
    );
  }

  void _applyOriginSuggestion() {
    _manufacturerOrigin = suggestedManufacturerOrigin(_resolvedMake());
  }

  String _resolvedMake() => _textFor('make');

  /// Dropdown choices live in [_selectValues]. A text controller exists only
  /// for free text and for the "other" entry.
  String _textFor(String key) {
    final selected = _selectValues[key];
    if (selected == attributeOtherValue) {
      return _attributeControllers['other:$key']?.text ?? '';
    }
    if (selected != null && selected.isNotEmpty) return selected;
    return _attributeControllers[key]?.text ?? '';
  }

  String? _attributeError(ListingAttribute attribute, String raw) {
    if (raw.trim().isEmpty) return null;
    final issue = ListingInput.attributeIssue(attribute, raw);
    return issue == null ? null : context.l10n.listingFieldMessage(issue);
  }

  InputDecoration _input({String? helper}) {
    return appFieldDecoration(context, helperText: helper);
  }

  Widget _labeled({
    required String label,
    required bool requiredField,
    required Widget child,
    bool showRequirement = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldCaption(
            label: label,
            requiredField: requiredField,
            showRequirement: showRequirement,
          ),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }

  Widget _failureText(String message) {
    return Text(
      message,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: context.palette.error),
    );
  }

  Widget _categoryField() {
    final l10n = context.l10n;
    return FormField<AdCategory>(
      key: ValueKey('category-$_formVersion'),
      initialValue: _category,
      validator: (value) => value == null
          ? l10n.listingFieldMessage(ListingFieldIssue.categoryRequired)
          : null,
      builder: (field) {
        final selected = field.value;
        final missing = _revealRequired && field.hasError;
        return _labeled(
          label: l10n.addAdSectionCategory,
          requiredField: true,
          showRequirement: missing,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: _input().fillColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: missing
                        ? context.palette.error
                        : context.palette.silver200,
                    width: missing ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  key: const Key('category-field'),
                  borderRadius: AppRadii.mdAll,
                  onTap: _submitting
                      ? null
                      : () async {
                          final category = await _pickCategory();
                          if (category == null || !mounted) return;
                          if (AdSubcategory.forParent(category).isNotEmpty) {
                            final slug = await _pickSubcategory(category);
                            if (slug == null || !mounted) return;
                            field.didChange(category);
                            _applySubcategory(category, slug);
                            await _loadAttributes(category);
                            return;
                          }
                          field.didChange(category);
                          setState(() {
                            _category = category;
                            _subcategorySlug = null;
                            _vehicleStep = vehicleStepBasic;
                            _vehicleStepReached = vehicleStepBasic;
                          });
                          await _loadAttributes(category);
                        },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        if (selected == null)
                          Icon(
                            Icons.grid_view_rounded,
                            color: context.palette.textSecondary,
                          )
                        else
                          CategoryGlyph(category: selected, size: 24),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            selected?.label(l10n) ?? l10n.addAdSelectCategory,
                            textAlign: TextAlign.start,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.expand_more,
                          color: context.palette.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (field.errorText != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                _failureText(field.errorText!),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<String?> _pickSubcategory(AdCategory category) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) =>
            CategoryHubScreen(category: category, picker: true),
      ),
    );
  }

  void _applySubcategory(AdCategory category, String slug) {
    setState(() {
      _category = category;
      _subcategorySlug = slug;
      _condition = carSaleCondition(slug);
      _vehicleStep = vehicleStepBasic;
      _vehicleStepReached = vehicleStepBasic;
      _applyAttributes(const []);
    });
  }

  Widget _subcategoryField() {
    final l10n = context.l10n;
    final parent = _category;
    if (parent == null) return const SizedBox.shrink();
    if (AdSubcategory.forParent(parent).isNotEmpty) {
      return _subcategoryChoiceField(parent);
    }
    final items = AdSubcategory.forParent(parent);
    final current = items.any((item) => item.slug == _subcategorySlug)
        ? _subcategorySlug
        : null;
    return _labeled(
      label: l10n.addAdFieldSubcategory,
      requiredField: false,
      child: DropdownButtonFormField<String>(
        key: ValueKey('subcategory-${parent.slug}-$_formVersion-$current'),
        initialValue: current,
        isExpanded: true,
        menuMaxHeight: 320,
        decoration: _input(),
        items: [
          DropdownMenuItem(value: null, child: Text(l10n.subcategoryAll)),
          for (final item in items)
            DropdownMenuItem(
              value: item.slug,
              child: Text(item.labelFor(_languageCode)),
            ),
        ],
        onChanged: _submitting
            ? null
            : (selected) async {
                setState(() => _subcategorySlug = selected);
                await _loadAttributes(parent);
              },
      ),
    );
  }

  Widget _subcategoryChoiceField(AdCategory parent) {
    final l10n = context.l10n;
    final tiles = categoryHubTiles(parent);
    final tile = tiles
        .where((item) => item.slug == _subcategorySlug)
        .firstOrNull;
    final stored = AdSubcategory.values
        .where((item) => item.slug == _subcategorySlug)
        .firstOrNull;
    final label =
        tile?.labelFor(_languageCode) ??
        stored?.labelFor(_languageCode) ??
        l10n.addAdSelectCategory;
    final missing =
        _revealRequired && _needsLeafCategory(parent, _subcategorySlug);
    return _labeled(
      label: l10n.addAdFieldSubcategory,
      requiredField: true,
      showRequirement: missing,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormField<String>(
            key: const Key('subcategory-required'),
            validator: (_) => _needsLeafCategory(parent, _subcategorySlug)
                ? fieldHighlight
                : null,
            builder: (field) => const SizedBox.shrink(),
          ),
          Material(
        color: _input().fillColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: missing ? context.palette.error : context.palette.silver200,
            width: missing ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          key: const Key('vehicle-subcategory-field'),
          borderRadius: AppRadii.mdAll,
          onTap: _submitting
              ? null
              : () async {
                  final selected = await _pickSubcategory(parent);
                  if (selected == null || !mounted) return;
                  _applySubcategory(parent, selected);
                  await _loadAttributes(parent);
                },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    key: const Key('vehicle-subcategory-label'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.expand_more, color: context.palette.textTertiary),
              ],
            ),
          ),
        ),
          ),
        ],
      ),
    );
  }

  Widget _cityField() {
    final l10n = context.l10n;
    final current = _cities.any((city) => city.id == _cityId) ? _cityId : null;
    return _labeled(
      label: l10n.addAdFieldLocation,
      requiredField: false,
      child: DropdownButtonFormField<String>(
        key: ValueKey('location-$_cityVersion'),
        initialValue: current,
        isExpanded: true,
        menuMaxHeight: 320,
        decoration: _input(),
        items: [
          for (final city in _cities)
            DropdownMenuItem(
              value: city.id,
              child: Text(city.labelFor(_languageCode)),
            ),
        ],
        validator: (_) => null,
        onChanged: _submitting || _countryId == null
            ? null
            : (selected) {
                setState(() {
                  _cityId = selected;
                  _districtId = null;
                  _districts = const [];
                });
                if (selected != null) _loadDistricts(selected);
              },
      ),
    );
  }

  Widget _districtField() {
    final l10n = context.l10n;
    final current = _districts.any((district) => district.id == _districtId)
        ? _districtId
        : null;
    return _labeled(
      label: l10n.filterArea,
      requiredField: false,
      child: DropdownButtonFormField<String>(
        key: ValueKey('district-$_cityId'),
        initialValue: current,
        isExpanded: true,
        menuMaxHeight: 320,
        decoration: _input(),
        items: [
          for (final district in _districts)
            DropdownMenuItem(
              value: district.id,
              child: Text(district.labelFor(_languageCode)),
            ),
        ],
        onChanged: _submitting
            ? null
            : (selected) => setState(() => _districtId = selected),
      ),
    );
  }

  Widget _attributeField(ListingAttribute attribute) {
    final l10n = context.l10n;
    final label = showsVehicleModelLabel(_attributeSlug, attribute.key)
        ? l10n.vehicleModel
        : attribute.labelFor(_languageCode);
    if (attribute.key == 'languages') {
      final selected = _multi[attribute.key] ?? const <String>[];
      return _labeled(
        label: label,
        requiredField: false,
        child: JobLanguageField(
          stored: selected,
          enabled: !_submitting,
          onChanged: (next) => setState(() => _multi[attribute.key] = next),
        ),
      );
    }
    if (attribute.type == ListingAttributeType.multiSelect) {
      final selected = _multi[attribute.key] ?? const <String>[];
      return _labeled(
        label: label,
        requiredField: false,
        child: Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final option in optionsWithSaved(attribute.options, selected))
              FilterChip(
                label: Text(option.labelFor(_languageCode)),
                selected: selected.contains(option.value),
                onSelected: _submitting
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
        ),
      );
    }
    if (attribute.type == ListingAttributeType.boolean) {
      return _labeled(
        label: label,
        requiredField: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _input().fillColor,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: context.palette.silver200),
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Switch(
              value: _booleans[attribute.key] ?? false,
              onChanged: _submitting
                  ? null
                  : (value) => setState(() => _booleans[attribute.key] = value),
            ),
          ),
        ),
      );
    }
    final choices = _choicesFor(attribute);
    if (choices.isNotEmpty) {
      final current =
          choices.any((choice) => choice.value == _selectValues[attribute.key])
          ? _selectValues[attribute.key]
          : null;
      final other = current == attributeOtherValue;
      if (other) {
        _attributeControllers.putIfAbsent(
          'other:${attribute.key}',
          TextEditingController.new,
        );
      }
      return _labeled(
        label: label,
        requiredField: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            choices.length > 8
                ? SearchableChoiceFormField(
                    key: ValueKey(
                      'choice-${attribute.key}-${choiceParentOf((key) => _selectValues[key])}-$_formVersion',
                    ),
                    choices: choices,
                    languageCode: _languageCode,
                    value: current,
                    enabled: !_submitting,
                    decoration: _input(),
                    validator: (value) => _attributeError(
                      attribute,
                      value == attributeOtherValue
                          ? _attributeControllers['other:${attribute.key}']
                                    ?.text ??
                                ''
                          : value ?? '',
                    ),
                    onChanged: (selected) =>
                        _applyStructuredChoice(attribute.key, selected),
                  )
                : DropdownButtonFormField<String>(
                    key: ValueKey(
                      'choice-${attribute.key}-${choiceParentOf((key) => _selectValues[key])}-$_formVersion',
                    ),
                    initialValue: current,
                    isExpanded: true,
                    menuMaxHeight: 320,
                    decoration: _input(),
                    items: [
                      for (final choice in choices)
                        DropdownMenuItem(
                          value: choice.value,
                          child: Text(choice.labelFor(_languageCode)),
                        ),
                    ],
                    validator: (value) => _attributeError(
                      attribute,
                      value == attributeOtherValue
                          ? _attributeControllers['other:${attribute.key}']
                                    ?.text ??
                                ''
                          : value ?? '',
                    ),
                    onChanged: _submitting
                        ? null
                        : (selected) =>
                              _applyStructuredChoice(attribute.key, selected),
                  ),
            if (other) ...[
              const SizedBox(height: AppSpacing.sm),
              AppFieldCaption(label: l10n.attributeOther, requiredField: false),
              const SizedBox(height: AppSpacing.xs),
              TextFormField(
                controller: _attributeControllers['other:${attribute.key}'],
                textInputAction: TextInputAction.next,
                decoration: _input(),
                onChanged: attribute.key == 'make' && !_submitting
                    ? (_) => setState(_applyOriginSuggestion)
                    : null,
                validator: (value) => _attributeError(attribute, value ?? ''),
              ),
            ],
          ],
        ),
      );
    }
    if (attribute.type == ListingAttributeType.select) {
      final current =
          attribute.options.any(
            (option) => option.value == _selectValues[attribute.key],
          )
          ? _selectValues[attribute.key]
          : null;
      return _labeled(
        label: label,
        requiredField: false,
        child: DropdownButtonFormField<String>(
          key: ValueKey('attribute-${attribute.key}-$_formVersion'),
          initialValue: current,
          isExpanded: true,
          menuMaxHeight: 320,
          decoration: _input(),
          items: [
            for (final option in attribute.options)
              DropdownMenuItem(
                value: option.value,
                child: Text(option.labelFor(_languageCode)),
              ),
          ],
          validator: (value) => _attributeError(attribute, value ?? ''),
          onChanged: _submitting
              ? null
              : (selected) =>
                    setState(() => _selectValues[attribute.key] = selected),
        ),
      );
    }

    final controller = _attributeControllers[attribute.key];
    if (controller == null) return const SizedBox.shrink();
    if (attribute.key == 'mileage_km') {
      return _labeled(
        label: label,
        requiredField: false,
        child: MileageField(
          controller: controller,
          enabled: !_submitting,
          decoration: _input(helper: _rangeHint(attribute)),
          validator: (value) =>
              _attributeError(attribute, digitsOnly(value ?? '')),
        ),
      );
    }
    if (attribute.key == 'year') {
      return _labeled(
        label: label,
        requiredField: false,
        child: ManufacturingYearField(
          attribute: attribute,
          controller: controller,
          decoration: _input(helper: _rangeHint(attribute)),
          enabled: !_submitting,
        ),
      );
    }
    final numeric =
        attribute.type == ListingAttributeType.integer ||
        attribute.type == ListingAttributeType.number;
    return _labeled(
      label: label,
      requiredField: false,
      child: TextFormField(
        key: ValueKey('attribute-${attribute.key}'),
        controller: controller,
        textInputAction: TextInputAction.next,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        inputFormatters: [if (numeric) const EnglishDigitFormatter()],
        decoration: _input(helper: _rangeHint(attribute)),
        validator: (value) => _attributeError(attribute, value ?? ''),
      ),
    );
  }

  Widget _mediaField() {
    final l10n = context.l10n;
    final video = _video;
    final missingPhotos = _missingKeys.contains('photos') && _photos.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormField<int>(
          key: const Key('photos-required'),
          validator: (_) => _missingKeys.contains('photos') && _photos.isEmpty
              ? fieldHighlight
              : null,
          builder: (field) => const SizedBox.shrink(),
        ),
        AppFieldCaption(
          label: l10n.editAdPhotos,
          requiredField: true,
          showRequirement: missingPhotos,
        ),
        if (missingPhotos) ...[
          const SizedBox(height: AppSpacing.xxs),
          _failureText(l10n.addAdImageRequired),
        ],
        const SizedBox(height: AppSpacing.xxs),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: missingPhotos
                ? Border.all(color: context.palette.error, width: 1.5)
                : null,
          ),
          child: Padding(
            padding: missingPhotos
                ? const EdgeInsets.all(16)
                : EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
        Text(
          l10n.addAdPhotosHelper,
          textAlign: TextAlign.start,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (asksForPlatePrivacy(_attributeSlug)) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.platePrivacyPhotos,
            key: const Key('plate-privacy-note'),
            textAlign: TextAlign.start,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: AppSpacing.xxs),
        Text(
          l10n.addAdPhotoCount(_photos.length),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) => _PhotoPreview(
                bytes: _photos[index].bytes,
                plateKey: ValueKey('plate-privacy-review-$index'),
                onPlate: !_submitting && asksForPlatePrivacy(_attributeSlug)
                    ? () => _reviewPlate(index)
                    : null,
                onRemove: _submitting
                    ? null
                    : () => setState(() {
                        _photos.removeAt(index);
                        if (index < _plateOriginals.length) {
                          _plateOriginals.removeAt(index);
                        }
                        _mediaIssue = null;
                      }),
              ),
            ),
          ),
        ],
        if (video != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _VideoPreview(
            label: _videoLabel(video),
            onRemove: _submitting
                ? null
                : () => setState(() {
                    _video = null;
                    _mediaIssue = null;
                  }),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton.icon(
              key: const Key('photo-field'),
              onPressed: _submitting ? null : _pickGalleryPhotos,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _photos.isEmpty ? l10n.addAdAddPhoto : l10n.addAdAddMorePhotos,
              ),
            ),
            OutlinedButton.icon(
              key: const Key('camera-field'),
              onPressed: _submitting ? null : _takePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l10n.addAdTakePhoto),
            ),
            OutlinedButton.icon(
              key: const Key('video-field'),
              onPressed: _submitting
                  ? null
                  : () => _pickVideo(ImageSource.gallery),
              icon: const Icon(Icons.video_library_outlined),
              label: Text(
                video == null ? l10n.addAdAddVideo : l10n.addAdChangeVideo,
              ),
            ),
            OutlinedButton.icon(
              onPressed: _submitting ? null : _recordVideo,
              icon: const Icon(Icons.videocam_outlined),
              label: Text(l10n.addAdRecordVideo),
            ),
          ],
        ),
              ],
            ),
          ),
        ),
        if (_mediaIssue != null &&
            _mediaIssue != ListingFieldIssue.imageRequired) ...[
          const SizedBox(height: AppSpacing.xxs),
          _failureText(l10n.listingFieldMessage(_mediaIssue!)),
          if (_mediaIssue == ListingFieldIssue.permissionDenied)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: Geolocator.openAppSettings,
                child: Text(l10n.addAdOpenSettings),
              ),
            ),
        ],
      ],
    );
  }

  String _videoLabel(ListingVideo video) {
    final l10n = context.l10n;
    final seconds = video.durationSeconds;
    if (seconds == null) return l10n.listingVideoLabel;
    final text = seconds >= 10
        ? seconds.toStringAsFixed(0)
        : seconds.toStringAsFixed(1);
    return '${l10n.listingVideoLabel} · ${text}s';
  }

  String? _rangeHint(ListingAttribute attribute) {
    final min = attribute.min;
    final max = attribute.max;
    if (min == null && max == null) return null;
    String show(num value) => value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
    if (min != null && max != null) return '${show(min)}–${show(max)}';
    if (min != null) return show(min);
    return show(max!);
  }

  void _previewListing(BuildContext context) {
    dismissKeyboard();
    final data = _previewData();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ListingPreviewScreen(data: data),
      ),
    );
  }

  ListingPreviewData _previewData() {
    final l10n = context.l10n;
    final language = _languageCode;
    final job = isJobListingSlug(_attributeSlug);
    final attributes = _previewAttributes();
    num? amount;
    if (_onBid && !job) {
      if (ListingInput.priceIssue(_offer.text) == null) {
        amount = ListingInput.parsePrice(_offer.text);
      }
    } else if (!job && ListingInput.priceIssue(_price.text) == null) {
      amount = ListingInput.parsePrice(_price.text);
    }
    final salary = attributes['salary_min'];
    if (job && amount == null && salary is num) amount = salary;
    ListingCountry? country;
    for (final item in _countries) {
      if (item.id == _countryId) country = item;
    }
    ListingCity? city;
    for (final item in _cities) {
      if (item.id == _cityId) city = item;
    }
    ListingDistrict? district;
    for (final item in _districts) {
      if (item.id == _districtId) district = item;
    }
    String? subcategory;
    final slug = _subcategorySlug;
    if (slug != null) {
      for (final item in AdSubcategory.values) {
        if (item.slug == slug) subcategory = item.labelFor(language);
      }
    }
    final phoneReady =
        _phone.text.trim().isNotEmpty &&
        _phoneConsent &&
        GccPhone.phoneFormIssue(
              dialCode: _dialCode,
              national: _phone.text,
              consent: _phoneConsent,
            ) ==
            null;
    return ListingPreviewData(
      title: previewText(
        storedListingTitle(
          typed: _title.text,
          slug: _attributeSlug,
          languageCode: language,
        ),
      ),
      amount: amount == null ? null : formatKwdAmount(amount),
      currency: amount == null ? null : 'KWD',
      onBid: _onBid && !job,
      category: _category?.label(l10n),
      subcategory: previewText(subcategory),
      country: city == null ? null : country?.labelFor(language),
      city: city?.labelFor(language),
      district: district?.labelFor(language),
      description: previewText(_description.text),
      specs: buildListingSpecs(
        attributes: attributes,
        definitions: previewAttributeDefinitions(
          _isCarSale ? vehicleAttributeCatalog() : _attributes,
        ),
        categorySlug: _attributeSlug,
        condition: _condition,
      ),
      images: List<ListingImage>.of(_photos),
      plateCovered: _plateOriginals.any((image) => image != null),
      video: _video,
      contactPhone: phoneReady ? GccPhone.e164(_dialCode, _phone.text) : null,
      inspectionName: previewText(_inspection?.fileName),
      pin: _pin,
      categoryEmoji: _category?.emoji ?? '🏷️',
    );
  }

  Map<String, Object> _previewAttributes() {
    final attributes = <String, Object>{};
    if (_isCarSale) {
      attributes.addAll(
        compileVehicleAttributes(
          textValues: {
            for (final entry in _attributeControllers.entries)
              entry.key: entry.key == 'mileage_km'
                  ? digitsOnly(entry.value.text)
                  : entry.value.text,
          },
          selectValues: _selectValues,
          flags: _booleans,
          multi: _multi,
        ).attributes,
      );
      final origin = _manufacturerOrigin;
      if (origin != null) attributes[manufacturerOriginKey] = origin;
      return publicListingAttributes(attributes);
    }
    for (final attribute in _attributes) {
      if (attribute.type == ListingAttributeType.multiSelect) {
        final selected = _multi[attribute.key] ?? const <String>[];
        if (selected.isEmpty) continue;
        attributes[attribute.key] = selected;
        continue;
      }
      final raw = _attributeRaw(attribute);
      if (attribute.type == ListingAttributeType.boolean && raw != 'true') {
        continue;
      }
      if (raw.trim().isEmpty) continue;
      final value = ListingInput.encodeAttribute(attribute, raw);
      if (value != null) attributes[attribute.key] = value;
    }
    if (isJobListingSlug(_attributeSlug)) {
      final salaryType = _selectValues['salary_type'] ?? '';
      if (salaryType.isNotEmpty) attributes['salary_type'] = salaryType;
      attributes.addAll(
        jobSalaryAttributes(
          salaryType: salaryType,
          minimum: _attributeControllers['salary_min']?.text ?? '',
          maximum: _attributeControllers['salary_max']?.text ?? '',
        ),
      );
    }
    return publicListingAttributes(attributes);
  }

  Future<void> _reviewPlate(int index) async {
    if (index < 0 || index >= _photos.length) return;
    final original = index < _plateOriginals.length
        ? _plateOriginals[index]
        : null;
    final source = original ?? _photos[index];
    final choice = await showPlatePrivacySheet(context, image: source);
    if (!mounted || choice == null) return;
    setState(() {
      _photos[index] = choice.image;
      while (_plateOriginals.length < _photos.length) {
        _plateOriginals.add(null);
      }
      _plateOriginals[index] = choice.hidden ? source : null;
    });
  }
}

class _CategoryPickerSheet extends StatelessWidget {
  const _CategoryPickerSheet();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, scrollController) => CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            sliver: SliverToBoxAdapter(
              child: Text(
                context.l10n.addAdSelectCategory,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            sliver: SliverCategoryGrid(
              animate: false,
              hiddenSlugs: {AdCategory.digitalStores.slug},
              onSelected: (category) => Navigator.of(context).pop(category),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({
    required this.bytes,
    required this.onRemove,
    this.onPlate,
    this.plateKey,
  });

  final Uint8List bytes;
  final VoidCallback? onRemove;
  final VoidCallback? onPlate;
  final Key? plateKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: AppRadii.smAll,
          child: SizedBox(
            width: 96,
            height: 96,
            child: ListingWatermarkedPhoto(
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: (96 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                cacheHeight: (96 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: context.palette.silver50,
                  child: Icon(
                    Icons.image_outlined,
                    color: context.palette.silver300,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onPlate != null)
          PositionedDirectional(
            bottom: 2,
            start: 2,
            child: IconButton.filledTonal(
              key: plateKey,
              tooltip: context.l10n.platePrivacyTitle,
              visualDensity: VisualDensity.compact,
              onPressed: onPlate,
              icon: const Icon(Icons.privacy_tip_outlined, size: 16),
            ),
          ),
        PositionedDirectional(
          top: 2,
          end: 2,
          child: IconButton.filledTonal(
            tooltip: context.l10n.addAdRemoveMedia,
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 16),
          ),
        ),
      ],
    );
  }
}

class _VideoPreview extends StatelessWidget {
  const _VideoPreview({required this.label, required this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: context.palette.silver100),
      ),
      child: ListTile(
        leading: Icon(
          Icons.play_circle_outline,
          color: context.palette.graphite,
        ),
        title: Text(label),
        trailing: IconButton(
          tooltip: context.l10n.addAdRemoveMedia,
          onPressed: onRemove,
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
  }
}

