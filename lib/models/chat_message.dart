import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';

class ChatMessage {
  final String id;
  final String content;
  final String senderId;
  final String senderName;
  final DateTime timestamp;
  final bool isUser;

  ChatMessage({
    String? id,
    required this.content,
    required this.senderId,
    required this.senderName,
    DateTime? timestamp,
    required this.isUser,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'senderId': senderId,
      'senderName': senderName,
      'timestamp': timestamp.toIso8601String(),
      'isUser': isUser,
    };
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'],
      content: json['content'],
      senderId: json['senderId'],
      senderName: json['senderName'],
      timestamp: DateTime.parse(json['timestamp']),
      isUser: json['isUser'],
    );
  }

  String get formattedTime {
    return DateFormat('HH:mm').format(timestamp);
  }

  String get formattedDate {
    return DateFormat('MMM d, yyyy').format(timestamp);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatMessage && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}