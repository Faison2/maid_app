/// One message inside a conversation.
class Message {
  Message({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.isSystem = false,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;

  /// System notes ("Sara applied to Daily house cleaning") render centered.
  final bool isSystem;

  String get timeLabel {
    final h = sentAt.hour % 12 == 0 ? 12 : sentAt.hour % 12;
    final m = sentAt.minute.toString().padLeft(2, '0');
    return '$h:$m ${sentAt.hour >= 12 ? 'PM' : 'AM'}';
  }
}

/// A one-to-one thread between an employer and a maid, optionally tied to a job.
class Conversation {
  Conversation({
    required this.id,
    required this.employerId,
    required this.maidId,
    required this.messages,
    this.jobId,
  });

  final String id;
  final String employerId;
  final String maidId;
  final String? jobId;
  final List<Message> messages;

  Message? get lastMessage => messages.isEmpty ? null : messages.last;

  DateTime get updatedAt => lastMessage?.sentAt ?? DateTime(2000);

  String otherPartyId(String myId) => myId == employerId ? maidId : employerId;

  int unreadFor(String myId) => messages
      .where((m) => m.senderId != myId && !m.isSystem && !_read.contains(m.id))
      .length;

  final Set<String> _read = <String>{};

  void markReadFor(String myId) {
    for (final m in messages) {
      if (m.senderId != myId) _read.add(m.id);
    }
  }
}
