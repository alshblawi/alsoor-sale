import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/layout/page_scroll.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../chats/domain/chat_models.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  Future<List<BlockedUser>>? _future;
  final _busy = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<BlockedUser>> _load() {
    return AppScope.of(context).chatRepository.listBlockedUsers();
  }

  Future<void> _reload() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _unblock(BlockedUser user) async {
    if (_busy.contains(user.id)) return;
    setState(() => _busy.add(user.id));
    try {
      await AppScope.of(context).chatRepository.unblockUser(user.id);
      if (!mounted) return;
      final current = await _future;
      setState(() {
        _busy.remove(user.id);
        _future = Future.value([
          for (final item in current ?? const <BlockedUser>[])
            if (item.id != user.id) item,
        ]);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy.remove(user.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.chatBlockFailed,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.blockedUsers),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<BlockedUser>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            if (snapshot.hasError) {
              return ListView(
                physics: pageRefreshPhysics,
                children: [
                  SizedBox(
                    height: 420,
                    child: EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: l10n.blockedUsersFailed,
                      message: l10n.blockedUsersFailed,
                      actionLabel: l10n.addAdRetry,
                      onAction: _reload,
                    ),
                  ),
                ],
              );
            }
            final users = snapshot.data ?? const <BlockedUser>[];
            if (users.isEmpty) {
              return ListView(
                physics: pageRefreshPhysics,
                children: [
                  SizedBox(
                    height: 420,
                    child: EmptyState(
                      icon: Icons.block_rounded,
                      title: l10n.blockedUsersEmpty,
                      message: l10n.blockedUsersEmpty,
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              physics: pageRefreshPhysics,
              padding: context.contentPadding.copyWith(top: AppSpacing.md),
              itemCount: users.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: context.palette.hairline),
              itemBuilder: (context, index) {
                final user = users[index];
                final busy = _busy.contains(user.id);
                return ListTile(
                  key: Key('blocked-user-${user.id}'),
                  title: Text(
                    user.name.isEmpty ? user.id : user.name,
                    textAlign: TextAlign.start,
                  ),
                  trailing: TextButton(
                    key: Key('blocked-unblock-${user.id}'),
                    onPressed: busy ? null : () => _unblock(user),
                    child: Text(busy ? '…' : l10n.chatUnblock),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
