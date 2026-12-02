import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/domain/account_failure.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/menu_page.dart';
import '../../home/data/homepage_copy.dart';
import '../../home/data/remote_config.dart';

/// Edits the home-screen selling and buying headline in both languages.
class HomepageCopyAdminPage extends StatefulWidget {
  const HomepageCopyAdminPage({super.key});

  @override
  State<HomepageCopyAdminPage> createState() => _HomepageCopyAdminPageState();
}

class _HomepageCopyAdminPageState extends State<HomepageCopyAdminPage> {
  final _en = TextEditingController();
  final _ar = TextEditingController();
  var _started = false;
  var _saving = false;
  var _showSlogan = true;
  var _savingSlogan = false;
  var _sloganTicket = 0;
  String? _error;
  String? _sloganError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _en.text = HomepageHeadlines.en ?? HomepageHeadlines.fallbackEn;
    _ar.text = HomepageHeadlines.ar ?? HomepageHeadlines.fallbackAr;
    final remote = AppScope.of(context).remoteConfig;
    if (remote != null) _showSlogan = remote.config.homeSloganVisible;
    _load();
  }

  @override
  void dispose() {
    _en.dispose();
    _ar.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final remote = AppScope.of(context).remoteConfig;
    final ticket = ++_sloganTicket;
    try {
      final copy = await AppScope.of(context).homepageCopyRepository.fetch();
      if (remote != null) await remote.refresh();
      if (!mounted || ticket != _sloganTicket) return;
      setState(() {
        if (copy != null) {
          _en.text = copy.headlineEn;
          _ar.text = copy.headlineAr;
        }
        if (remote != null) _showSlogan = remote.config.homeSloganVisible;
        _error = null;
      });
    } catch (_) {
      if (!mounted || ticket != _sloganTicket || remote == null) return;
      setState(() => _showSlogan = remote.config.homeSloganVisible);
    }
  }

  Future<void> _setSlogan(bool value) async {
    if (_savingSlogan || value == _showSlogan) return;
    final previous = _showSlogan;
    final ticket = ++_sloganTicket;
    setState(() {
      _showSlogan = value;
      _sloganError = null;
      _savingSlogan = true;
    });
    try {
      final remote = AppScope.of(context).remoteConfig;
      if (remote == null) throw StateError('remote-config-unavailable');
      await remote.setHomeSlogan(value);
    } catch (_) {
      if (!mounted || ticket != _sloganTicket) return;
      setState(() {
        _showSlogan = previous;
        _sloganError = context.l10n.adminHomepageSloganSaveFailed;
      });
    } finally {
      if (mounted && ticket == _sloganTicket) {
        setState(() => _savingSlogan = false);
      }
    }
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final en = _en.text.trim();
    final ar = _ar.text.trim();
    if (en.isEmpty || ar.isEmpty || en.length > 120 || ar.length > 120) {
      setState(() => _error = l10n.adminHomepageCopyInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repository = AppScope.of(context).homepageCopyRepository;
    try {
      await repository.save(headlineEn: en, headlineAr: ar);
      await HomepageHeadlines.refresh(repository);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.adminHomepageCopySaved)));
    } on AccountFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = accountFailureMessage(l10n, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return MenuPage(
      title: l10n.adminHomepageCopy,
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            l10n.adminHomepageCopyHelp,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            key: const Key('homepage-slogan-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.adminShowHomeSlogan),
            value: _showSlogan,
            onChanged: (value) => _setSlogan(value),
          ),
          if (_sloganError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _sloganError!,
              key: const Key('homepage-slogan-error'),
              style: TextStyle(color: palette.error),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('homepage-headline-en'),
            controller: _en,
            textDirection: TextDirection.ltr,
            maxLength: 120,
            decoration: InputDecoration(labelText: l10n.adminHomepageCopyEn),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            key: const Key('homepage-headline-ar'),
            controller: _ar,
            textDirection: TextDirection.rtl,
            maxLength: 120,
            decoration: InputDecoration(labelText: l10n.adminHomepageCopyAr),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: TextStyle(color: palette.error)),
          ],
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              key: const Key('homepage-headline-save'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.profileSave),
            ),
          ),
        ],
      ),
    );
  }
}
