import 'package:flutter/material.dart';

import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../listings/domain/catalog_fields.dart';
import '../../listings/domain/listing_models.dart';
import 'filter_fields.dart';

/// Category filters sent to `search_listings` before the next page is loaded.
class JobFilterBar extends StatelessWidget {
  const JobFilterBar({
    super.key,
    required this.slug,
    required this.value,
    required this.onChanged,
  });

  final String slug;
  final JobSearchCriteria value;
  final ValueChanged<JobSearchCriteria> onChanged;

  @override
  Widget build(BuildContext context) {
    final vacancy = slug == jobVacancySlug;
    final fields = expandedCategoryCatalog(slug) ?? const <ListingAttribute>[];
    ListingAttribute? field(String key) {
      for (final item in fields) {
        if (item.key == key) return item;
      }
      return null;
    }

    final language = Localizations.localeOf(context).languageCode;
    final l10n = context.l10n;
    final controls = <Widget?>[
      _choice(
        context,
        field('job_classification'),
        value.classification,
        language,
        (next) => onChanged(_copy(classification: next)),
      ),
      _choice(
        context,
        field('employment_type'),
        value.employmentType,
        language,
        (next) => onChanged(_copy(employmentType: next)),
      ),
      _choice(
        context,
        field('work_mode'),
        value.workMode,
        language,
        (next) => onChanged(_copy(workMode: next)),
      ),
      _choice(
        context,
        field('qualification'),
        value.qualification,
        language,
        (next) => onChanged(_copy(qualification: next)),
      ),
      if (vacancy)
        _choice(
          context,
          field('experience_band'),
          value.experience,
          language,
          (next) => onChanged(_copy(experience: next)),
        )
      else
        _amount(
          context,
          'experience',
          l10n.jobExperienceFilter,
          value.experienceMin,
          (next) => onChanged(_copy(experienceMin: next)),
        ),
      if (vacancy)
        _status(context, l10n, value.applicationStatus)
      else ...[
        _choice(
          context,
          field('availability'),
          value.availability,
          language,
          (next) => onChanged(_copy(availability: next)),
        ),
        _choice(
          context,
          field('skills'),
          value.skill,
          language,
          (next) => onChanged(_copy(skill: next)),
        ),
      ],
      _amount(
        context,
        'salary-min',
        l10n.jobSalaryFrom,
        value.salaryMin,
        (next) => onChanged(_copy(salaryMin: next)),
      ),
      _amount(
        context,
        'salary-max',
        l10n.jobSalaryTo,
        value.salaryMax,
        (next) => onChanged(_copy(salaryMax: next)),
      ),
    ].whereType<Widget>().toList();
    return Padding(
      key: Key('job-filters-$slug'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        filterFieldGap,
        AppSpacing.md,
        0,
      ),
      child: FilterFieldGrid(singleColumn: true, children: controls),
    );
  }

  JobSearchCriteria _copy({
    Object? classification = _keep,
    Object? employmentType = _keep,
    Object? workMode = _keep,
    Object? qualification = _keep,
    Object? experience = _keep,
    Object? experienceMin = _keep,
    Object? availability = _keep,
    Object? skill = _keep,
    Object? applicationStatus = _keep,
    Object? salaryMin = _keep,
    Object? salaryMax = _keep,
  }) {
    return JobSearchCriteria(
      vacancy: slug == jobVacancySlug,
      classification: classification == _keep
          ? value.classification
          : classification as String?,
      employmentType: employmentType == _keep
          ? value.employmentType
          : employmentType as String?,
      workMode: workMode == _keep ? value.workMode : workMode as String?,
      qualification: qualification == _keep
          ? value.qualification
          : qualification as String?,
      experience: experience == _keep
          ? value.experience
          : experience as String?,
      experienceMin: experienceMin == _keep
          ? value.experienceMin
          : experienceMin as num?,
      availability: availability == _keep
          ? value.availability
          : availability as String?,
      skill: skill == _keep ? value.skill : skill as String?,
      applicationStatus: applicationStatus == _keep
          ? value.applicationStatus
          : applicationStatus as String?,
      salaryMin: salaryMin == _keep ? value.salaryMin : salaryMin as num?,
      salaryMax: salaryMax == _keep ? value.salaryMax : salaryMax as num?,
    );
  }

  Widget _status(BuildContext context, AppLocalizations l10n, String? current) {
    return LabeledFilter(
      label: l10n.jobApplicationStatus,
      child: FilterChoiceField(
        fieldKey: 'application-status',
        selected: current,
        options: [
          (null, l10n.filterAll),
          ('open', l10n.jobApplicationsOpen),
          ('closed', l10n.jobApplicationsClosed),
        ],
        onSelected: (next) => onChanged(_copy(applicationStatus: next)),
      ),
    );
  }

  Widget? _choice(
    BuildContext context,
    ListingAttribute? attribute,
    String? current,
    String language,
    ValueChanged<String?> onChanged,
  ) {
    if (attribute == null) return null;
    return LabeledFilter(
      label: attribute.labelFor(language),
      child: FilterChoiceField(
        fieldKey: attribute.key,
        selected: current,
        options: filterChoices(
          allLabel: context.l10n.filterAll,
          languageCode: language,
          options: attribute.options,
        ),
        onSelected: onChanged,
      ),
    );
  }

  Widget _amount(
    BuildContext context,
    String fieldKey,
    String label,
    num? current,
    ValueChanged<num?> onChanged,
  ) {
    return _JobAmount(
      fieldKey: fieldKey,
      label: label,
      current: current,
      onChanged: onChanged,
    );
  }
}

class _JobAmount extends StatefulWidget {
  const _JobAmount({
    required this.fieldKey,
    required this.label,
    required this.current,
    required this.onChanged,
  });

  final String fieldKey;
  final String label;
  final num? current;
  final ValueChanged<num?> onChanged;

  @override
  State<_JobAmount> createState() => _JobAmountState();
}

class _JobAmountState extends State<_JobAmount> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.current?.toString() ?? '');
  }

  @override
  void didUpdateWidget(_JobAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.current?.toString() ?? '';
    if (oldWidget.current != widget.current && _controller.text != next) {
      _controller.text = next;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LabeledFilter(
      label: widget.label,
      child: FilterTextField(
        fieldKey: widget.fieldKey,
        controller: _controller,
        numeric: true,
        onSubmitted: (text) {
          final trimmed = text.trim().replaceAll(',', '');
          if (trimmed.isEmpty) {
            widget.onChanged(null);
            return;
          }
          final parsed = num.tryParse(trimmed);
          if (parsed == null) return;
          widget.onChanged(parsed);
        },
      ),
    );
  }
}

const _keep = Object();
