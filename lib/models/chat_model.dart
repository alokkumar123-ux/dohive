class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final int timestampMs;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.timestampMs,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'timestampMs': timestampMs,
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map, String id) {
    return ChatMessage(
      id: id,
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      text: map['text'] ?? '',
      timestampMs: map['timestampMs'] is int
          ? map['timestampMs']
          : int.tryParse(map['timestampMs']?.toString() ?? '') ??
              DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class ChatThread {
  final String id;
  final String jobId;
  final String jobTitle;
  final String posterId;
  final String posterName;
  final String posterPhone;
  final String workerId;
  final String workerName;
  final String workerPhone;
  final String salary;
  final String salaryPeriod;
  final String location;
  final String lastMessage;
  final int lastMessageAtMs;
  final List<ChatMessage> messages;

  ChatThread({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.posterId,
    required this.posterName,
    this.posterPhone = '',
    required this.workerId,
    required this.workerName,
    this.workerPhone = '',
    required this.salary,
    this.salaryPeriod = 'per task',
    required this.location,
    this.lastMessage = '',
    required this.lastMessageAtMs,
    this.messages = const [],
  });

  /// Returns the OTHER participant's name (WhatsApp style):
  /// - If current user posted the task -> returns the worker's name.
  /// - If current user is the worker -> returns the poster's name.
  String otherPartyName(String currentUserId) {
    if (currentUserId == posterId) {
      return workerName.trim().isNotEmpty ? workerName : 'Worker';
    }
    return posterName.trim().isNotEmpty ? posterName : 'Poster';
  }

  /// Returns the OTHER participant's phone number for direct calls.
  String otherPartyPhone(String currentUserId) {
    return currentUserId == posterId ? workerPhone : posterPhone;
  }

  ChatThread copyWith({
    String? lastMessage,
    int? lastMessageAtMs,
    List<ChatMessage>? messages,
  }) {
    return ChatThread(
      id: id,
      jobId: jobId,
      jobTitle: jobTitle,
      posterId: posterId,
      posterName: posterName,
      posterPhone: posterPhone,
      workerId: workerId,
      workerName: workerName,
      workerPhone: workerPhone,
      salary: salary,
      salaryPeriod: salaryPeriod,
      location: location,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAtMs: lastMessageAtMs ?? this.lastMessageAtMs,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'jobId': jobId,
      'jobTitle': jobTitle,
      'posterId': posterId,
      'posterName': posterName,
      'posterPhone': posterPhone,
      'workerId': workerId,
      'workerName': workerName,
      'workerPhone': workerPhone,
      'salary': salary,
      'salaryPeriod': salaryPeriod,
      'location': location,
      'lastMessage': lastMessage,
      'lastMessageAtMs': lastMessageAtMs,
      'messages': messages.map((m) => m.toMap()).toList(),
    };
  }

  factory ChatThread.fromMap(Map<String, dynamic> map, String id) {
    final rawMsgs = map['messages'] as List<dynamic>? ?? [];
    return ChatThread(
      id: id,
      jobId: map['jobId'] ?? '',
      jobTitle: map['jobTitle'] ?? '',
      posterId: map['posterId'] ?? '',
      posterName: map['posterName'] ?? '',
      posterPhone: map['posterPhone'] ?? '',
      workerId: map['workerId'] ?? '',
      workerName: map['workerName'] ?? '',
      workerPhone: map['workerPhone'] ?? '',
      salary: map['salary'] ?? '',
      salaryPeriod: map['salaryPeriod'] ?? 'per task',
      location: map['location'] ?? '',
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAtMs: map['lastMessageAtMs'] is int
          ? map['lastMessageAtMs']
          : int.tryParse(map['lastMessageAtMs']?.toString() ?? '') ??
              DateTime.now().millisecondsSinceEpoch,
      messages: rawMsgs
          .map((e) => ChatMessage.fromMap(
                Map<String, dynamic>.from(e as Map),
                (e['id'] ?? '').toString(),
              ))
          .toList(),
    );
  }
}
