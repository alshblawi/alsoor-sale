import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../account/presentation/menu_page.dart';
import '../../categories/domain/ad_category.dart';
import '../data/market_admin_repository.dart';
import '../domain/simulated_deletion.dart';

class GeneratedListingsScreen extends StatelessWidget {
  const GeneratedListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MenuPage(
      title: context.l10n.adminGeneratedListings,
      body: const _GeneratedListingsBody(),
    );
  }
}

class _GeneratedListingsBody extends StatefulWidget {
  const _GeneratedListingsBody();

  @override
  State<_GeneratedListingsBody> createState() => _GeneratedListingsBodyState();
}

class _GeneratedListingsBodyState extends State<_GeneratedListingsBody> {
  final _search = TextEditingController();
  String? _category;
  SimulatedOverview? _overview;
  List<SimulatedListingRow> _rows = const [];
  final Set<String> _selected = {};
  var _loading = true;
  var _busy = false;
  String? _notice;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  MarketAdminRepository get _admin => AppScope.of(context).marketAdmin;

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final overview = await _admin.simulatedOverview();
      final rows = await _admin.simulatedListings(
        category: _category,
        query: _search.text.trim(),
      );
      if (!mounted) return;
      final slugs = overview.categories.map((item) => item.slug).toSet();
      setState(() {
        _overview = overview;
        if (_category != null && !slugs.contains(_category)) _category = null;
        _rows = rows;
        _selected.removeWhere((id) => rows.every((row) => row.id != id));
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _code(error);
      });
    }
  }

  String _code(Object error) {
    if (error is MarketAdminFailure) return error.code;
    return marketAdminCode(error);
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
      _error = null;
    });
    try {
      final notice = await action();
      if (!mounted) return;
      setState(() => _notice = notice);
      await _reload();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _code(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateAll() async {
    if (_busy) return;
    final pending = [
      for (final category in _overview?.categories ?? const [])
        if (category.count < category.target) category,
    ];
    if (pending.isEmpty) return;
    setState(() {
      _busy = true;
      _notice = null;
      _error = null;
    });
    var done = 0;
    var failures = 0;
    for (final category in pending) {
      var succeeded = false;
      for (var attempt = 0; attempt < 3 && !succeeded; attempt++) {
        try {
          await _admin.generateSimulated(category.slug);
          succeeded = true;
          failures = 0;
        } catch (_) {
          failures += 1;
          if (failures >= 3) {
            if (!mounted) return;
            setState(() {
              _busy = false;
              _error = 'failed';
              _notice = 'all:$done:${pending.length}';
            });
            await _reload();
            return;
          }
        }
      }
      if (!succeeded) continue;
      done += 1;
      if (mounted) {
        setState(() => _notice = 'all:$done:${pending.length}');
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notice = 'all:$done:${pending.length}';
    });
    await _reload();
  }

  Future<bool> _confirm(String message) async {
    final l10n = context.l10n;
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.generatedListingsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.generatedListingsConfirm),
          ),
        ],
      ),
    );
    return answer == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final overview = _overview;
    final visible = [for (final row in _rows) row.selection];
    final allSelected =
        visible.isNotEmpty &&
        visible.every((row) => _selected.contains(row.id));
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(l10n.generatedListingsIntro),
        const SizedBox(height: AppSpacing.sm),
        if (_notice != null)
          Text(
            _message(l10n, _notice!),
            key: const Key('generated-listings-notice'),
          ),
        if (_error != null)
          Text(
            _message(l10n, _error!),
            key: const Key('generated-listings-error'),
            style: TextStyle(color: palette.error),
          ),
        if (overview != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            overview.poolReady
                ? l10n.generatedListingsPoolReady
                : l10n.generatedListingsPoolMissing,
            key: const Key('generated-listings-pool'),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final category in overview.categories)
                Chip(
                  label: Text(
                    '${_label(l10n, category.slug)} ${category.count}/${category.target}',
                    key: Key('generated-count-${category.slug}'),
                  ),
                ),
            ],
          ),
          Text(l10n.generatedListingsTotal(overview.total)),
        ],
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String?>(
          key: ValueKey(
            'generated-listings-category-${_category ?? ''}-${overview?.categories.length ?? 0}',
          ),
          initialValue:
              overview?.categories.any((item) => item.slug == _category) == true
              ? _category
              : null,
          decoration: InputDecoration(
            labelText: l10n.generatedListingsCategory,
          ),
          items: [
            DropdownMenuItem(
              value: null,
              child: Text(l10n.generatedListingsAll),
            ),
            for (final category
                in overview?.categories ?? const <SimulatedCategoryCount>[])
              DropdownMenuItem(
                value: category.slug,
                child: Text(
                  '${category.label(Localizations.localeOf(context).languageCode)} ${category.count}/${category.target}',
                ),
              ),
          ],
          onChanged: _busy
              ? null
              : (value) {
                  setState(() => _category = value);
                  _reload();
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('generated-listings-search'),
          controller: _search,
          decoration: InputDecoration(labelText: l10n.generatedListingsSearch),
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _reload(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            OutlinedButton(
              key: const Key('generated-listings-authorize'),
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                      await _admin.authorizeOwnContact();
                      return 'authorized';
                    }),
              child: Text(l10n.generatedListingsAuthorize),
            ),
            FilledButton(
              key: const Key('generated-listings-generate'),
              onPressed: _busy || _category == null
                  ? null
                  : () => _run(() async {
                      final result = await _admin.generateSimulated(_category!);
                      return 'created:${result.created}:${result.total}';
                    }),
              child: Text(l10n.generatedListingsGenerate),
            ),
            FilledButton(
              key: const Key('generated-listings-generate-all'),
              onPressed:
                  _busy ||
                      overview == null ||
                      overview.categories.every(
                        (category) => category.count >= category.target,
                      )
                  ? null
                  : _generateAll,
              child: Text(l10n.generatedListingsGenerateAll),
            ),
            OutlinedButton(
              key: const Key('generated-listings-delete-selected'),
              onPressed: _busy || _selected.isEmpty
                  ? null
                  : () async {
                      final confirmed = await _confirm(
                        l10n.generatedListingsConfirmDelete(_selected.length),
                      );
                      if (!confirmed || !mounted) return;
                      await _run(() async {
                        final ids = SimulatedDeletion.idsForDeletion(
                          rows: visible,
                          selected: _selected,
                        );
                        final deleted = await _admin.deleteSimulated(ids);
                        _selected.clear();
                        return 'deleted:$deleted';
                      });
                    },
              child: Text(l10n.generatedListingsDeleteSelected),
            ),
            OutlinedButton(
              key: const Key('generated-listings-delete-all'),
              onPressed: _busy
                  ? null
                  : () async {
                      final confirmed = await _confirm(
                        l10n.generatedListingsConfirmDeleteAll,
                      );
                      if (!confirmed || !mounted) return;
                      await _run(() async {
                        final deleted = await _admin.deleteAllSimulated(
                          category: _category,
                        );
                        _selected.clear();
                        return 'deleted:$deleted';
                      });
                    },
              child: Text(l10n.generatedListingsDeleteAll),
            ),
          ],
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(l10n.generatedListingsEmpty),
          )
        else ...[
          CheckboxListTile(
            key: const Key('generated-listings-select-all'),
            value: allSelected,
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.generatedListingsSelectAll),
            onChanged: _busy
                ? null
                : (checked) {
                    setState(() {
                      if (checked == true) {
                        _selected
                          ..clear()
                          ..addAll(SimulatedDeletion.selectAll(visible));
                      } else {
                        _selected.clear();
                      }
                    });
                  },
          ),
          for (final row in _rows)
            CheckboxListTile(
              key: Key('generated-listing-${row.id}'),
              value: _selected.contains(row.id),
              contentPadding: EdgeInsets.zero,
              title: Text(row.title),
              subtitle: Text(
                '${_label(l10n, row.category)} · ${row.priceKwd ?? '-'} KWD'
                '${row.hasMedia ? ' · ${l10n.generatedListingsHasMedia}' : ''}'
                '${row.chatEnabled ? ' · ${l10n.generatedListingsChatOn}' : ''}',
              ),
              onChanged: _busy
                  ? null
                  : (checked) {
                      setState(() {
                        if (checked == true) {
                          _selected.add(row.id);
                        } else {
                          _selected.remove(row.id);
                        }
                      });
                    },
            ),
        ],
      ],
    );
  }

  String _label(AppLocalizations l10n, String slug) {
    final match = _overview?.categories.where((item) => item.slug == slug);
    final category = match == null || match.isEmpty ? null : match.first;
    if (category != null) {
      return category.label(Localizations.localeOf(context).languageCode);
    }
    return AdCategory.fromSlug(slug)?.label(l10n) ?? slug;
  }

  String _message(AppLocalizations l10n, String code) {
    if (code.startsWith('all:')) {
      final parts = code.split(':');
      final done = int.tryParse(parts.elementAtOrNull(1) ?? '') ?? 0;
      final total = int.tryParse(parts.elementAtOrNull(2) ?? '') ?? 0;
      return l10n.generatedListingsAllProgress(done, total);
    }
    if (code.startsWith('created:')) {
      final parts = code.split(':');
      final created = int.tryParse(parts.elementAtOrNull(1) ?? '') ?? 0;
      final total = int.tryParse(parts.elementAtOrNull(2) ?? '') ?? 0;
      return l10n.generatedListingsCreated(created, total);
    }
    if (code.startsWith('deleted:')) {
      final deleted =
          int.tryParse(code.split(':').elementAtOrNull(1) ?? '') ?? 0;
      return l10n.generatedListingsDeleted(deleted);
    }
    return switch (code) {
      'authorized' => l10n.generatedListingsAuthorized,
      'migration_required' => l10n.generatedListingsMigration,
      'contact_pool_empty' => l10n.generatedListingsPoolMissing,
      'contact_not_owned' => l10n.generatedListingsNotOwned,
      'not_simulated_listing' => l10n.generatedListingsProtected,
      'invalid_selection' => l10n.generatedListingsProtected,
      'invalid_category' => l10n.generatedListingsCategoryRequired,
      _ => l10n.generatedListingsFailed,
    };
  }
}
