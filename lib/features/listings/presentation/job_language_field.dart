import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../domain/catalog_fields.dart';

const _languageLabels = {
  'arabic': ('Arabic', 'العربية'),
  'english': ('English', 'الإنجليزية'),
  'french': ('French', 'الفرنسية'),
};

const _proficiencyLabels = {
  'beginner': ('Beginner', 'مبتدئ'),
  'intermediate': ('Intermediate', 'متوسط'),
  'advanced': ('Advanced', 'متقدم'),
  'fluent': ('Fluent', 'طليق'),
};

/// Languages plus one proficiency for each language a job listing uses.
class JobLanguageField extends StatelessWidget {
  const JobLanguageField({
    super.key,
    required this.stored,
    required this.onChanged,
    required this.enabled,
  });

  final List<String> stored;
  final ValueChanged<List<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final selected = jobLanguagesFromStored(stored);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final language in jobLanguageCodes) ...[
          FilterChip(
            key: Key('job-language-$language'),
            label: Text(
              arabic
                  ? _languageLabels[language]!.$2
                  : _languageLabels[language]!.$1,
            ),
            selected: selected.containsKey(language),
            onSelected: !enabled
                ? null
                : (value) {
                    final next = Map<String, String>.from(selected);
                    if (value) {
                      next[language] = selected[language] ?? 'beginner';
                    } else {
                      next.remove(language);
                    }
                    onChanged(jobLanguagesToStored(next, stored));
                  },
          ),
          if (selected.containsKey(language)) ...[
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<String>(
              key: Key('job-proficiency-$language-${selected[language]}'),
              initialValue: selected[language],
              isExpanded: true,
              decoration: InputDecoration(
                filled: true,
                fillColor: context.palette.silver50,
                border: const OutlineInputBorder(
                  borderRadius: AppRadii.mdAll,
                  borderSide: BorderSide.none,
                ),
              ),
              items: [
                for (final level in jobProficiencyCodes)
                  DropdownMenuItem(
                    value: level,
                    child: Text(
                      arabic
                          ? _proficiencyLabels[level]!.$2
                          : _proficiencyLabels[level]!.$1,
                    ),
                  ),
              ],
              onChanged: !enabled
                  ? null
                  : (level) {
                      if (level == null) return;
                      final next = Map<String, String>.from(selected);
                      next[language] = level;
                      onChanged(jobLanguagesToStored(next, stored));
                    },
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else
            const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
