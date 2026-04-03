/// API 提供商配置
class ApiProvider {
  final String id;
  final String name;
  final String baseUrl;
  final List<ApiModel> models;

  const ApiProvider({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.models,
  });
}

/// API 模型配置
class ApiModel {
  final String id;
  final String name;
  final String description;

  const ApiModel({
    required this.id,
    required this.name,
    required this.description,
  });
}

/// 所有支持的 API 提供商
class ApiProviders {
  static const List<ApiProvider> all = [
    ApiProvider(
      id: 'deepseek',
      name: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com',
      models: [
        ApiModel(
          id: 'deepseek-chat',
          name: 'DeepSeek Chat',
          description: '通用对话模型，速度快，性价比高',
        ),
        ApiModel(
          id: 'deepseek-reasoner',
          name: 'DeepSeek Reasoner',
          description: '深度推理模型，擅长数学和逻辑',
        ),
      ],
    ),
  ];

  /// 根据 id 查找提供商
  static ApiProvider? findById(String id) {
    try {
      return all.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
}
