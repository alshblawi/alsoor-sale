import 'package:flutter/material.dart';

import '../../../core/di/app_scope.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/app_back_button.dart';
import '../domain/chat_models.dart';

/// Finds a registered person by name and opens one private conversation.
class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _query = TextEditingController();
  var _results = const <ChatPerson>[];
  var _searching = false;
  var _opening = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final people = await AppScope.of(
        context,
      ).chatRepository.searchUsers(text);
      if (!mounted) return;
      setState(() => _results = people);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = context.l10n.listingChatFailed);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _open(ChatPerson person) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final id = await AppScope.of(
        context,
      ).chatRepository.startDirectChat(userId: person.id);
      if (!mounted) return;
      Navigator.of(context).pop(id);
    } catch (error) {
      if (!mounted) return;
      final failure = error is ChatFailure ? error : ChatFailure('$error');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failure.unavailable
                ? context.l10n.listingChatUnavailable
                : context.l10n.listingChatFailed,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const AppBackButton(),
        title: Text(l10n.chatAdd, textAlign: TextAlign.center),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              key: const Key('chat-search'),
              controller: _query,
              textAlign: TextAlign.start,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: l10n.chatSearchHint,
                suffixIcon: IconButton(
                  key: const Key('chat-search-submit'),
                  tooltip: l10n.chatSearchHint,
                  onPressed: _searching ? null : _search,
                  icon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
          ),
          if (_searching) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      l10n.chatSearchEmpty,
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    itemCount: _results.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final person = _results[index];
                      return ListTile(
                        key: Key('chat-person-${person.id}'),
                        title: Text(person.name, textAlign: TextAlign.center),
                        onTap: _opening ? null : () => _open(person),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
