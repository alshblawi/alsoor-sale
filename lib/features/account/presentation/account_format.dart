import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/format/english_digits.dart';
import '../../../core/format/kwd_amount.dart';
import '../../../core/localization/l10n.dart';

String formatKwd(BuildContext context, num? price) {
  if (price == null) return context.l10n.listingPriceOnRequest;
  return '${formatKwdAmount(price)} KWD';
}

String formatWhen(BuildContext context, DateTime time) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return toEnglishDigits(
    DateFormat.MMMd(locale).add_jm().format(time.toLocal()),
  );
}
