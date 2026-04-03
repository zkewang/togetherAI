import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api_provider.dart';

class AiServiceException implements Exception {
  final String message;
  final int? statusCode;

  AiServiceException(this.message, {this.statusCode});

  @override
  String toString() => 'AiServiceException: $message (statusCode: $statusCode)';
}

class AiService {
  /// 发送消息到 AI API
  /// [apiKey] 和 [providerId] 由调用方根据伙伴的 ApiKeyConfig 传入
  /// [modelName] 使用 ApiKeyConfig 中配置的模型
  static Future<String> sendMessage({
    required List<Map<String, String>> messages,
    required String modelName,
    required String apiKey,
    required String providerId,
  }) async {
    if (apiKey.isEmpty) {
      throw AiServiceException('API 密钥为空，请在设置中配置。');
    }

    final provider = ApiProviders.findById(providerId);
    if (provider == null) {
      throw AiServiceException('未知的 API 提供商: $providerId');
    }

    final url = Uri.parse('${provider.baseUrl}/v1/chat/completions');

    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $apiKey',
            },
            body: json.encode({
              'model': modelName,
              'messages': messages,
              'stream': false,
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['choices'][0]['message']['content'] as String;
      } else {
        throw AiServiceException(
          'API 请求失败: ${response.body}',
          statusCode: response.statusCode,
        );
      }
    } on AiServiceException {
      rethrow;
    } catch (e) {
      throw AiServiceException('网络错误: $e');
    }
  }
}
