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
import '../../account/domain/account_models.dart';
import '../../add_ad/data/device_image_picker.dart';
import '../../add_ad/presentation/listing_messages.dart';
import '../../listings/domain/listing_input.dart';
import '../../listings/domain/listing_media.dart';
import '../domain/find_it_models.dart';
import 'find_it_widgets.dart';

class CreateOfferScreen extends StatefulWidget {
  const CreateOfferScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<CreateOfferScreen> createState() => _CreateOfferScreenState();
}

class _CreateOfferScreenState extends State<CreateOfferScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _message = TextEditingController();
  final _price = TextEditingController();
  final _picker = ImagePicker();
  final String _clientOfferId = findItNewId();
  final List<FindItImageUpload> _images = [];

  BuyerRequest? _request;
  List<OwnedListing> _listings = const [];
  String? _listingId;
  var _loading = true;
  var _submitting = false;
  Object? _loadError;
  String? _titleError;
  String? _priceError;
  String? _imageError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _message.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final scope = AppScope.of(context);
      final request = await scope.findItRepository.getRequest(widget.requestId);
      if (!mounted) return;
      final me = scope.authController.account?.id;
      if (request.buyerId == me) {
        setState(() {
          _loading = false;
          _loadError = const FindItFailure(FindItFailureKind.ownRequest);
        });
        return;
      }
      if (!request.isOpen) {
        setState(() {
          _loading = false;
          _loadError = FindItFailure(
            request.status == BuyerRequestStatus.expired ||
                    !request.expiresAt.isAfter(DateTime.now())
                ? FindItFailureKind.expired
                : FindItFailureKind.closed,
          );
        });
        return;
      }
      List<OwnedListing> listings = const [];
      try {
        final mine = await scope.accountRepository.fetchMyListings();
        final now = DateTime.now();
        listings = [
          for (final item in mine)
            if (item.status == 'active' &&
                item.expiresAt != null &&
                item.expiresAt!.isAfter(now))
              item,
        ];
      } catch (_) {
        listings = const [];
      }
      if (!mounted) return;
      setState(() {
        _request = request;
        _listings = listings;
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
    final listing = _listingId?.trim() ?? '';
    String? titleError;
    String? priceError;
    if ((title.length < 3 || title.length > 120) && listing.isEmpty) {
      titleError = l10n.findItOfferTitleInvalid;
    } else if (title.length > 120) {
      titleError = l10n.findItOfferTitleInvalid;
    }
    final priceText = _price.text.trim();
    final price = num.tryParse(priceText);
    final decimals = priceText.contains('.')
        ? priceText.split('.').last.length
        : 0;
    if (priceText.isEmpty ||
        price == null ||
        price < 0 ||
        price > 999999999.999 ||
        decimals > 3) {
      priceError = l10n.findItPriceRequired;
    }
    setState(() {
      _titleError = titleError;
      _priceError = priceError;
    });
    return titleError == null && priceError == null;
  }

  Future<void> _submit() async {
    if (_submitting || !_validate()) return;
    setState(() => _submitting = true);
    final saved = await runFindIt(context, () async {
      await AppScope.of(context).findItRepository.createOffer(
        BuyerOfferDraft(
          requestId: widget.requestId,
          priceKwd: num.parse(_price.text.trim()),
          title: _title.text.trim(),
          description: _description.text,
          message: _message.text,
          listingId: _listingId,
          clientOfferId: _clientOfferId,
          images: List<FindItImageUpload>.of(_images),
        ),
      );
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    if (saved) context.pop(true);
  }

  void _applyListing(String? id) {
    OwnedListing? listing;
    for (final item in _listings) {
      if (item.id == id) listing = item;
    }
    setState(() {
      _listingId = id;
      if (listing == null) return;
      if (_title.text.trim().isEmpty) _title.text = listing.title;
      final price = listing.priceKwd;
      if (price != null && _price.text.trim().isEmpty) {
        _price.text = formatFindItKwd(price);
      }
    });
  }

  Future<void> _addPhotos(List<XFile> files) async {
    final room = 10 - _images.length;
    if (room <= 0) {
      setState(() => _imageError = context.l10n.findItImageLimit);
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
      final image = prepared.image;
      if (prepared.issue != null || image == null) {
        issue = prepared.issue ?? ListingFieldIssue.imageType;
        continue;
      }
      accepted.add(
        FindItImageUpload(bytes: image.bytes, mimeType: image.mimeType),
      );
    }
    if (!mounted) return;
    setState(() {
      _images.addAll(accepted);
      _imageError = issue == null
          ? null
          : context.l10n.listingFieldMessage(issue);
    });
  }

  Future<void> _pickGallery() async {
    final room = 10 - _images.length;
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = AppScope.of(context).authController;
    return FindItSignedIn(
      returnPath: AppRoutes.findItOfferPath(widget.requestId),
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
              title: Text(_request?.title ?? l10n.findItMakeOffer),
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
    return ListView(
      padding: context.contentPadding.copyWith(
        top: AppSpacing.lg,
        bottom: AppSpacing.xxl,
      ),
      children: [
        if (_listings.isNotEmpty) ...[
          DropdownButtonFormField<String?>(
            key: ValueKey('find-it-offer-listing-$_listingId'),
            initialValue: _listingId,
            isExpanded: true,
            decoration: findItFieldDecoration(
              context,
            ).copyWith(labelText: l10n.findItOfferListing),
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(l10n.findItOfferListingNone),
              ),
              for (final listing in _listings)
                DropdownMenuItem(
                  value: listing.id,
                  child: Text(
                    listing.priceKwd == null
                        ? listing.title
                        : '${listing.title} · ${formatFindItKwd(listing.priceKwd!)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: _submitting ? null : _applyListing,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        TextField(
          key: const Key('find-it-offer-title'),
          controller: _title,
          textAlign: TextAlign.start,
          maxLength: 120,
          decoration: findItFieldDecoration(
            context,
          ).copyWith(labelText: l10n.findItOfferTitle, errorText: _titleError),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('find-it-offer-price'),
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItOfferPrice,
            errorText: _priceError,
            suffixText: l10n.findItKwd,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('find-it-offer-description'),
          controller: _description,
          textAlign: TextAlign.start,
          minLines: 3,
          maxLines: 6,
          maxLength: 5000,
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItOfferDescription,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('find-it-offer-message'),
          controller: _message,
          textAlign: TextAlign.start,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          decoration: findItFieldDecoration(context).copyWith(
            labelText: l10n.findItOfferMessage,
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: _submitting ? null : _pickGallery,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(l10n.findItAddPhotos),
        ),
        if (_images.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (var index = 0; index < _images.length; index++)
                ClipRRect(
                  borderRadius: AppRadii.smAll,
                  child: SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_images[index].bytes, fit: BoxFit.cover),
                        Align(
                          alignment: AlignmentDirectional.topEnd,
                          child: IconButton(
                            tooltip: l10n.findItRemoveImage,
                            onPressed: () =>
                                setState(() => _images.removeAt(index)),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (_imageError != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(_imageError!, style: TextStyle(color: context.palette.error)),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const Key('find-it-offer-submit'),
          onPressed: _submitting ? null : _submit,
          child: Text(l10n.findItOfferSubmit),
        ),
      ],
    );
  }
}
