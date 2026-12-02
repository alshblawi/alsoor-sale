import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../add_ad/data/device_image_picker.dart';
import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_models.dart';
import '../domain/business_car_listing.dart';

/// The three optional fields used when a business owner adds or edits a car.
class BusinessCarFormScreen extends StatefulWidget {
  const BusinessCarFormScreen({
    super.key,
    required this.businessId,
    this.listingId,
  });

  final String businessId;
  final String? listingId;

  @override
  State<BusinessCarFormScreen> createState() => _BusinessCarFormScreenState();
}

class _BusinessCarFormScreenState extends State<BusinessCarFormScreen> {
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _picker = ImagePicker();
  final _added = <ListingImage>[];
  var _photos = const <BusinessCarPhoto>[];
  final _removed = <String>{};
  var _loading = false;
  var _loaded = false;
  var _busy = false;
  String? _error;

  bool get _editing =>
      widget.listingId != null && widget.listingId!.isNotEmpty;

  int get _keptPhotos =>
      _photos.where((photo) => !_removed.contains(photo.id)).length;

  @override
  void initState() {
    super.initState();
    _loading = _editing;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_editing && !_loaded) {
      _loaded = true;
      _load();
    }
  }

  @override
  void dispose() {
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final record = await AppScope.of(context).carBusinesses.loadCar(
            widget.listingId!,
          );
      if (!mounted) return;
      if (record == null) {
        setState(() {
          _loading = false;
          _error = 'forbidden';
        });
        return;
      }
      _price.text = record.priceText;
      _description.text = record.description;
      setState(() {
        _photos = record.photos;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = businessCarFailureCode(error);
      });
    }
  }

  Future<void> _pickPhotos() async {
    final room = ListingImage.maxCount - _keptPhotos - _added.length;
    if (room <= 0) {
      setState(() => _error = 'too_many_photos');
      return;
    }
    try {
      final files = await pickListingGallery(picker: _picker, limit: room);
      await settleAfterMediaPicker();
      if (!mounted || files.isEmpty) return;
      final images = <ListingImage>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        final mime = imageMime(bytes, name: file.name, reported: file.mimeType);
        final issue = ListingInput.imageIssue(
          byteLength: bytes.length,
          mimeType: mime,
        );
        if (issue != null) {
          setState(() {
            _error = issue == ListingFieldIssue.imageTooLarge
                ? 'image_too_large'
                : 'image_invalid';
          });
          return;
        }
        images.add(ListingImage(bytes: bytes, mimeType: mime!));
      }
      setState(() {
        _added.addAll(images);
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'image_invalid');
    }
  }

  Future<void> _publish() async {
    if (_busy) return;
    final issue = businessCarDraftIssue(
      price: _price.text,
      description: _description.text,
      existingPhotoCount: _keptPhotos,
      addedPhotoCount: _added.length,
      addedPhotos: _added,
    );
    if (issue != null) {
      setState(() => _error = issue);
      return;
    }
    _busy = true;
    setState(() => _error = null);
    final repository = AppScope.of(context).carBusinesses;
    try {
      if (_editing) {
        await repository.saveCar(
          listingId: widget.listingId!,
          price: _price.text,
          description: _description.text,
          addedPhotos: _added,
          removedPhotoIds: _removed.toList(),
        );
      } else {
        await repository.publishCar(
          businessId: widget.businessId,
          price: _price.text,
          description: _description.text,
          photos: _added,
        );
      }
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = businessCarFailureCode(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final ready = !_editing || (!_loading && _error != 'forbidden' && _photosReady);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(
          _editing
              ? (english ? 'Edit car' : 'تعديل السيارة')
              : (english ? 'Add a car' : 'أضف سيارة'),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !ready
              ? _Failure(
                  message: _message(_error, english),
                  onRetry: _editing
                      ? () {
                          setState(() {
                            _loading = true;
                            _error = null;
                          });
                          _load();
                        }
                      : null,
                  english: english,
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Text(
                      english ? 'Car photos (optional)' : 'صور السيارة (اختياري)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      key: const Key('business-car-photos'),
                      onPressed: _busy ? null : _pickPhotos,
                      child: Text(english ? 'Upload photos' : 'رفع الصور'),
                    ),
                    if (_keptPhotos + _added.length > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final photo in _photos)
                            if (!_removed.contains(photo.id))
                              _StoredPhoto(
                                photo: photo,
                                onRemove: _busy
                                    ? null
                                    : () => setState(
                                          () => _removed.add(photo.id),
                                        ),
                              ),
                          for (var index = 0; index < _added.length; index += 1)
                            _NewPhoto(
                              bytes: _added[index].bytes,
                              onRemove: _busy
                                  ? null
                                  : () => setState(() => _added.removeAt(index)),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      key: const Key('business-car-price'),
                      controller: _price,
                      enabled: !_busy,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: english ? 'Price (optional)' : 'السعر (اختياري)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      key: const Key('business-car-description'),
                      controller: _description,
                      enabled: !_busy,
                      minLines: 4,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: english
                            ? 'Description (optional)'
                            : 'الوصف (اختياري)',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        _message(_error, english),
                        key: const Key('business-car-error'),
                        style: TextStyle(color: context.palette.error),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      key: const Key('business-car-publish'),
                      onPressed: _busy ? null : _publish,
                      child: Text(
                        _busy
                            ? '…'
                            : _editing
                                ? (english ? 'Save' : 'حفظ')
                                : (english ? 'Publish advertisement' : 'نشر الإعلان'),
                      ),
                    ),
                  ],
                ),
    );
  }

  bool get _photosReady => _error == null || _photos.isNotEmpty || _price.text.isNotEmpty;

  String _message(String? code, bool english) {
    return switch (code) {
      'price_invalid' => english ? 'Enter a valid price.' : 'أدخل سعراً صحيحاً.',
      'description_invalid' =>
        english ? 'The description is too long.' : 'الوصف أطول من الحد المسموح.',
      'too_many_photos' =>
        english ? 'A car can have at most 5 photos.' : 'يمكن إضافة 5 صور كحد أقصى.',
      'image_too_large' =>
        english ? 'A photo is larger than 8 MB.' : 'إحدى الصور أكبر من 8 ميغابايت.',
      'image_invalid' =>
        english ? 'Use a JPEG, PNG, WebP, or HEIC photo.' : 'استخدم صورة JPEG أو PNG أو WebP أو HEIC.',
      'duplicate_listing' => english
          ? 'You already have a car with the same description.'
          : 'لديك إعلان سيارة بنفس الوصف.',
      'image_required' => english
          ? 'Publishing without a photo needs the latest database update.'
          : 'النشر بدون صورة يحتاج تحديث قاعدة البيانات.',
      'category_unavailable' => english
          ? 'This vehicle category is not available.'
          : 'تصنيف السيارة غير متاح.',
      'forbidden' => english
          ? 'This car could not be opened.'
          : 'تعذر فتح هذه السيارة.',
      'sign_in_required' => english ? 'Sign in to continue.' : 'سجّل الدخول للمتابعة.',
      _ when code != null && code.startsWith('diagnostic:') => english
          ? 'The advertisement could not be saved. ${code.substring(11)}'
          : 'تعذر حفظ الإعلان. ${code.substring(11)}',
      _ => english
          ? 'The advertisement could not be saved.'
          : 'تعذر حفظ الإعلان.',
    };
  }
}

