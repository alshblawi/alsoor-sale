import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../routing/app_routes.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../account/domain/account_failure.dart';
import '../../account/domain/account_models.dart';
import '../../account/presentation/account_messages.dart';
import '../../account/presentation/account_query.dart';
import '../../account/presentation/menu_page.dart';

class SavedSearchesScreen extends StatelessWidget {
  const SavedSearchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SignedInGate(
      title: l10n.profileSavedSearches,
      message: l10n.profileGuestSubtitle,
      icon: Icons.saved_search_rounded,
      child: AccountQuery<List<SavedSearch>>(
        load: () => AppScope.of(context).accountRepository.fetchSavedSearches(),
        builder: (context, items, reload) {
          if (items.isEmpty) {
            return SizedBox.expand(
              child: Center(
                child: SizedBox(
                  width: double.infinity,
                  child: EmptyState(
                    icon: Icons.saved_search_rounded,
                    title: l10n.profileSavedEmptyTitle,
                    message: l10n.profileSavedEmptyMessage,
                  ),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView.separated(
              physics: pageRefreshPhysics,
              itemCount: items.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 0.5,
                color: context.palette.hairline,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                final query = item.query.trim();
                return ListTile(
                  key: Key('saved-search-${item.id}'),
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: query.isEmpty
                      ? null
                      : Text(
                          query,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  onTap: query.isEmpty
                      ? null
                      : () => context.push(
                          Uri(
                            path: AppRoutes.search,
                            queryParameters: {'q': query},
                          ).toString(),
                        ),
                  trailing: IconButton(
                    key: Key('saved-search-delete-${item.id}'),
                    tooltip: l10n.profileSavedDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _delete(context, item, reload),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

Future<void> _delete(
  BuildContext context,
  SavedSearch item,
  Future<void> Function() reload,
) async {
  final l10n = context.l10n;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.profileSavedDelete),
      content: Text(l10n.profileSavedDeleteConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.authCancel),
        ),
        FilledButton(
          key: const Key('confirm-delete-saved-search'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.profileSavedDelete),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await AppScope.of(context).accountRepository.deleteSavedSearch(item.id);
    await reload();
  } on AccountFailure catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(accountFailureMessage(context.l10n, error))),
    );
  }
}
