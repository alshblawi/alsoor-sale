import '../domain/chat_models.dart';

Map<String, dynamic>? chatMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return null;
}

List<Map<String, dynamic>> chatRows(Object? value) {
  if (value is! List) return const [];
  final rows = <Map<String, dynamic>>[];
  for (final item in value) {
    final row = chatMap(item);
    if (row != null) rows.add(row);
  }
  return rows;
}

String chatText(Object? value) => value is String ? value.trim() : '';

DateTime chatTime(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.isNotEmpty) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  return DateTime.fromMillisecondsSinceEpoch(0);
}

/// Turns a message row into something the thread can show.
///
/// Deleted rows are omitted. Image, video, document, and voice rows stay in
/// the list so existing attachments are still visible.
ChatMessage? parseChatMessage(
  Map<String, dynamic> row, {
  required String? currentUserId,
}) {
  if (row['deleted_at'] != null) return null;
  final id = chatText(row['id']);
  if (id.isEmpty) return null;
  final kind = chatText(row['kind']);
  final body = chatText(row['body']);
  final storedKind = kind.isEmpty ? 'text' : kind;
  if ((storedKind == 'text') && body.isEmpty) return null;
  final senderId = chatText(row['sender_id']);
  return ChatMessage(
    id: id,
    senderId: senderId.isEmpty ? null : senderId,
    body: body,
    createdAt: chatTime(row['created_at']),
    mine: currentUserId != null && senderId == currentUserId,
    kind: storedKind,
    conversationId: chatText(row['conversation_id']).isEmpty
        ? null
        : chatText(row['conversation_id']),
    clientMessageId: chatText(row['client_message_id']).isEmpty
        ? null
        : chatText(row['client_message_id']),
  );
}
