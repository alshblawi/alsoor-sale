import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../ads/presentation/widgets/advertising_banner_section.dart';
import '../data/admin_repository.dart';

/// Creates or updates one home banner. Images go to the admin-only bucket.
class BannerEditor extends StatefulWidget {
  const BannerEditor({super.key, this.existing});

  final BannerDraft? existing;

  @override
  State<BannerEditor> createState() => _BannerEditorState();
}

class _BannerEditorState extends State<BannerEditor> {
  late final TextEditingController _title = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final TextEditingController _link = TextEditingController(
    text: widget.existing?.linkUrl ?? '',
  );
  late final TextEditingController _order = TextEditingController(
    text: '${widget.existing?.sortOrder ?? 0}',
  );
  late DateTime _starts = widget.existing?.startsAt ?? DateTime.now();
  late DateTime _ends =
      widget.existing?.endsAt ?? DateTime.now().add(const Duration(days: 30));
  late var _active = widget.existing?.active ?? true;
  Uint8List? _bytes;
  String? _mime;
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final name = file.name.toLowerCase();
    setState(() {
      _bytes = bytes;
      _mime = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final current = start ? _starts : _ends;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _starts = DateTime(picked.year, picked.month, picked.day);
      } else {
        _ends = DateTime(picked.year, picked.month, picked.day, 23, 59);
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).adminRepository.saveBanner(
        BannerDraft(
          id: widget.existing?.id,
          title: _title.text,
          imageBytes: _bytes,
          imageMime: _mime,
          linkUrl: _link.text,
          sortOrder: int.tryParse(_order.text.trim()) ?? 0,
          startsAt: _starts,
          endsAt: _ends,
          active: _active,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() => _error = accountFailureMessage(context.l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.existing != null;
    return AlertDialog(
      title: Text(editing ? l10n.adminBannerEdit : l10n.adminBannerAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('admin-banner-title'),
              controller: _title,
              decoration: InputDecoration(labelText: l10n.adminBannerTitle),
            ),
            TextField(
              key: const Key('admin-banner-link'),
              controller: _link,
              decoration: InputDecoration(
                labelText: l10n.adminBannerLink,
                helperText: l10n.adminBannerLinkHelp,
              ),
            ),
            TextField(
              key: const Key('admin-banner-order'),
              controller: _order,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.adminBannerOrder),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDate(start: true),
                    child: Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatShortDate(_starts),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDate(start: false),
                    child: Text(
                      MaterialLocalizations.of(context).formatShortDate(_ends),
                    ),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.adminBannerActive),
              value: _active,
              onChanged: (value) => setState(() => _active = value),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('admin-banner-image'),
                onPressed: _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(l10n.adminBannerImage),
              ),
            ),
            Text(
              l10n.adminBannerSize,
              key: const Key('admin-banner-size'),
              textAlign: TextAlign.center,
            ),
            if (_bytes != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AspectRatio(
                aspectRatio: AdvertisingBannerSection.aspectRatio,
                child: ClipRRect(
                  borderRadius: AppRadii.lgAll,
                  child: ColoredBox(
                    color: context.palette.silver50,
                    child: Image.memory(_bytes!, fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
            if (_error != null)
              Text(_error!, style: TextStyle(color: context.palette.error)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l10n.myAdsCancel),
        ),
        FilledButton(
          key: const Key('admin-banner-save'),
          onPressed: _busy ? null : _save,
          child: Text(l10n.profileSave),
        ),
      ],
    );
  }
}
