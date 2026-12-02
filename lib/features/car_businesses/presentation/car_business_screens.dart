import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/admin/administrator_directory.dart';
import '../../../core/di/app_scope.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../routing/app_routes.dart';
import '../../../routing/category_back.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../add_ad/data/device_image_picker.dart';
import '../../listings/domain/listing_input.dart';
import '../domain/car_business.dart';
import 'business_profile_view.dart';

class CarBusinessDirectoryScreen extends StatefulWidget {
  const CarBusinessDirectoryScreen({super.key, required this.kind});

  final CarBusinessKind kind;

  @override
  State<CarBusinessDirectoryScreen> createState() =>
      _CarBusinessDirectoryScreenState();
}

class _CarBusinessDirectoryScreenState
    extends State<CarBusinessDirectoryScreen> {
  final _query = TextEditingController();
  List<CarBusiness> _visible = const [];
  Object? _error;
  var _loaded = false;
  var _current = false;
  var _started = false;
  var _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    final opened = current && !_current;
    _current = current;
    if (!_started || opened) {
      _started = true;
      _reload();
    }
  }

  @override
  void didUpdateWidget(covariant CarBusinessDirectoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) {
      _visible = const [];
      _loaded = false;
      _error = null;
      _reload();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _reload() {
    final request = ++_request;
    final repository = AppScope.of(context).carBusinesses;
    final query = _query.text;
    () async {
      try {
        final rows = await repository.list(kind: widget.kind, query: query);
        if (!mounted || request != _request) return;
        setState(() {
          _visible = rows;
          _error = null;
          _loaded = true;
        });
      } catch (error) {
        if (!mounted || request != _request) return;
        setState(() {
          _error = error;
          _loaded = true;
        });
      }
    }();
  }

  void _search() => _reload();

  @override
  Widget build(BuildContext context) {
    final copy = CarBusinessCopy.of(
      Localizations.localeOf(context).languageCode,
    );
    final title = switch (widget.kind) {
      CarBusinessKind.agency => copy.agencies,
      CarBusinessKind.rental => copy.rentals,
      CarBusinessKind.dealership => copy.dealerships,
    };
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(title),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: context.contentPadding.copyWith(
            top: AppSpacing.lg,
            bottom: AppSpacing.xxxl,
          ),
          children: [
            TextField(
              key: const Key('car-business-search'),
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: copy.search,
                prefixIcon: const Icon(Icons.search),
              ),
              onSubmitted: (_) => _search(),
            ),
            if (widget.kind == CarBusinessKind.rental) ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => pushCategoryLevel(
                    context,
                    AppRoutes.categoryFeed(
                      'vehicles',
                      subcategory: 'vehicles-rentals',
                    ),
                  ),
                  child: Text(copy.rental),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (!_loaded && _visible.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (_error != null && _visible.isEmpty)
              Text('$_error', style: TextStyle(color: context.palette.error))
            else if (_visible.isEmpty)
              Text(copy.empty, key: const Key('car-business-directory'))
            else ...[
              if (_error != null)
                Text('$_error', style: TextStyle(color: context.palette.error)),
              _DirectoryGrid(businesses: _visible, official: copy.official),
            ],
          ],
        ),
      ),
    );
  }
}

class _DirectoryGrid extends StatelessWidget {
  const _DirectoryGrid({required this.businesses, required this.official});

