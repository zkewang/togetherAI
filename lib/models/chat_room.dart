import 'package:uuid/uuid.dart';

class ChatRoom {
  final String id;
  final String name;
  final List<String> aiIds;
  final bool isGroup;
  final String? directorApiKeyConfigId; // 群聊裁判 AI 使用的 API 配置

  ChatRoom({
    String? id,
    required this.name,
    required this.aiIds,
    this.isGroup = false,
    this.directorApiKeyConfigId,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'aiIds': aiIds,
      'isGroup': isGroup,
      'directorApiKeyConfigId': directorApiKeyConfigId,
    };
  }

  factory ChatRoom.fromJson(Map<String, dynamic> json) {
    return ChatRoom(
      id: json['id'],
      name: json['name'],
      aiIds: List<String>.from(json['aiIds']),
      isGroup: json['isGroup'] ?? false,
      directorApiKeyConfigId: json['directorApiKeyConfigId'],
    );
  }

  ChatRoom copyWith({
    String? id,
    String? name,
    List<String>? aiIds,
    bool? isGroup,
    String? directorApiKeyConfigId,
  }) {
    return ChatRoom(
      id: id ?? this.id,
      name: name ?? this.name,
      aiIds: aiIds ?? this.aiIds,
      isGroup: isGroup ?? this.isGroup,
      directorApiKeyConfigId:
          directorApiKeyConfigId ?? this.directorApiKeyConfigId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatRoom && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
