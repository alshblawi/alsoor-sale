import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/format/english_digits.dart';
import '../../../core/format/kwd_amount.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../ads/data/supabase_ads_repository.dart';
import '../../ads/domain/price_history.dart';

/// Previous prices stored in `listing_price_changes`.
class PriceHistorySection extends StatefulWidget {
  const PriceHistorySection({super.key, required this.listingId});

  final String listingId;

  @override
  State<PriceHistorySection> createState() => _PriceHistorySectionState();
}

class _PriceHistorySectionState extends State<PriceHistorySection> {
  Future<List<PricePoint>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<PricePoint>> _load() {
    final repository = AppScope.of(context).adsRepository;
    if (repository is! SupabaseAdsRepository) return Future.value(const []);
    return repository.fetchPriceHistory(widget.listingId);
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<List<PricePoint>>(
      future: future,
      builder: (context, snapshot) {
        final points = snapshot.data ?? const <PricePoint>[];
        if (points.isEmpty) return const SizedBox.shrink();
        final l10n = context.l10n;
        final theme = Theme.of(context);
        final locale = Localizations.localeOf(context).toLanguageTag();
        final date = DateFormat.yMMMd(locale);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.priceHistory, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            for (final point in points)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                child: Text(
                  _line(l10n, date, point),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
          ],
        );
      },
    );
  }

  String _line(AppLocalizations l10n, DateFormat date, PricePoint point) {
    final next = point.newPrice == null
        ? '—'
        : formatKwdAmount(point.newPrice!);
    final previous = point.oldPrice == null
        ? '—'
        : formatKwdAmount(point.oldPrice!);
    final delta = point.delta;
    final change = delta == null
        ? ''
        : delta < 0
        ? ' · ${l10n.priceReduced} ${formatKwdAmount(delta.abs())}'
        : delta > 0
        ? ' · ${l10n.priceRaised} ${formatKwdAmount(delta)}'
        : '';
    return toEnglishDigits(
      '${date.format(point.changedAt)} · $previous → $next$change',
    );
  }
}
