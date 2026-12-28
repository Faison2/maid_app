import 'serialization.dart';

/// One message inside a conversation (`conversations/{id}/messages/{id}`).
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

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'text': text,
    'sentAt': toTimestamp(sentAt),
    'isSystem': isSystem,
  };

  factory Message.fromMap(String id, Map<String, dynamic> m) => Message(
    id: id,
    senderId: m['senderId'] as String? ?? '',
    text: m['text'] as String? ?? '',
    sentAt: fromTimestamp(m['sentAt']) ?? DateTime.now(),
    isSystem: m['isSystem'] as bool? ?? false,
  );
}

/// A one-to-one thread between an employer and a maid, optionally tied to a job.
class Conversation {
  Conversation({
    required this.id,
    required this.employerId,
    required this.maidId,
    required this.messages,
    this.jobId,
    this.lastMessageAt,
    Map<String, DateTime>? lastRead,
  }) : lastRead = lastRead ?? <String, DateTime>{};

  /// One thread per employer/maid pair, so the id is derived from both.
  static String idFor(String employerId, String maidId) =>
      '${employerId}_$maidId';

  final String id;
  final String employerId;
  final String maidId;
  final String? jobId;
  final List<Message> messages;

  /// Time of the newest message, kept on the thread so lists sort before
  /// the messages themselves have loaded.
  DateTime? lastMessageAt;

  /// When each participant last opened the thread.
  final Map<String, DateTime> lastRead;

  Message? get lastMessage => messages.isEmpty ? null : messages.last;

  DateTime get updatedAt =>
      lastMessage?.sentAt ?? lastMessageAt ?? DateTime(2000);

  String otherPartyId(String myId) => myId == employerId ? maidId : employerId;

  int unreadFor(String myId) {
    final seen = lastRead[myId];
    return messages
        .where(
          (m) =>
              m.senderId != myId &&
              !m.isSystem &&
              (seen == null || m.sentAt.isAfter(seen)),
        )
        .length;
  }

  Map<String, dynamic> toMap() => {
    'employerId': employerId,
    'maidId': maidId,
    'participants': [employerId, maidId],
    'jobId': jobId,
    'lastMessageAt': toTimestamp(lastMessageAt),
    'lastRead': lastRead.map((k, v) => MapEntry(k, toTimestamp(v))),
  };

  factory Conversation.fromMap(
    String id,
    Map<String, dynamic> m,
    List<Message> messages,
  ) {
    final read = <String, DateTime>{};
    final raw = m['lastRead'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final t = fromTimestamp(v);
        if (t != null) read[k.toString()] = t;
      });
    }
    return Conversation(
      id: id,
      employerId: m['employerId'] as String? ?? '',
      maidId: m['maidId'] as String? ?? '',
      jobId: m['jobId'] as String?,
      lastMessageAt: fromTimestamp(m['lastMessageAt']),
      lastRead: read,
      messages: messages,
    );
  }
}
