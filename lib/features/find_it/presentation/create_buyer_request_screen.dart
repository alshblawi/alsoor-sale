import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/http_image.dart';
import '../../add_ad/data/device_image_picker.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../../categories/domain/ad_category.dart';
import '../../categories/domain/ad_subcategory.dart';
import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_media.dart';
import '../domain/find_it_models.dart';
import 'find_it_messages.dart';
import 'find_it_widgets.dart';

class CreateBuyerRequestScreen extends StatefulWidget {
  const CreateBuyerRequestScreen({super.key, this.requestId});

  final String? requestId;

  @override
  State<CreateBuyerRequestScreen> createState() =>
      _CreateBuyerRequestScreenState();
}

class _CreateBuyerRequestScreenState extends State<CreateBuyerRequestScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _budget = TextEditingController();
  final _picker = ImagePicker();
  final String _clientRequestId = findItNewId();

  AdCategory? _category;
  String? _subcategorySlug;
  String? _extraSubcategoryLabel;
  String? _condition;
  late DateTime _expires = _endOfDay(
    DateTime.now().add(const Duration(days: 7)),
  );
  final List<FindItImageUpload> _newImages = [];
  List<FindItImage> _savedImages = const [];
  var _loading = false;
  var _submitting = false;
  Object? _loadError;
  String? _titleError;
  String? _descriptionError;
  String? _categoryError;
  String? _budgetError;
  String? _expiresError;
  String? _imageError;

  bool get _editing => widget.requestId != null && widget.requestId!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_editing) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final request = await AppScope.of(
        context,
      ).findItRepository.getRequest(widget.requestId!);
      if (!mounted) return;
      final me = AppScope.of(context).authController.account?.id;
      if (request.buyerId != me || !request.isOpen) {
        setState(() {
          _loading = false;
          _loadError = FindItFailure(
            request.buyerId == me
                ? FindItFailureKind.closed
                : FindItFailureKind.notFound,
          );
        });
        return;
      }
      final language = Localizations.localeOf(context).languageCode;
      setState(() {
        _title.text = request.title;
        _description.text = request.description;
        _budget.text = request.maxBudgetKwd == null
            ? ''
            : formatFindItKwd(request.maxBudgetKwd!);
        _condition = findItConditions.contains(request.condition)
            ? request.condition
            : null;
        _expires = request.expiresAt.toLocal();
        _category = AdCategory.fromSlug(request.categorySlug ?? '');
        _subcategorySlug = request.subcategorySlug;
        _extraSubcategoryLabel = request.categoryLabel(language);
        _savedImages = request.images;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  bool _validate() {
    final l10n = context.l10n;
    final title = _title.text.trim();
    final description = _description.text.trim();
    String? titleError;
    String? descriptionError;
    String? categoryError;
    String? budgetError;
    String? expiresError;
    if (title.length < 3 || title.length > 120) {
      titleError = l10n.findItTitleInvalid;
    }
    if (description.isEmpty || description.length > 5000) {
      descriptionError = l10n.findItDescriptionInvalid;
    }
    if (_category == null) categoryError = l10n.findItCategoryRequired;
    final budgetText = _budget.text.trim();
    if (budgetText.isNotEmpty) {
      final budget = num.tryParse(budgetText);
      final decimals = budgetText.contains('.')
          ? budgetText.split('.').last.length
          : 0;
      if (budget == null ||
          budget < 0 ||
          budget > 999999999.999 ||
          decimals > 3) {
        budgetError = l10n.findItInvalidBudget;
      }
    }
    if (!_expires.isAfter(DateTime.now())) {
      expiresError = l10n.findItExpiresRequired;
    }
    setState(() {
      _titleError = titleError;
      _descriptionError = descriptionError;
      _categoryError = categoryError;
      _budgetError = budgetError;
      _expiresError = expiresError;
    });
    return titleError == null &&
        descriptionError == null &&
        categoryError == null &&
        budgetError == null &&
        expiresError == null;
  }

  num? _budgetValue() {
    final text = _budget.text.trim();
    if (text.isEmpty) return null;
    return num.parse(text);
  }

  Future<void> _submit() async {
    if (_submitting || !_validate()) return;
    final category = _category;
    if (category == null) return;
    setState(() => _submitting = true);
    final repository = AppScope.of(context).findItRepository;
    final saved = await runFindIt(context, () async {
      if (_editing) {
        await repository.updateRequest(
          BuyerRequestUpdate(
            requestId: widget.requestId!,
            title: _title.text,
            description: _description.text,
            categorySlug: category.slug,
            subcategorySlug: _subcategorySlug,
            maxBudgetKwd: _budgetValue(),
            condition: _condition,
            expiresAt: _expires,
          ),
        );
      } else {
        await repository.createRequest(
          BuyerRequestDraft(
            title: _title.text,
            description: _description.text,
            categorySlug: category.slug,
            subcategorySlug: _subcategorySlug,
            maxBudgetKwd: _budgetValue(),
            condition: _condition,
            expiresAt: _expires,
            clientRequestId: _clientRequestId,
            images: List<FindItImageUpload>.of(_newImages),
          ),
        );
      }
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    if (saved) context.pop(true);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expires.isBefore(now) ? now : _expires,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _expires = _endOfDay(picked));
  }

  Future<void> _addPhotos(List<XFile> files) async {
    final l10n = context.l10n;
    final room = 10 - _savedImages.length - _newImages.length;
    if (room <= 0) {
      setState(() => _imageError = l10n.findItImageLimit);
      return;
    }
    ListingFieldIssue? issue;
    final accepted = <FindItImageUpload>[];
    for (final file in files.take(room)) {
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
        continue;
      }
      accepted.add(
        FindItImageUpload(bytes: image.bytes, mimeType: image.mimeType),
      );
    }
    if (files.length > room) issue ??= ListingFieldIssue.tooManyPhotos;
    if (_editing && accepted.isNotEmpty) {
      final repository = AppScope.of(context).findItRepository;
      for (final image in accepted) {
        final saved = await runFindIt(context, () async {
          final stored = await repository.addRequestImage(
            requestId: widget.requestId!,
            image: image,
            sortOrder: _savedImages.length,
          );
          if (!mounted) return;
          setState(() => _savedImages = [..._savedImages, stored]);
        });
        if (!saved || !mounted) return;
      }
    } else if (accepted.isNotEmpty) {
      setState(() => _newImages.addAll(accepted));
    }
    if (!mounted) return;
    setState(() {
      _imageError = issue == null
          ? null
          : context.l10n.listingFieldMessage(issue);
    });
  }

  Future<void> _pickGallery() async {
    final room = 10 - _savedImages.length - _newImages.length;
    if (room <= 0) {
      setState(() => _imageError = context.l10n.findItImageLimit);
      return;
    }
    try {
      final files = await pickListingGallery(picker: _picker, limit: room);
      if (!mounted || files.isEmpty) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      await _addPhotos(files);
    } catch (error) {
      if (!mounted) return;
      final issue = mediaSelectionIssue(error);
      setState(() {
        _imageError = issue == null
            ? context.l10n.findItImageRejected
            : context.l10n.listingFieldMessage(issue);
      });
    }
  }

  Future<void> _takePhoto() async {
    if (_savedImages.length + _newImages.length >= 10) {
      setState(() => _imageError = context.l10n.findItImageLimit);
      return;
    }
    try {
      final file = await pickListingCamera(picker: _picker);
      if (file == null || !mounted) return;
      await settleAfterMediaPicker();
      if (!mounted) return;
      await _addPhotos([file]);
    } catch (error) {
      if (!mounted) return;
      final issue = mediaSelectionIssue(error);
      setState(() {
        _imageError = issue == null
            ? context.l10n.findItImageRejected
            : context.l10n.listingFieldMessage(issue);
      });
    }
  }

  Future<void> _removeSaved(FindItImage image) async {
    final removed = await runFindIt(context, () async {
      await AppScope.of(context).findItRepository.removeRequestImage(image.id);
    });
    if (!removed || !mounted) return;
    setState(() {
      _savedImages = [
        for (final item in _savedImages)
          if (item.id != image.id) item,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = AppScope.of(context).authController;
    final returnPath = _editing
        ? AppRoutes.findItEditPath(widget.requestId!)
        : AppRoutes.findItCreate;
    return FindItSignedIn(
      returnPath: returnPath,
      child: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          if (auth.profile?.isRestricted == true) {
            return const FindItRestricted();
          }
          return Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: const AppBackButton(),
              title: Text(_editing ? l10n.findItEdit : l10n.findItCreate),
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadError != null
                ? FindItFailureView(failure: _loadError!, onRetry: _load)
                : _form(context),
          );
        },
      ),
    );
  }

  Widget _form(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final parent = _category;
    final children = parent == null
        ? const <AdSubcategory>[]
        : AdSubcategory.forParent(parent);
    return ListView(
      padding: context.contentPadding.copyWith(
        top: AppSpacing.lg,
        bottom: AppSpacing.xxl,
      ),
      children: [
        Text(l10n.findItSubtitle, textAlign: TextAlign.start),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          key: const Key('find-it-title'),
          controller: _title,
          textAlign: TextAlign.start,
          maxLength: 120,
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItTitleField,
            hintText: l10n.findItTitleHint,
            errorText: _titleError,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('find-it-description'),
          controller: _description,
          textAlign: TextAlign.start,
          minLines: 4,
          maxLines: 8,
          maxLength: 5000,
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItDescription,
            hintText: l10n.findItDescriptionHint,
            errorText: _descriptionError,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<AdCategory>(
          key: ValueKey('find-it-category-${_category?.slug}'),
          initialValue: _category,
          isExpanded: true,
          decoration: findItFieldDecoration(
            context,
          ).copyWith(labelText: l10n.findItCategory, errorText: _categoryError),
          hint: Text(l10n.findItSelectCategory),
          items: [
            for (final category in AdCategory.classified)
              DropdownMenuItem(
                value: category,
                child: Text(category.label(l10n)),
              ),
          ],
          onChanged: _submitting
              ? null
              : (value) => setState(() {
                  _category = value;
                  _subcategorySlug = null;
                  _extraSubcategoryLabel = null;
                  _categoryError = null;
                }),
        ),
        if (children.isNotEmpty || _subcategorySlug != null) ...[
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String?>(
            key: ValueKey(
              'find-it-subcategory-${parent?.slug}-$_subcategorySlug',
            ),
            initialValue: _subcategoryValue(children),
            isExpanded: true,
            decoration: findItFieldDecoration(
              context,
            ).copyWith(labelText: l10n.findItSubcategory),
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(l10n.findItSubcategoryAny),
              ),
              for (final item in children)
                DropdownMenuItem(
                  value: item.slug,
                  child: Text(item.labelFor(language)),
                ),
              if (_subcategorySlug != null &&
                  children.every((item) => item.slug != _subcategorySlug))
                DropdownMenuItem(
                  value: _subcategorySlug,
                  child: Text(_extraSubcategoryLabel ?? _subcategorySlug!),
                ),
            ],
            onChanged: _submitting
                ? null
                : (value) => setState(() => _subcategorySlug = value),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('find-it-budget'),
          controller: _budget,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItBudgetOptional,
            errorText: _budgetError,
            suffixText: l10n.findItKwd,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String?>(
          key: ValueKey('find-it-condition-$_condition'),
          initialValue: _condition,
          isExpanded: true,
          decoration: findItFieldDecoration(
            context,
          ).copyWith(labelText: l10n.findItCondition),
          items: [
            DropdownMenuItem(value: null, child: Text(l10n.findItConditionAny)),
            for (final value in findItConditions)
              DropdownMenuItem(
                value: value,
                child: Text(l10n.findItConditionLabel(value)),
              ),
          ],
          onChanged: _submitting
              ? null
              : (value) => setState(() => _condition = value),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.findItImages, textAlign: TextAlign.start),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final image in _savedImages) _savedPreview(image),
            for (var index = 0; index < _newImages.length; index++)
              _memoryPreview(index),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              key: const Key('find-it-add-photos'),
              onPressed: _submitting ? null : _pickGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l10n.findItAddPhotos),
            ),
            OutlinedButton.icon(
              onPressed: _submitting ? null : _takePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l10n.findItTakePhoto),
            ),
          ],
        ),
        if (_imageError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _imageError!,
            key: const Key('find-it-image-error'),
            style: TextStyle(color: context.palette.error),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          key: const Key('find-it-expires'),
          onPressed: _submitting ? null : _pickDate,
          icon: const Icon(Icons.event_rounded),
          label: Text(
            '${l10n.findItExpires}: ${findItWhen(context, _expires)}',
          ),
        ),
        if (_expiresError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _expiresError!,
            key: const Key('find-it-expires-error'),
            style: TextStyle(color: context.palette.error),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const Key('find-it-submit'),
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_editing ? l10n.findItSave : l10n.findItSubmit),
        ),
      ],
    );
  }

  String? _subcategoryValue(List<AdSubcategory> children) {
    final slug = _subcategorySlug;
    if (slug == null) return null;
    if (children.any((item) => item.slug == slug)) return slug;
    return slug;
  }

  Widget _savedPreview(FindItImage image) {
    final url = httpImageUrl(image.url);
    return _previewFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          url == null
              ? ColoredBox(
                  color: context.palette.surfaceMuted,
                  child: const Icon(Icons.image_outlined),
                )
              : Image.network(url, fit: BoxFit.cover),
          _removeButton(() => _removeSaved(image)),
        ],
      ),
    );
  }

  Widget _memoryPreview(int index) {
    final image = _newImages[index];
    return _previewFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(image.bytes, fit: BoxFit.cover),
          _removeButton(() => setState(() => _newImages.removeAt(index))),
        ],
      ),
    );
  }

  Widget _previewFrame({required Widget child}) {
    return ClipRRect(
      borderRadius: AppRadii.smAll,
      child: SizedBox(width: 88, height: 88, child: child),
    );
  }

  Widget _removeButton(VoidCallback onPressed) {
    return Align(
      alignment: AlignmentDirectional.topEnd,
      child: IconButton(
        tooltip: context.l10n.findItRemoveImage,
        onPressed: _submitting ? null : onPressed,
        icon: const Icon(Icons.close_rounded, size: 18),
      ),
    );
  }
}

DateTime _endOfDay(DateTime day) {
  return DateTime(day.year, day.month, day.day, 23, 59, 59);
}
