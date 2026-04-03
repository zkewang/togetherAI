import 'package:uuid/uuid.dart';

class AiFriend {
  final String id;
  final String name;
  final String avatarColor; // Hex color string
  final String personalityPrompt;
  final String modelName;
  final String? apiKeyConfigId; // 关联的 API Key 配置 ID

  AiFriend({
    String? id,
    required this.name,
    required this.avatarColor,
    required this.personalityPrompt,
    this.modelName = 'deepseek-chat',
    this.apiKeyConfigId,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'avatarColor': avatarColor,
      'personalityPrompt': personalityPrompt,
      'modelName': modelName,
      'apiKeyConfigId': apiKeyConfigId,
    };
  }

  factory AiFriend.fromJson(Map<String, dynamic> json) {
    return AiFriend(
      id: json['id'],
      name: json['name'],
      avatarColor: json['avatarColor'],
      personalityPrompt: json['personalityPrompt'],
      modelName: json['modelName'] ?? 'deepseek-chat',
      apiKeyConfigId: json['apiKeyConfigId'],
    );
  }

  AiFriend copyWith({
    String? id,
    String? name,
    String? avatarColor,
    String? personalityPrompt,
    String? modelName,
    String? apiKeyConfigId,
  }) {
    return AiFriend(
      id: id ?? this.id,
      name: name ?? this.name,
      avatarColor: avatarColor ?? this.avatarColor,
      personalityPrompt: personalityPrompt ?? this.personalityPrompt,
      modelName: modelName ?? this.modelName,
      apiKeyConfigId: apiKeyConfigId ?? this.apiKeyConfigId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AiFriend && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
