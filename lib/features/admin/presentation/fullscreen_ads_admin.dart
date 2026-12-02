import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../data/admin_repository.dart';

/// Creates, edits, and removes full-screen campaigns. The live app reads
/// the same rows, so a change does not need an App Store release.
class FullscreenAdsAdminPage extends StatefulWidget {
  const FullscreenAdsAdminPage({super.key});

  @override
  State<FullscreenAdsAdminPage> createState() => _FullscreenAdsAdminPageState();
}

class _FullscreenAdsAdminPageState extends State<FullscreenAdsAdminPage> {
  Future<List<FullscreenAdRecord>>? _campaigns;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _campaigns ??= _load();
  }

  Future<List<FullscreenAdRecord>> _load() {
    return AppScope.of(context).adminRepository.fetchFullscreenAds();
  }

  Future<void> _reload() async {
    final next = _load();
    setState(() => _campaigns = next);
    try {
      await next;
    } catch (_) {}
  }

  Future<void> _open([FullscreenAdRecord? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => FullscreenAdEditor(existing: existing)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.adminFullscreenAdSaved)),
      );
      await _reload();
    }
  }

  Future<void> _delete(FullscreenAdRecord campaign) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.adminFullscreenAdDelete),
        content: Text(campaign.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.myAdsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.adminFullscreenAdDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.of(
        context,
      ).adminRepository.deleteFullscreenAd(campaign.id);
      await _reload();
    } on AccountFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accountFailureMessage(context.l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.adminFullscreenAds,
      actions: [
        IconButton(
          key: const Key('admin-fullscreen-ad-add'),
          tooltip: l10n.adminFullscreenAdAdd,
          onPressed: () => _open(),
          icon: const Icon(Icons.add),
        ),
      ],
      body: FutureBuilder<List<FullscreenAdRecord>>(
        future: _campaigns,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is AccountFailure
                ? accountFailureMessage(l10n, error)
                : l10n.adminCountsFailed;
            return Center(child: Text(message));
          }
          final campaigns = snapshot.data ?? const <FullscreenAdRecord>[];
          if (campaigns.isEmpty) {
            return Center(child: Text(l10n.adminFullscreenAdEmpty));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: campaigns.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final campaign = campaigns[index];
              return _CampaignTile(
                campaign: campaign,
                onEdit: () => _open(campaign),
                onDelete: () => _delete(campaign),
              );
            },
          );
        },
      ),
    );
  }
}

class _CampaignTile extends StatelessWidget {
  const _CampaignTile({
    required this.campaign,
    required this.onEdit,
    required this.onDelete,
  });

  final FullscreenAdRecord campaign;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: AppRadii.lgAll,
      child: InkWell(
        borderRadius: AppRadii.lgAll,
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: AppRadii.lgAll,
                child: Image.network(
                  campaign.imageUrl,
                  width: 54,
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const SizedBox(width: 54, height: 96),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${campaign.active ? l10n.adminFullscreenAdEnabled : l10n.adminFullscreenAdOff} · ${campaign.frequency == 'daily' ? l10n.adminFullscreenAdDaily : l10n.adminFullscreenAdSession} · ${campaign.priority}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: palette.textSecondary),
                    ),
                    Text(
                      '${l10n.adminFullscreenAdImpressions} ${campaign.impressions} · ${l10n.adminFullscreenAdClicks} ${campaign.clicks}',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.adminFullscreenAdDelete,
                onPressed: onDelete,
                icon: Icon(Icons.delete_outline, color: palette.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FullscreenAdEditor extends StatefulWidget {
  const FullscreenAdEditor({super.key, this.existing});

  final FullscreenAdRecord? existing;

  @override
  State<FullscreenAdEditor> createState() => _FullscreenAdEditorState();
}

class _FullscreenAdEditorState extends State<FullscreenAdEditor> {
  late final TextEditingController _title = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final TextEditingController _url = TextEditingController(
    text: widget.existing?.destinationUrl ?? '',
  );
  late final TextEditingController _priority = TextEditingController(
    text: '${widget.existing?.priority ?? 0}',
  );
  late DateTime _starts = widget.existing?.startsAt ?? DateTime.now();
  late DateTime _ends =
      widget.existing?.endsAt ?? DateTime.now().add(const Duration(days: 30));
  late var _frequency = widget.existing?.frequency ?? 'session';
  late var _active = widget.existing?.active ?? true;
  Uint8List? _bytes;
  String? _mime;
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _url.dispose();
    _priority.dispose();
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
      await AppScope.of(context).adminRepository.saveFullscreenAd(
        FullscreenAdDraft(
          id: widget.existing?.id,
          title: _title.text,
          imageBytes: _bytes,
          imageMime: _mime,
          destinationUrl: _url.text,
          startsAt: _starts,
          endsAt: _ends,
          priority: int.tryParse(_priority.text.trim()) ?? 0,
          frequency: _frequency,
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

  String _day(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.existing != null;
    final preview = _bytes;
    return MenuPage(
      title: editing ? l10n.adminFullscreenAdEdit : l10n.adminFullscreenAdAdd,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(
            key: const Key('admin-fullscreen-ad-title'),
            controller: _title,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.adminFullscreenAdTitle),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.adminFullscreenAdSize,
            key: const Key('admin-fullscreen-ad-size'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('admin-fullscreen-ad-image'),
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(l10n.adminFullscreenAdImage),
            ),
          ),
          if (preview != null)
            AspectRatio(
              aspectRatio: 9 / 16,
              child: Image.memory(preview, fit: BoxFit.contain),
            )
          else if (widget.existing != null)
            AspectRatio(
              aspectRatio: 9 / 16,
              child: Image.network(
                widget.existing!.imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('admin-fullscreen-ad-url'),
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: l10n.adminFullscreenAdUrl),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(start: true),
                  child: Text(_day(_starts)),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(start: false),
                  child: Text(_day(_ends)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('admin-fullscreen-ad-priority'),
            controller: _priority,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: l10n.adminFullscreenAdPriority,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.adminFullscreenAdFrequency),
          RadioGroup<String>(
            key: const Key('admin-fullscreen-ad-frequency'),
            groupValue: _frequency,
            onChanged: (value) =>
                setState(() => _frequency = value ?? 'session'),
            child: Column(
              children: [
                RadioListTile<String>(
                  value: 'session',
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.adminFullscreenAdSession),
                ),
                RadioListTile<String>(
                  value: 'daily',
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.adminFullscreenAdDaily),
                ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.adminFullscreenAdEnabled),
            value: _active,
            onChanged: (value) => setState(() => _active = value),
          ),
          if (_error != null)
            Text(_error!, style: TextStyle(color: context.palette.error)),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('admin-fullscreen-ad-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.profileSave),
          ),
        ],
      ),
    );
  }
}
