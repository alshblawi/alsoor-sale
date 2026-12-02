import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../listings/domain/catalog_fields.dart';
import 'category_filter_bar.dart';
import 'job_filter_bar.dart';

/// Draft filter panel. Edits stay local until Apply or Reset.
class ListingFilterDrawer extends StatefulWidget {
  const ListingFilterDrawer({
    super.key,
    required this.slug,
    required this.browse,
    required this.job,
    required this.onApply,
    required this.onReset,
    this.busy = false,
  });

  final String slug;
  final BrowseCriteria browse;
  final JobSearchCriteria job;
  final void Function(BrowseCriteria browse, JobSearchCriteria job) onApply;
  final VoidCallback onReset;
  final bool busy;

  @override
  State<ListingFilterDrawer> createState() => _ListingFilterDrawerState();
}

class _ListingFilterDrawerState extends State<ListingFilterDrawer> {
  late BrowseCriteria _browse;
  late JobSearchCriteria _job;

  @override
  void initState() {
    super.initState();
    _browse = widget.browse;
    _job = widget.job;
  }

  bool get _jobs =>
      widget.slug == jobVacancySlug || widget.slug == jobSeekerSlug;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = Theme.of(context).extension<AppPalette>();
    final accent = palette?.accent ?? const Color(0xFF000000);
    final invalid = _browse.hasInvalidRange || _job.hasInvalidSalary;
    return KeyedSubtree(
      key: const Key('listing-filter-drawer'),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.filterListings,
                      textAlign: TextAlign.start,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    key: const Key('close-filters'),
                    tooltip: l10n.closeFilters,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 24),
                children: [
                  CategoryFilterBar(
                    slug: widget.slug,
                    value: _browse,
                    onChanged: (next) => setState(() => _browse = next),
                  ),
                  if (_jobs)
                    JobFilterBar(
                      slug: widget.slug,
                      value: _job,
                      onChanged: (next) => setState(() => _job = next),
                    ),
                  if (_job.hasInvalidSalary)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        0,
                      ),
                      child: Text(
                        l10n.browseInvalidRange,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('reset-filters'),
                      onPressed: widget.busy
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              widget.onReset();
                            },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(l10n.filterReset),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      key: const Key('apply-filters'),
                      onPressed: widget.busy || invalid
                          ? null
                          : () {
                              Navigator.of(context).pop();
                              widget.onApply(_browse, _job);
                            },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                      ),
                      child: widget.busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.applyFilters),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ListingFilterButton extends StatelessWidget {
  const ListingFilterButton({
    super.key,
    required this.active,
    required this.onPressed,
  });

  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final accent = AppColors.controlActive;
    return Badge(
      key: active ? const Key('filters-active-indicator') : null,
      isLabelVisible: active,
      smallSize: 9,
      backgroundColor: accent,
      child: OutlinedButton.icon(
        key: const Key('open-filters'),
        onPressed: onPressed,
        icon: const Icon(Icons.tune, size: 18),
        label: Text(l10n.filters),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          visualDensity: VisualDensity.standard,
          side: BorderSide(
            color: active ? accent : Theme.of(context).dividerColor,
          ),
        ),
      ),
    );
  }
}
