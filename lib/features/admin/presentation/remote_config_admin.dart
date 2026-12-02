import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/presentation/menu_page.dart';
import '../../home/data/remote_config.dart';

/// Edits the remote switches. The values are content, not downloaded code.
class RemoteConfigAdminPage extends StatefulWidget {
  const RemoteConfigAdminPage({super.key});

  @override
  State<RemoteConfigAdminPage> createState() => _RemoteConfigAdminPageState();
}

class _RemoteConfigAdminPageState extends State<RemoteConfigAdminPage> {
  final _maintenanceEn = TextEditingController();
  final _maintenanceAr = TextEditingController();
  final _announcementEn = TextEditingController();
  final _announcementAr = TextEditingController();
  final _promoTitleEn = TextEditingController();
  final _promoTitleAr = TextEditingController();
  final _promoBodyEn = TextEditingController();
  final _promoBodyAr = TextEditingController();
  final _hidden = TextEditingController();
  final _sections = TextEditingController();
  final _features = TextEditingController();
  var _maintenance = false;
  var _saving = false;
  var _started = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final config = AppScope.of(context).remoteConfig?.config;
    if (config == null) return;
    _maintenance = config.maintenance;
    _maintenanceEn.text = config.maintenanceEn;
    _maintenanceAr.text = config.maintenanceAr;
    _announcementEn.text = config.announcementEn;
    _announcementAr.text = config.announcementAr;
    _promoTitleEn.text = config.promoTitleEn;
    _promoTitleAr.text = config.promoTitleAr;
    _promoBodyEn.text = config.promoBodyEn;
    _promoBodyAr.text = config.promoBodyAr;
    _hidden.text = config.hiddenCategorySlugs.join(', ');
    _sections.text = config.hiddenSections.join(', ');
    _features.text = config.disabledFeatures
        .where((feature) => feature != RemoteConfig.homeSloganFeature)
        .join(', ');
  }

  @override
  void dispose() {
    _maintenanceEn.dispose();
    _maintenanceAr.dispose();
    _announcementEn.dispose();
    _announcementAr.dispose();
    _promoTitleEn.dispose();
    _promoTitleAr.dispose();
    _promoBodyEn.dispose();
    _promoBodyAr.dispose();
    _hidden.dispose();
    _sections.dispose();
    _features.dispose();
    super.dispose();
  }

  Set<String> _list(String text) {
    return {
      for (final part in text.split(','))
        if (part.trim().isNotEmpty) part.trim(),
    };
  }

  Future<void> _save() async {
    final remote = AppScope.of(context).remoteConfig;
    if (remote == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final current = remote.config;
    final next = RemoteConfig(
      maintenance: _maintenance,
      maintenanceEn: _maintenanceEn.text,
      maintenanceAr: _maintenanceAr.text,
      announcementEn: _announcementEn.text,
      announcementAr: _announcementAr.text,
      promoTitleEn: _promoTitleEn.text,
      promoTitleAr: _promoTitleAr.text,
      promoBodyEn: _promoBodyEn.text,
      promoBodyAr: _promoBodyAr.text,
      hiddenCategorySlugs: _list(_hidden.text),
      hiddenSections: _list(_sections.text),
      disabledFeatures: _list(_features.text),
      iosDisabledFeatures: current.iosDisabledFeatures,
      androidDisabledFeatures: current.androidDisabledFeatures,
    ).withHomeSlogan(current.homeSloganVisible);
    try {
      await remote.save(next);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.adminRemoteSaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MenuPage(
      title: l10n.adminRemoteConfig,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.adminRemoteConfigHelp),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            key: const Key('remote-maintenance-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.remoteMaintenance),
            value: _maintenance,
            onChanged: _saving
                ? null
                : (value) => setState(() => _maintenance = value),
          ),
          TextField(
            controller: _maintenanceEn,
            decoration: const InputDecoration(labelText: 'English'),
          ),
          TextField(
            controller: _maintenanceAr,
            decoration: const InputDecoration(labelText: 'العربية'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.adminRemoteAnnouncement),
          TextField(controller: _announcementEn),
          TextField(controller: _announcementAr),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.adminRemotePromo),
          TextField(controller: _promoTitleEn),
          TextField(controller: _promoTitleAr),
          TextField(controller: _promoBodyEn),
          TextField(controller: _promoBodyAr),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _hidden,
            decoration: InputDecoration(labelText: l10n.adminRemoteHidden),
          ),
          TextField(
            controller: _sections,
            decoration: const InputDecoration(
              labelText: 'stories, banners, recommended',
            ),
          ),
          TextField(
            controller: _features,
            decoration: const InputDecoration(labelText: 'compare, search'),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('remote-config-save'),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? l10n.addAdPublishing : l10n.profileSave),
          ),
        ],
      ),
    );
  }
}
