import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/ai_friend.dart';
import '../models/api_key_config.dart';
import '../models/chat_room.dart';
import '../models/chat_message.dart';
import 'storage_service.dart';
import 'ai_service.dart';

class ChatService extends ChangeNotifier {
  List<AiFriend> friends = [];
  List<ChatRoom> rooms = [];
  List<ChatMessage> currentMessages = [];
  List<ApiKeyConfig> apiKeyConfigs = [];
  String? currentRoomId;
  String? typingAiName;
  bool isLoading = false;

  /// 自由轮最大轮数
  static const int _maxFreeRounds = 5;

  ChatRoom? get currentRoom {
    if (currentRoomId == null) return null;
    try {
      return rooms.firstWhere((r) => r.id == currentRoomId);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadAll() async {
    friends = await StorageService.getAiFriends();
    rooms = await StorageService.getChatRooms();
    apiKeyConfigs = await StorageService.getApiKeyConfigs();
    notifyListeners();
  }

  Future<void> loadMessages(String roomId) async {
    currentRoomId = roomId;
    currentMessages = await StorageService.getChatMessages(roomId);
    notifyListeners();
  }

  // ===== API Key Config 管理 =====
  Future<void> addApiKeyConfig(ApiKeyConfig config) async {
    apiKeyConfigs.add(config);
    await StorageService.saveApiKeyConfigs(apiKeyConfigs);
    notifyListeners();
  }

  Future<void> removeApiKeyConfig(String id) async {
    apiKeyConfigs.removeWhere((c) => c.id == id);
    await StorageService.saveApiKeyConfigs(apiKeyConfigs);
    notifyListeners();
  }

  ApiKeyConfig? findApiKeyConfig(String? id) {
    if (id == null) return null;
    try {
      return apiKeyConfigs.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ===== Friend 管理 =====
  Future<void> addFriend(AiFriend friend) async {
    friends.add(friend);
    await StorageService.saveAiFriends(friends);
    notifyListeners();
  }

  Future<void> removeFriend(String id) async {
    friends.removeWhere((f) => f.id == id);
    await StorageService.saveAiFriends(friends);

    final roomsToRemove = rooms.where((r) => r.aiIds.contains(id)).toList();
    for (final room in roomsToRemove) {
      await StorageService.clearChatMessages(room.id);
    }
    rooms.removeWhere((r) => r.aiIds.contains(id));
    await StorageService.saveChatRooms(rooms);
    notifyListeners();
  }

  // ===== Room 管理 =====
  Future<void> createRoom(String name, List<String> aiIds,
      {bool isGroup = false,
      String? directorApiKeyConfigId,
      int preferredFreeRounds = 3}) async {
    final room = ChatRoom(
      name: name,
      aiIds: aiIds,
      isGroup: isGroup,
      directorApiKeyConfigId: directorApiKeyConfigId,
      preferredFreeRounds: preferredFreeRounds,
    );
    rooms.add(room);
    await StorageService.saveChatRooms(rooms);
    notifyListeners();
  }

  Future<void> deleteRoom(String id) async {
    rooms.removeWhere((r) => r.id == id);
    await StorageService.saveChatRooms(rooms);
    await StorageService.clearChatMessages(id);
    if (currentRoomId == id) {
      currentRoomId = null;
      currentMessages = [];
    }
    notifyListeners();
  }

  // ===== 消息发送入口 =====
  Future<void> sendMessage(String content) async {
    if (currentRoomId == null || currentRoom == null) return;

    final nickname = await StorageService.getNickname();
    final senderName =
        (nickname != null && nickname.isNotEmpty) ? nickname : '我';

    final userMsg = ChatMessage(
      content: content,
      senderId: 'user',
      senderName: senderName,
      isUser: true,
    );
    currentMessages.add(userMsg);
    await StorageService.addChatMessage(currentRoomId!, userMsg);
    notifyListeners();

    isLoading = true;
    notifyListeners();

    try {
      if (currentRoom!.isGroup && currentRoom!.aiIds.length > 1) {
        await _sendGroupChat(senderName);
      } else {
        await _sendSingleChat();
      }
    } finally {
      typingAiName = null;
      isLoading = false;
      notifyListeners();
    }
  }

  // ===== 单聊逻辑 =====
  Future<void> _sendSingleChat() async {
    final aiId = currentRoom!.aiIds.first;
    AiFriend? ai;
    try {
      ai = friends.firstWhere((f) => f.id == aiId);
    } catch (_) {
      return;
    }

    final apiConfig = findApiKeyConfig(ai.apiKeyConfigId);
    if (apiConfig == null) {
      await _addErrorMessage(ai, '该 AI 伙伴未关联 API 配置，请在好友设置中选择。');
      return;
    }

    typingAiName = ai.name;
    notifyListeners();

    // 构建单聊消息
    final msgs = <Map<String, String>>[];
    msgs.add({
      'role': 'system',
      'content':
          '${ai.personalityPrompt}\n你在一个聊天中，表现得自然、有个性、有情感。用中文回复。',
    });

    for (final msg in currentMessages) {
      if (msg.senderId == ai.id) {
        msgs.add({'role': 'assistant', 'content': msg.content});
      } else {
        msgs.add({'role': 'user', 'content': msg.content});
      }
    }

    try {
      final response = await AiService.sendMessage(
        messages: msgs,
        modelName: apiConfig.modelId,
        apiKey: apiConfig.apiKey,
        providerId: apiConfig.providerId,
      );
      await _addAiMessage(ai, response);
    } on AiServiceException catch (e) {
      await _addErrorMessage(ai, e.message);
    }
  }

  // ===== 群聊逻辑（裁判 AI 编排） =====
  Future<void> _sendGroupChat(String userName) async {
    // 收集群聊中所有 AI
    final groupAis = <AiFriend>[];
    for (final aiId in currentRoom!.aiIds) {
      try {
        groupAis.add(friends.firstWhere((f) => f.id == aiId));
      } catch (_) {
        // skip missing friends
      }
    }
    if (groupAis.isEmpty) return;

    // ---- 第一轮：所有 AI 必答 ----
    for (final ai in groupAis) {
      final apiConfig = findApiKeyConfig(ai.apiKeyConfigId);
      if (apiConfig == null) {
        await _addErrorMessage(ai, '该 AI 伙伴未关联 API 配置。');
        continue;
      }

      typingAiName = ai.name;
      notifyListeners();

      final msgs = _buildGroupMessages(ai, groupAis, userName);

      try {
        final response = await AiService.sendMessage(
          messages: msgs,
          modelName: apiConfig.modelId,
          apiKey: apiConfig.apiKey,
          providerId: apiConfig.providerId,
        );
        await _addAiMessage(ai, response);
      } on AiServiceException catch (e) {
        await _addErrorMessage(ai, e.message);
      }
    }

    // ---- 自由轮：裁判 AI 编排 ----
    // 使用群聊指定的裁判 API 配置，或回退到第一个 AI 的配置
    final directorConfig =
        findApiKeyConfig(currentRoom!.directorApiKeyConfigId) ??
            _findDirectorApiConfig(groupAis);
    if (directorConfig == null) return; // 没有可用配置则结束

    final maxRounds = currentRoom!.preferredFreeRounds;
    for (int round = 0; round < _maxFreeRounds; round++) {
      // 调用裁判 AI，传入轮次和用户期望
      final directive =
          await _callDirector(directorConfig, groupAis, userName,
              currentRound: round, preferredRounds: maxRounds);

      if (directive == null || directive.done || directive.nextNames.isEmpty) {
        break; // 对话自然结束
      }

      // 只让被点名的 AI 发言
      for (final name in directive.nextNames) {
        final ai = groupAis.where((a) => a.name == name).firstOrNull;
        if (ai == null) continue;

        final apiConfig = findApiKeyConfig(ai.apiKeyConfigId);
        if (apiConfig == null) continue;

        typingAiName = ai.name;
        notifyListeners();

        final msgs = _buildGroupMessages(ai, groupAis, userName);

        try {
          final response = await AiService.sendMessage(
            messages: msgs,
            modelName: apiConfig.modelId,
            apiKey: apiConfig.apiKey,
            providerId: apiConfig.providerId,
          );
          await _addAiMessage(ai, response);
        } on AiServiceException catch (e) {
          await _addErrorMessage(ai, e.message);
        }
      }
    }
  }

  // ===== 构建群聊 System Prompt =====
  String _buildGroupSystemPrompt(
      AiFriend ai, List<AiFriend> allAis, String userName) {
    final memberList = StringBuffer();
    memberList.writeln('- $userName（真实用户）');
    for (final a in allAis) {
      final desc = a.personalityPrompt.length > 50
          ? '${a.personalityPrompt.substring(0, 50)}...'
          : a.personalityPrompt;
      final tag = a.id == ai.id ? '（你自己）' : '';
      memberList.writeln('- ${a.name}$tag：$desc');
    }

    return '''你是「${ai.name}」，${ai.personalityPrompt}

你正在一个名为「${currentRoom!.name}」的群聊中。

群聊成员：
$memberList
你要像真人一样参与群聊。你可以回应群里任何人的消息，不只是用户的。
表现得自然、有个性、有情感。用中文回复。
不要在回复开头加上你的名字或前缀，直接说内容。
回复要简洁自然，像真人在群里聊天一样，不要太长。''';
  }

  // ===== 构建群聊消息历史 =====
  List<Map<String, String>> _buildGroupMessages(
      AiFriend ai, List<AiFriend> allAis, String userName) {
    final msgs = <Map<String, String>>[];

    // System prompt
    msgs.add({
      'role': 'system',
      'content': _buildGroupSystemPrompt(ai, allAis, userName),
    });

    // 消息历史：自己的消息 = assistant，其他人 = user（带名字前缀）
    for (final msg in currentMessages) {
      if (msg.senderId == ai.id) {
        msgs.add({'role': 'assistant', 'content': msg.content});
      } else {
        final prefix = msg.isUser ? userName : msg.senderName;
        msgs.add({'role': 'user', 'content': '[$prefix]: ${msg.content}'});
      }
    }

    return msgs;
  }

  // ===== 裁判 AI =====
  ApiKeyConfig? _findDirectorApiConfig(List<AiFriend> groupAis) {
    for (final ai in groupAis) {
      final config = findApiKeyConfig(ai.apiKeyConfigId);
      if (config != null) return config;
    }
    return null;
  }

  Future<_DirectorResult?> _callDirector(
    ApiKeyConfig config,
    List<AiFriend> groupAis,
    String userName, {
    required int currentRound,
    required int preferredRounds,
  }) async {
    // 构建成员列表（含性格，帮助裁判理解每个人的反应倾向）
    final memberList = StringBuffer();
    memberList.writeln('- $userName（真实用户，不能被点名）');
    for (final a in groupAis) {
      final desc = a.personalityPrompt.length > 60
          ? '${a.personalityPrompt.substring(0, 60)}...'
          : a.personalityPrompt;
      memberList.writeln('- ${a.name}：$desc');
    }

    // 找到用户最近一条消息（对话的起因）
    String userOriginalMessage = '';
    for (final msg in currentMessages.reversed) {
      if (msg.isUser) {
        userOriginalMessage = msg.content;
        break;
      }
    }

    // 取最近 15 条消息作为上下文
    final recentMsgs = currentMessages.length > 15
        ? currentMessages.sublist(currentMessages.length - 15)
        : currentMessages;

    final chatLog = StringBuffer();
    for (final msg in recentMsgs) {
      final name = msg.isUser ? userName : msg.senderName;
      chatLog.writeln('[$name]: ${msg.content}');
    }

    final systemPrompt = '''你是一个群聊导演，负责让群聊对话自然流畅，像真人群聊一样。

群聊成员：
$memberList

用户发起这轮对话的原始消息：「$userOriginalMessage」

最近的完整对话：
$chatLog

当前是第 ${currentRound + 1} 轮自由对话。用户希望大约进行 $preferredRounds 轮自由对话，请将此作为参考但不要机械遵循——如果对话确实精彩、有争议或有新话题展开，可以超出；如果对话已经没什么新意，即使没到轮数也应该结束。

判断是否继续的依据：
- 用户的消息是开放性话题（如讨论、求意见、争论）→ 倾向继续
- 用户的消息是简单问答（如问时间、问事实）→ 回答完就该结束
- 有人提出了新观点、反驳、追问 → 应该继续
- 有人被直接提到或被问到 → 该人应该回应
- 对话进入了互相附和、重复内容 → 应该结束
- 所有人都表达了观点，没有新信息 → 应该结束
- 当前轮次远超用户期望且对话已平稳 → 倾向结束

谁应该发言：
- 只选那些根据性格和话题真正会想说话的人
- 不要让每个人都说，真实群聊中很多人是潜水的
- 如果某人已经连续说了多次，可以让其休息

请严格只输出 JSON，不要输出任何其他内容：
{"next":["要发言的AI名字"],"done":false}
如果对话应该结束：{"next":[],"done":true}''';

    final msgs = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': '请判断。'},
    ];

    try {
      final response = await AiService.sendMessage(
        messages: msgs,
        modelName: config.modelId,
        apiKey: config.apiKey,
        providerId: config.providerId,
      );
      return _parseDirectorResponse(response);
    } catch (e) {
      // 裁判调用失败，静默结束自由轮
      return _DirectorResult(nextNames: [], done: true);
    }
  }

  _DirectorResult _parseDirectorResponse(String response) {
    try {
      // 尝试从回复中提取 JSON（AI 可能会包裹在 markdown 代码块中）
      String jsonStr = response.trim();

      // 去掉 markdown 代码块
      if (jsonStr.contains('```')) {
        final match = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(jsonStr);
        if (match != null) {
          jsonStr = match.group(1)!.trim();
        }
      }

      final data = json.decode(jsonStr) as Map<String, dynamic>;
      final nextNames = (data['next'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      final done = data['done'] as bool? ?? false;
      return _DirectorResult(nextNames: nextNames, done: done);
    } catch (_) {
      // 解析失败，结束自由轮
      return _DirectorResult(nextNames: [], done: true);
    }
  }

  // ===== 工具方法 =====
  Future<void> _addAiMessage(AiFriend ai, String content) async {
    final aiMsg = ChatMessage(
      content: content,
      senderId: ai.id,
      senderName: ai.name,
      isUser: false,
    );
    currentMessages.add(aiMsg);
    await StorageService.addChatMessage(currentRoomId!, aiMsg);
    notifyListeners();
  }

  Future<void> _addErrorMessage(AiFriend ai, String error) async {
    final errorMsg = ChatMessage(
      content: '错误：$error',
      senderId: ai.id,
      senderName: ai.name,
      isUser: false,
    );
    currentMessages.add(errorMsg);
    await StorageService.addChatMessage(currentRoomId!, errorMsg);
    notifyListeners();
  }

  Future<void> clearChat(String roomId) async {
    await StorageService.clearChatMessages(roomId);
    if (currentRoomId == roomId) {
      currentMessages = [];
    }
    notifyListeners();
  }
}

/// 裁判 AI 的判断结果
class _DirectorResult {
  final List<String> nextNames;
  final bool done;

  _DirectorResult({required this.nextNames, required this.done});
}