  final List<CarBusiness> businesses;
  final String official;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: businesses.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.86,
          ),
          itemBuilder: (context, index) {
            final business = businesses[index];
            return _BusinessCard(
              business: business,
              badge: business.kind == CarBusinessKind.agency ? official : null,
              onTap: () => context.push(
                AppRoutes.carBusiness(
                  CarBusiness.kindName(business.kind),
                  business.slug,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class CarBusinessProfileScreen extends StatelessWidget {
  const CarBusinessProfileScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context).carBusinesses;
    final copy = CarBusinessCopy.of(
      Localizations.localeOf(context).languageCode,
    );
    return FutureBuilder<CarBusiness?>(
      future: repository.bySlug(slug),
      builder: (context, snapshot) {
        final business = snapshot.data;
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (business == null || !business.isPublic) {
          final viewer = AppScope.of(context).authController.account?.id;
          if (business == null || business.ownerId != viewer) {
            return Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: false,
                leading: const AppBackButton(),
              ),
              body: Center(child: Text(copy.notFound)),
            );
          }
        }
        final shown = business;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: const AppBackButton(),
            title: Text(
              shown.publicName(Localizations.localeOf(context).languageCode),
            ),
          ),
          body: FutureBuilder<List<CarBusinessListing>>(
            future: repository.cars(
              shown.id,
              owner:
                  shown.ownerId ==
                  AppScope.of(context).authController.account?.id,
            ),
            builder: (context, cars) {
              final list = cars.data ?? const <CarBusinessListing>[];
              final carsFailed =
                  cars.connectionState == ConnectionState.done && cars.hasError;
              return ListView(
                padding: context.contentPadding.copyWith(
                  top: AppSpacing.lg,
                  bottom: AppSpacing.xxxl,
                ),
                children: [
                  BusinessProfileHeader(
                    business: shown,
                    official: copy.official,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (carsFailed)
                    Text(
                      '${cars.error}',
                      style: TextStyle(color: context.palette.error),
                    )
                  else if (cars.connectionState != ConnectionState.done)
                    const Center(child: CircularProgressIndicator())
                  else if (list.isEmpty)
                    Text(copy.profileEmpty)
                  else
                    BusinessCarGrid(
                      cars: list,
                      onOpen: (car) =>
                          context.push(AppRoutes.listingPath(car.id)),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class CarBusinessManageScreen extends StatefulWidget {
  const CarBusinessManageScreen({
    super.key,
    this.businessId,
    this.creating = false,
  });

  final String? businessId;
  final bool creating;

  @override
  State<CarBusinessManageScreen> createState() =>
      _CarBusinessManageScreenState();
}

class _CarBusinessManageScreenState extends State<CarBusinessManageScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  final _owner = TextEditingController();
  CarBusinessKind _kind = CarBusinessKind.dealership;
  CarBusiness? _existing;
  CarBusinessEditDraft? _baseline;
  List<CarBusiness> _owned = const [];
  Uint8List? _logo;
  String? _logoMime;
  var _removeLogo = false;
  var _started = false;
  var _current = false;
  var _loaded = false;
  var _busy = false;
  var _saving = false;
  var _leaving = false;
  var _applying = false;
  var _request = 0;
  Object? _loadError;
  Object? _carsError;
  String? _message;
  List<CarBusinessListing> _cars = const [];

  @override
  void initState() {
    super.initState();
    for (final controller in [_name, _description, _phone, _location]) {
      controller.addListener(_onEdit);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    final opened = current && !_current;
    _current = current;
    if (!_started || opened) {
      final first = !_started;
      _started = true;
      _load(keepEdits: !first);
    }
  }

  void _onEdit() {
    if (_applying || !mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _phone.dispose();
    _location.dispose();
    _owner.dispose();
    super.dispose();
  }

  CarBusinessEditDraft _draft() {
    return CarBusinessEditDraft(
      name: _name.text,
      description: _description.text,
      phone: _phone.text,
      location: _location.text,
      removeLogo: _removeLogo,
      replaceLogo: _logo != null,
    );
  }

  bool get _dirty {
    final baseline = _baseline;
    if (baseline == null) return false;
    return carBusinessEditDirty(loaded: baseline, edited: _draft());
  }

  void _applyBusiness(CarBusiness mine) {
    _applying = true;
    _name.text = mine.displayName;
    _description.text = mine.description;
    _phone.text = localCarBusinessPhone(mine.phone) ?? '';
    _location.text = mine.location ?? '';
    _kind = mine.kind;
    _logo = null;
    _logoMime = null;
    _removeLogo = false;
    _baseline = _draft();
    _applying = false;
  }

  Future<void> _load({bool keepEdits = false}) async {
    final request = ++_request;
    final repository = AppScope.of(context).carBusinesses;
    if (!keepEdits && _loaded && mounted) {
      setState(() {
        _loaded = false;
        _loadError = null;
      });
    }
    try {
      final owned = await repository.owned();
      if (!mounted || request != _request) return;
      CarBusiness? mine;
      if (!widget.creating) {
        for (final business in owned) {
          if (business.id == widget.businessId) mine = business;
        }
        mine ??= widget.businessId == null && owned.length == 1
            ? owned.first
            : null;
      }
      List<CarBusinessListing> cars = const [];
      Object? carsError;
      if (mine != null) {
        try {
          cars = await repository.cars(mine.id, owner: true);
        } catch (error) {
          carsError = error;
        }
      }
      if (!mounted || request != _request) return;
      final preserve = keepEdits && _dirty;
      if (mine != null && !preserve) _applyBusiness(mine);
      setState(() {
        _owned = owned;
        _existing = mine;
        _cars = cars;
        _carsError = carsError;
        _loaded = true;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _loadError = error;
        if (!keepEdits || _existing == null) _loaded = true;
      });
    }
  }

  Future<void> _pickLogo() async {
    if (_busy) return;
    final language = Localizations.localeOf(context).languageCode;
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        requestFullMetadata: false,
      );
      await settleAfterMediaPicker();
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final mime = imageMime(bytes, name: file.name, reported: file.mimeType);
      if (mime != 'image/jpeg' && mime != 'image/png' && mime != 'image/webp') {
        setState(() => _message = carBusinessSaveError('logo_type', language));
        return;
      }
      if (bytes.length > 8388608) {
        setState(
          () => _message = carBusinessSaveError('logo_too_large', language),
        );
        return;
      }
      if (!mounted) return;
      setState(() {
        _logo = bytes;
        _logoMime = mime;
        _removeLogo = false;
        _message = null;
      });
    } catch (error) {
      if (!mounted) return;
      final issue = mediaSelectionIssue(error);
      setState(() {
        _message = issue == null
            ? null
            : carBusinessSaveError('logo_type', language);
      });
    }
  }

  Future<void> _confirmRemoveLogo() async {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          english
              ? 'Remove the logo from this business?'
              : 'حذف الشعار من هذا النشاط؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(english ? 'Remove logo' : 'حذف الشعار'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _removeLogo = true;
      _logo = null;
      _logoMime = null;
    });
  }

  Future<bool> _confirmLeave() async {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(
          english
              ? 'Leave without saving these changes?'
              : 'مغادرة الصفحة بدون حفظ هذه التغييرات؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(english ? 'Leave' : 'مغادرة'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  Future<void> _save() async {
    if (_saving || _busy || !_loaded || _loadError != null && _existing == null) {
      return;
    }
    final language = Localizations.localeOf(context).languageCode;
    final creating = _existing == null;
    final assignOwner = AdministratorDirectory.isAdministrator(
      AppScope.of(context).authController.account?.id,
    );
    if (!creating && _name.text.trim().length < 2) {
      setState(() {
        _message = language == 'en'
            ? 'Enter the business name.'
            : 'أدخل اسم النشاط.';
      });
      return;
    }
    final businesses = AppScope.of(context).carBusinesses;
    final baseline = _baseline;
    CarBusinessEditPatch? patch;
    if (!creating) {
      if (baseline == null) return;
      try {
        patch = carBusinessEditPatch(loaded: baseline, edited: _draft());
      } on StateError catch (error) {
        setState(() => _message = carBusinessSaveError(error, language));
        return;
      }
    }
    _saving = true;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      String? ownerId;
      if (assignOwner && creating) {
        final match = await businesses.lookupOwner(_owner.text);
        if (match == null) {
          throw StateError('owner_not_found');
        }
        ownerId = match.id;
      }
      final saved = await businesses.save(
        kind: _existing?.kind ?? _kind,
        name: creating ? CarBusiness.unfinishedName : _name.text,
        description: creating ? '' : _description.text,
        phone: creating ? null : _phone.text,
        location: creating ? null : _location.text,
        ownerQuery: assignOwner && creating ? ownerId : null,
        id: _existing?.id,
        create: creating,
        logoBytes: creating ? null : _logo,
        logoMimeType: _logoMime,
        patch: patch,
        removeLogo: patch?.removeLogo ?? false,
      );
      if (saved.id.isEmpty) throw StateError('save_failed');
      if (creating && assignOwner) {
        if (!mounted) return;
        context.pop(saved.kind);
        return;
      }
      List<CarBusinessListing> cars = _cars;
      Object? carsError;
      try {
        cars = await businesses.cars(saved.id, owner: true);
      } catch (error) {
        carsError = error;
      }
      if (!mounted) return;
      setState(() {
        _existing = saved;
        _cars = cars;
        _carsError = carsError;
        if (!creating) _applyBusiness(saved);
        _message = creating
            ? createdCarBusinessMessage(saved.kind, language)
            : (language == 'en'
                  ? 'Business details saved.'
                  : 'تم حفظ بيانات النشاط.');
      });
    } on CarBusinessLogoException catch (error) {
      if (!mounted) return;
      setState(() {
        _existing = error.business;
        _message = carBusinessSaveError(error, language);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = carBusinessSaveError(error, language));
    } finally {
      _saving = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(CarBusinessListing car) async {
    final copy = CarBusinessCopy.of(
      Localizations.localeOf(context).languageCode,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(copy.deleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AppScope.of(context).carBusinesses.deleteCar(car.id);
    if (!mounted) return;
    setState(
      () => _cars = [
        for (final item in _cars)
          if (item.id != car.id) item,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final english = language == 'en';
    final copy = CarBusinessCopy.of(language);
    final auth = AppScope.of(context).authController;
    final signedIn = auth.isSignedIn;
    final admin = AdministratorDirectory.isAdministrator(auth.account?.id);
    final waiting = !widget.creating && !_loaded && _loadError == null;
    final failed = !widget.creating && _loadError != null && _existing == null;
    final listing =
        !widget.creating &&
        _loaded &&
        _existing == null &&
        _owned.isNotEmpty &&
        _loadError == null;
    final title =
        _existing?.managementTitle(language) ??
        (english ? 'Create a car business' : 'إنشاء نشاط سيارات');
    return PopScope(
      canPop: !_dirty || _leaving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !_dirty || _leaving) return;
        final leave = await _confirmLeave();
        if (!leave || !mounted) return;
        setState(() => _leaving = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: const AppBackButton(),
          title: Text(title),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: context.contentPadding.copyWith(
              top: AppSpacing.lg,
              bottom: AppSpacing.xxxl,
            ),
            children: [
              if (!signedIn)
                Text(copy.signIn)
              else if (waiting)
                const Center(child: CircularProgressIndicator())
              else if (failed) ...[
                Text(
                  english
                      ? 'The business details could not be loaded.'
                      : 'تعذر تحميل بيانات النشاط.',
                  key: const Key('car-business-load-error'),
                ),
                TextButton(
                  key: const Key('car-business-retry'),
                  onPressed: () => _load(),
                  child: Text(english ? 'Retry' : 'إعادة المحاولة'),
                ),
              ] else if (listing) ...[
                for (final business in _owned)
                  ListTile(
                    key: Key('owned-business-${business.id}'),
                    title: Text(
                      business.displayName.isEmpty
                          ? business.managementTitle(language)
                          : business.displayName,
                    ),
                    subtitle: Text(business.managementTitle(language)),
                    onTap: () => context.push(
                      '${AppRoutes.carBusinessManage}?id=${business.id}',
                    ),
                  ),
              ] else if (!admin && _existing == null)
                Text(copy.companyRequired)
              else if (admin && _existing == null) ...[
                SegmentedButton<CarBusinessKind>(
                  key: const Key('car-business-kind'),
                  segments: [
                    ButtonSegment(
                      value: CarBusinessKind.dealership,
                      label: Text(copy.dealership),
                    ),
                    ButtonSegment(
                      value: CarBusinessKind.agency,
                      label: Text(copy.agency),
                    ),
                    ButtonSegment(
                      value: CarBusinessKind.rental,
                      label: Text(copy.rental),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: _busy
                      ? null
                      : (value) => setState(() => _kind = value.first),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const Key('car-business-owner'),
                  controller: _owner,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: english
                        ? 'Owner profile number'
                        : 'رقم المستخدم الظاهر في الملف',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_message != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(_message!, key: const Key('car-business-message')),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  key: const Key('car-business-save'),
                  onPressed: _busy || _owner.text.trim().isEmpty ? null : _save,
                  child: Text(_busy ? '…' : (english ? 'Create' : 'إنشاء')),
                ),
              ] else ...[
                Center(
                  child: _BusinessLogo(
                    bytes: _logo,
                    url: _removeLogo ? null : _existing?.logoUrl,
                    onTap: _busy ? null : _pickLogo,
                  ),
                ),
                if ((_existing?.logoUrl != null || _logo != null) &&
                    !_removeLogo)
                  TextButton(
                    key: const Key('car-business-remove-logo'),
                    onPressed: _busy ? null : _confirmRemoveLogo,
                    child: Text(english ? 'Remove logo' : 'حذف الشعار'),
                  ),
                if (_removeLogo)
                  Text(
                    english
                        ? 'The logo will be removed when you save.'
                        : 'سيُحذف الشعار عند الحفظ.',
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _existing?.displayName.isNotEmpty == true
                      ? _existing!.displayName
                      : (english ? 'Business name' : 'اسم النشاط'),
                  key: const Key('car-business-heading'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (_existing?.status == 'suspended') ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    english
                        ? 'This business is suspended.'
                        : 'هذا النشاط موقوف.',
                  ),
                ],
                if (_existing?.kind == CarBusinessKind.agency) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(_approval(copy, _existing!.approval)),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _sectionTitle(english, _existing?.kind ?? _kind),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('car-business-name'),
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: english ? 'Business name *' : 'اسم النشاط *',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('car-business-phone'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: english
                        ? 'Phone (optional)'
                        : 'رقم الهاتف (اختياري)',
                    hintText: '12345678',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('car-business-location'),
                  controller: _location,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: english
                        ? 'Location (optional)'
                        : 'الموقع (اختياري)',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('car-business-description'),
                  controller: _description,
                  minLines: 3,
                  maxLines: 6,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    labelText: english
                        ? 'Short description (optional)'
                        : 'نبذة قصيرة (اختياري)',
                  ),
                ),
                if (_message != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(_message!, key: const Key('car-business-message')),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  key: const Key('car-business-save'),
                  onPressed: _busy || !_loaded ? null : _save,
                  child: Text(_busy ? '…' : copy.save),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.tonal(
                  key: const Key('car-business-add'),
                  onPressed: _existing == null
                      ? null
                      : () async {
                          final changed = await context.push<bool>(
                            AppRoutes.businessCarPath(
                              businessId: _existing!.id,
                            ),
                          );
                          if (changed == true && mounted) {
                            await _load(keepEdits: true);
                          }
                        },
                  child: Text(english ? 'Add a car' : 'أضف سيارة'),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _carsTitle(english, _existing?.kind ?? _kind),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_carsError != null)
                  Text(
                    '$_carsError',
                    style: TextStyle(color: context.palette.error),
                  )
                else if (_cars.isEmpty)
                  Text(
                    english
                        ? 'No cars have been added yet.'
                        : 'لم تُضف سيارات بعد.',
                    key: const Key('car-business-empty'),
                  )
                else
                  for (final car in _cars) ...[
                    BusinessCarAdCard(
                      car: car,
                      onTap: () => context.push(AppRoutes.listingPath(car.id)),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: _existing == null
                              ? null
                              : () async {
                                  final changed = await context.push<bool>(
                                    AppRoutes.businessCarPath(
                                      businessId: _existing!.id,
                                      listingId: car.id,
                                    ),
                                  );
                                  if (changed == true && mounted) {
                                    await _load(keepEdits: true);
                                  }
                                },
                          child: Text(copy.edit),
                        ),
                        TextButton(
                          onPressed: () => _delete(car),
                          child: Text(copy.delete),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _sectionTitle(bool english, CarBusinessKind kind) {
    if (english) {
      return switch (kind) {
        CarBusinessKind.agency => 'Edit agency details',
        CarBusinessKind.rental => 'Edit rental office details',
        CarBusinessKind.dealership => 'Edit dealership details',
      };
    }
    return switch (kind) {
      CarBusinessKind.agency => 'تعديل بيانات الوكالة',
      CarBusinessKind.rental => 'تعديل بيانات مكتب التأجير',
      CarBusinessKind.dealership => 'تعديل بيانات المكتب',
    };
  }

  String _carsTitle(bool english, CarBusinessKind kind) {
    if (english) {
      return switch (kind) {
        CarBusinessKind.agency => 'Agency cars',
        CarBusinessKind.rental => 'Rental office cars',
        CarBusinessKind.dealership => 'Dealership cars',
      };
    }
    return switch (kind) {
      CarBusinessKind.agency => 'سيارات الوكالة',
      CarBusinessKind.rental => 'سيارات مكتب التأجير',
      CarBusinessKind.dealership => 'سيارات المكتب',
    };
  }

  String _approval(CarBusinessCopy copy, CarBusinessApproval approval) {
    return switch (approval) {
      CarBusinessApproval.approved => copy.approved,
      CarBusinessApproval.rejected => copy.rejected,
      _ => copy.pending,
    };
  }
}

class CarBusinessReviewScreen extends StatefulWidget {
  const CarBusinessReviewScreen({super.key});

  @override
  State<CarBusinessReviewScreen> createState() =>
      _CarBusinessReviewScreenState();
}

class _CarBusinessReviewScreenState extends State<CarBusinessReviewScreen> {
  Future<List<CarBusiness>>? _load;
  String? _notice;
  String? _error;
  String? _busyId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load ??= AppScope.of(context).carBusinesses.adminDirectory();
  }

  Future<void> _reload() async {
    final next = AppScope.of(context).carBusinesses.adminDirectory();
    setState(() => _load = next);
    await next;
  }

  Future<void> _decide(CarBusiness business, String decision) async {
    await AppScope.of(
      context,
    ).carBusinesses.review(id: business.id, decision: decision);
    if (!mounted) return;
    await _reload();
  }

  Future<void> _remove(CarBusiness business) async {
    if (_busyId != null) return;
    final english = Localizations.localeOf(context).languageCode == 'en';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(english ? 'Confirm business removal' : 'تأكيد حذف النشاط'),
        content: Text(
          english
              ? 'Are you sure you want to remove this business? It will leave the dealership, agency, and rental directories. This user\'s car advertisements will not be deleted.'
              : 'هل أنت متأكد من حذف هذا النشاط؟ سيتم إزالته من قوائم المكاتب والوكالات، ولن يتم حذف إعلانات السيارات الخاصة بالمستخدم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(english ? 'Cancel' : 'إلغاء'),
          ),
          TextButton(
            key: const Key('car-business-delete-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(english ? 'Confirm removal' : 'تأكيد الحذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busyId != null) return;
    setState(() {
      _busyId = business.id;
      _error = null;
    });
    try {
      await AppScope.of(context).carBusinesses.deleteBusiness(business.id);
      if (!mounted) return;
      setState(() {
        _notice = english
            ? 'The business was removed.'
            : 'تم حذف النشاط بنجاح';
      });
      await _reload();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = english
            ? 'The business could not be deleted. Please try again.'
            : 'تعذر حذف النشاط، يرجى المحاولة مرة أخرى.';
      });
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _restore(CarBusiness business) async {
    if (_busyId != null) return;
    final english = Localizations.localeOf(context).languageCode == 'en';
    setState(() {
      _busyId = business.id;
      _error = null;
    });
    try {
      await AppScope.of(context).carBusinesses.restoreBusiness(business.id);
      if (!mounted) return;
      setState(() {
        _notice = english ? 'The business was restored.' : 'تم استعادة النشاط';
      });
      await _reload();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = english
            ? 'The business could not be restored. Please try again.'
            : 'تعذر استعادة النشاط، يرجى المحاولة مرة أخرى.';
      });
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = CarBusinessCopy.of(
      Localizations.localeOf(context).languageCode,
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(
          Localizations.localeOf(context).languageCode == 'en'
              ? 'Dealerships and agencies'
              : 'إدارة مكاتب ووكالات السيارات',
        ),
      ),
      body: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: FilledButton(
                onPressed: () async {
                  final kind = await context.push<CarBusinessKind>(
                    '${AppRoutes.carBusinessManage}?create=1',
                  );
                  if (!mounted) return;
                  if (kind != null) {
                    setState(() {
                      _notice = createdCarBusinessMessage(
                        kind,
                        Localizations.localeOf(context).languageCode,
                      );
                    });
                  }
                  await _reload();
                },
                child: Text(
                  Localizations.localeOf(context).languageCode == 'en'
                      ? 'Add dealership, rental office, or agency'
                      : 'إضافة مكتب أو تأجير أو وكالة',
                ),
              ),
            ),
          ),
          if (_notice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Text(_notice!, key: const Key('car-business-created')),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Text(_error!, key: const Key('car-business-delete-error')),
            ),
          Expanded(
            child: FutureBuilder<List<CarBusiness>>(
              future: _load,
              builder: (context, snapshot) {
                final rows = snapshot.data ?? const <CarBusiness>[];
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (rows.isEmpty) return Center(child: Text(copy.empty));
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    for (final business in rows) ...[
                      ListTile(
                        leading: _Logo(url: business.logoUrl, size: 48),
                        title: Text(
                          business.displayName.isEmpty
                              ? business.managementTitle(
                                  Localizations.localeOf(context).languageCode,
                                )
                              : business.displayName,
                        ),
                        subtitle: Text(
                          _businessSummary(
                            business,
                            Localizations.localeOf(context).languageCode,
                          ),
                        ),
                      ),
                      if (business.kind == CarBusinessKind.agency &&
                          business.approval == CarBusinessApproval.pending &&
                          business.deletedAt == null)
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => _decide(business, 'approved'),
                              child: Text(copy.approve),
                            ),
                            TextButton(
                              onPressed: () => _decide(business, 'rejected'),
                              child: Text(copy.reject),
                            ),
                          ],
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: business.deletedAt == null
                            ? TextButton(
                                key: Key('car-business-delete-${business.id}'),
                                onPressed: _busyId == null
                                    ? () => _remove(business)
                                    : null,
                                child: Text(
                                  Localizations.localeOf(context).languageCode ==
                                          'en'
                                      ? 'Delete business'
                                      : 'حذف النشاط',
                                ),
                              )
                            : TextButton(
                                key: Key('car-business-restore-${business.id}'),
                                onPressed: _busyId == null
                                    ? () => _restore(business)
                                    : null,
                                child: Text(
                                  Localizations.localeOf(context).languageCode ==
                                          'en'
                                      ? 'Restore business'
                                      : 'استعادة النشاط',
                                ),
                              ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _businessSummary(CarBusiness business, String languageCode) {
  final english = languageCode == 'en';
  final kind = switch (business.kind) {
    CarBusinessKind.dealership => english ? 'Dealership' : 'مكتب سيارات',
    CarBusinessKind.rental => english ? 'Rental office' : 'مكتب تأجير سيارات',
    CarBusinessKind.agency => english ? 'Official agency' : 'وكالة سيارات',
  };
  final approval = business.kind == CarBusinessKind.agency
      ? ' · ${business.approval.name}'
      : '';
  final owner = business.ownerNumber == null
      ? ''
      : (english
            ? ' · Owner ${business.ownerNumber}'
            : ' · المالك ${business.ownerNumber}');
  return '$kind · ${business.status}$approval$owner';
}

class _BusinessCard extends StatelessWidget {
  const _BusinessCard({
    required this.business,
    required this.onTap,
    this.badge,
  });

  final CarBusiness business;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        key: Key('car-business-${business.slug}'),
        borderRadius: AppRadii.lgAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            children: [
              _Logo(url: business.logoUrl, size: 72),
              const SizedBox(height: AppSpacing.sm),
              Text(
                business.publicName(
                  Localizations.localeOf(context).languageCode,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (badge != null)
                Text(
                  badge!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.palette.accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BusinessLogo extends StatelessWidget {
  const _BusinessLogo({this.bytes, this.url, this.onTap});

  final Uint8List? bytes;
  final String? url;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final child = bytes != null
        ? Image.memory(bytes!, fit: BoxFit.contain)
        : _Logo(url: url, size: 96);
    return Semantics(
      button: true,
      label: english ? 'Business logo' : 'شعار النشاط',
      child: SizedBox(
        width: 96,
        height: 96,
        child: Stack(
          children: [
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('car-business-logo'),
                  onTap: onTap,
                  child: child,
                ),
              ),
            ),
            PositionedDirectional(
              bottom: 0,
              end: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.palette.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: Container(
        width: size,
        height: size,
        color: palette.surface,
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: palette.silver200),
          borderRadius: BorderRadius.circular(size / 4),
        ),
        child: url == null
            ? Icon(Icons.storefront_outlined, color: palette.textSecondary)
            : Image.network(
                url!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) {
                  return Icon(
                    Icons.storefront_outlined,
                    color: palette.textSecondary,
                  );
                },
              ),
      ),
    );
  }
}
