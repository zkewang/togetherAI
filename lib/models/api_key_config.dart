import 'package:uuid/uuid.dart';

/// API Key 配置 - 用户可添加多个命名的 API Key
class ApiKeyConfig {
  final String id;
  final String name; // 用户自定义名称，如 "我的DeepSeek"
  final String providerId; // 提供商 id，如 "deepseek"
  final String apiKey;
  final String modelId; // 具体模型，如 "deepseek-chat"

  ApiKeyConfig({
    String? id,
    required this.name,
    required this.providerId,
    required this.apiKey,
    required this.modelId,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'providerId': providerId,
      'apiKey': apiKey,
      'modelId': modelId,
    };
  }

  factory ApiKeyConfig.fromJson(Map<String, dynamic> json) {
    return ApiKeyConfig(
      id: json['id'],
      name: json['name'],
      providerId: json['providerId'],
      apiKey: json['apiKey'],
      modelId: json['modelId'],
    );
  }

  ApiKeyConfig copyWith({
    String? id,
    String? name,
    String? providerId,
    String? apiKey,
    String? modelId,
  }) {
    return ApiKeyConfig(
      id: id ?? this.id,
      name: name ?? this.name,
      providerId: providerId ?? this.providerId,
      apiKey: apiKey ?? this.apiKey,
      modelId: modelId ?? this.modelId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ApiKeyConfig && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