class _Failure extends StatelessWidget {
  const _Failure({
    required this.message,
    required this.english,
    this.onRetry,
  });

  final String message;
  final bool english;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                key: const Key('business-car-retry'),
                onPressed: onRetry,
                child: Text(english ? 'Retry' : 'إعادة المحاولة'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StoredPhoto extends StatelessWidget {
  const _StoredPhoto({required this.photo, required this.onRemove});

  final BusinessCarPhoto photo;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return _PhotoFrame(
      buttonKey: Key('business-car-remove-${photo.id}'),
      onRemove: onRemove,
      child: Image.network(
        photo.url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
      ),
    );
  }
}

class _NewPhoto extends StatelessWidget {
  const _NewPhoto({required this.bytes, required this.onRemove});

  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return _PhotoFrame(
      onRemove: onRemove,
      child: Image.memory(bytes, fit: BoxFit.cover),
    );
  }
}

class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({
    required this.child,
    required this.onRemove,
    this.buttonKey,
  });

  final Widget child;
  final VoidCallback? onRemove;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: AppRadii.mdAll,
              child: child,
            ),
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IconButton(
              key: buttonKey,
              onPressed: onRemove,
              icon: const Icon(Icons.close),
              tooltip: 'حذف',
            ),
          ),
        ],
      ),
    );
  }
}
