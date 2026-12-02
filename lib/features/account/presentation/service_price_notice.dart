import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../account/data/supabase_account_repository.dart';
import '../../account/domain/account_models.dart';

/// Shows the stored price for a service. It never starts a payment.
class ServicePriceNotice extends StatefulWidget {
  const ServicePriceNotice({super.key, required this.serviceKey});

  final String serviceKey;

  @override
  State<ServicePriceNotice> createState() => _ServicePriceNoticeState();
}

class _ServicePriceNoticeState extends State<ServicePriceNotice> {
  ServiceQuote? _quote;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final account = AppScope.of(context).accountRepository;
    if (account is! SupabaseAccountRepository || _started) return;
    _started = true;
    account.serviceQuote(widget.serviceKey).then((quote) {
      if (mounted) setState(() => _quote = quote);
    });
  }

  @override
  Widget build(BuildContext context) {
    final quote = _quote;
    if (quote == null || !quote.payable) return const SizedBox.shrink();
    final l10n = context.l10n;
    final text = l10n.servicePrice(quote.price.toString(), quote.currency);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, key: Key('service-price-${widget.serviceKey}')),
    );
  }
}
