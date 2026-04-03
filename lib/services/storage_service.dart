import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_friend.dart';
import '../models/api_key_config.dart';
import '../models/chat_room.dart';
import '../models/chat_message.dart';

class StorageService {
  static const String _apiKeyKey = 'api_key';
  static const String _baseUrlKey = 'base_url';
  static const String _providerKey = 'api_provider';
  static const String _modelKey = 'api_model';
  static const String _nicknameKey = 'user_nickname';
  static const String _signatureKey = 'user_signature';

  static Future<SharedPreferences> get _prefs async =>
      await SharedPreferences.getInstance();

  static Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  static Future<File> _getFile(String fileName) async {
    final path = await _localPath;
    return File('$path/$fileName.json');
  }

  // ===== 用户信息 =====
  static Future<String?> getNickname() async {
    final prefs = await _prefs;
    return prefs.getString(_nicknameKey);
  }

  static Future<void> setNickname(String nickname) async {
    final prefs = await _prefs;
    await prefs.setString(_nicknameKey, nickname);
  }

  static Future<String?> getSignature() async {
    final prefs = await _prefs;
    return prefs.getString(_signatureKey);
  }

  static Future<void> setSignature(String signature) async {
    final prefs = await _prefs;
    await prefs.setString(_signatureKey, signature);
  }

  // ===== API Key 和 Base URL (旧版兼容) =====
  static Future<String?> getApiKey() async {
    final prefs = await _prefs;
    return prefs.getString(_apiKeyKey);
  }

  static Future<void> setApiKey(String apiKey) async {
    final prefs = await _prefs;
    await prefs.setString(_apiKeyKey, apiKey);
  }

  static Future<String?> getBaseUrl() async {
    final prefs = await _prefs;
    return prefs.getString(_baseUrlKey);
  }

  static Future<void> setBaseUrl(String baseUrl) async {
    final prefs = await _prefs;
    await prefs.setString(_baseUrlKey, baseUrl);
  }

  static Future<String?> getProvider() async {
    final prefs = await _prefs;
    return prefs.getString(_providerKey);
  }

  static Future<void> setProvider(String provider) async {
    final prefs = await _prefs;
    await prefs.setString(_providerKey, provider);
  }

  static Future<String?> getModel() async {
    final prefs = await _prefs;
    return prefs.getString(_modelKey);
  }

  static Future<void> setModel(String model) async {
    final prefs = await _prefs;
    await prefs.setString(_modelKey, model);
  }

  // ===== API Key 配置列表 =====
  static Future<List<ApiKeyConfig>> getApiKeyConfigs() async {
    try {
      final file = await _getFile('api_key_configs');
      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        return jsonList.map((j) => ApiKeyConfig.fromJson(j)).toList();
      }
    } catch (e) {
      print('Error reading API key configs: $e');
    }
    return [];
  }

  static Future<void> saveApiKeyConfigs(List<ApiKeyConfig> configs) async {
    try {
      final file = await _getFile('api_key_configs');
      final jsonList = configs.map((c) => c.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving API key configs: $e');
    }
  }

  // ===== AI Friends =====
  static Future<List<AiFriend>> getAiFriends() async {
    try {
      final file = await _getFile('ai_friends');
      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        return jsonList.map((json) => AiFriend.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error reading AI friends: $e');
    }
    return [];
  }

  static Future<void> saveAiFriends(List<AiFriend> friends) async {
    try {
      final file = await _getFile('ai_friends');
      final jsonList = friends.map((friend) => friend.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving AI friends: $e');
    }
  }

  // ===== Chat Rooms =====
  static Future<List<ChatRoom>> getChatRooms() async {
    try {
      final file = await _getFile('chat_rooms');
      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        return jsonList.map((json) => ChatRoom.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error reading chat rooms: $e');
    }
    return [];
  }

  static Future<void> saveChatRooms(List<ChatRoom> rooms) async {
    try {
      final file = await _getFile('chat_rooms');
      final jsonList = rooms.map((room) => room.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving chat rooms: $e');
    }
  }

  // ===== Chat Messages =====
  static Future<List<ChatMessage>> getChatMessages(String roomId) async {
    try {
      final file = await _getFile('messages_$roomId');
      if (await file.exists()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = json.decode(contents);
        return jsonList.map((json) => ChatMessage.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error reading messages for room $roomId: $e');
    }
    return [];
  }

  static Future<void> saveChatMessages(String roomId, List<ChatMessage> messages) async {
    try {
      final file = await _getFile('messages_$roomId');
      final jsonList = messages.map((message) => message.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving messages for room $roomId: $e');
    }
  }

  static Future<void> addChatMessage(String roomId, ChatMessage message) async {
    final messages = await getChatMessages(roomId);
    messages.add(message);
    await saveChatMessages(roomId, messages);
  }

  static Future<void> clearChatMessages(String roomId) async {
    try {
      final file = await _getFile('messages_$roomId');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      print('Error clearing messages for room $roomId: $e');
    }
  }
}
