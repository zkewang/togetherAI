你是Flutter开发专家。项目已在 D:\projects\ai-chat-app 创建好。

已有文件（请先阅读它们）：
- lib/main.dart
- lib/models/ai_friend.dart
- lib/models/chat_message.dart
- lib/models/chat_room.dart
- lib/services/storage_service.dart

注意：StorageService 的所有方法都是 async（返回 Future），调用时需要 await。

请依次创建以下所有文件（完整可运行的Dart代码，不能省略内容）：

1. lib/theme/app_theme.dart
   - class AppTheme
   - static ThemeData get darkTheme: Material3，深紫色主色 #7C4DFF，背景 #12121F，卡片 #1E1E2E
   - static ThemeData get lightTheme
   - static Color hexToColor(String hex)

2. lib/services/ai_service.dart
   - class AiServiceException implements Exception
   - class AiService with static method:
     Future<String> sendMessage({required List<Map<String,String>> messages, required String modelName})
   - await StorageService.getApiKey() 和 await StorageService.getBaseUrl()
   - POST 到 $baseUrl/v1/chat/completions，Authorization: Bearer $apiKey
   - 默认 baseUrl: https://api.together.xyz
   - 返回 choices[0].message.content

3. lib/services/chat_service.dart
   - class ChatService extends ChangeNotifier
   - 状态字段: List<AiFriend> friends, List<ChatRoom> rooms, List<ChatMessage> currentMessages, String? currentRoomId, String? typingAiName, bool isLoading
   - Future<void> loadAll() — await StorageService.getAiFriends() 和 getChatRooms()
   - Future<void> loadMessages(String roomId)
   - Future<void> addFriend(AiFriend friend)
   - Future<void> removeFriend(String id) — 同时删除相关房间和消息
   - Future<void> createRoom(String name, List<String> aiIds, {bool isGroup = false})
   - Future<void> deleteRoom(String id)
   - Future<void> sendMessage(String content) — 核心逻辑：
     a. 创建用户消息，加入列表，await StorageService.addChatMessage
     b. 对 currentRoom 中每个 AI 依次：
        - typingAiName = ai.name; notifyListeners()
        - 构建 messages 列表: system prompt(AI个性) + 历史消息(该AI的消息role=assistant，其他所有消息role=user，其他AI消息加"[名字]: "前缀)
        - await AiService.sendMessage(messages: msgs, modelName: ai.modelName)
        - 创建AI的 ChatMessage，加入列表，await StorageService.addChatMessage
        - notifyListeners()
     c. typingAiName = null; isLoading = false; notifyListeners()
   - Future<void> clearChat(String roomId)
   - ChatRoom? get currentRoom — 从 rooms 找 currentRoomId 对应的

4. lib/widgets/ai_avatar.dart
   - class AiAvatar extends StatelessWidget
   - 参数: AiFriend friend, double radius = 20
   - CircleAvatar，背景色 AppTheme.hexToColor(friend.avatarColor)
   - 显示 friend.name[0].toUpperCase()，白色粗体

5. lib/widgets/typing_indicator.dart
   - class TypingIndicator extends StatefulWidget，参数 String aiName
   - AnimationController，3个圆点依次跳动（staggered）
   - 显示 "$aiName is typing..."

6. lib/widgets/message_bubble.dart
   - class MessageBubble extends StatelessWidget
   - 参数: ChatMessage message, Color? senderColor
   - isUser=true: 右对齐，主题色气泡
   - isUser=false: 左对齐，深色气泡，左侧显示头像（CircleAvatar用senderColor）
   - 显示 senderName（非用户时）和 message.formattedTime
   - 圆角气泡

7. lib/screens/settings_screen.dart
   - class SettingsScreen extends StatefulWidget
   - TextEditingController for apiKey (obscureText: true, toggle可见) 和 baseUrl
   - initState 时 await StorageService.getApiKey/getBaseUrl 加载
   - 保存按钮: await StorageService.setApiKey/setBaseUrl
   - SnackBar 提示保存成功

8. lib/screens/add_friend_screen.dart
   - class AddFriendScreen extends StatefulWidget
   - 表单: name, personalityPrompt(multiline), modelName(默认 meta-llama/Llama-3-8b-chat-hf)
   - 颜色选择器: 12个预设颜色网格，点击选中（加勾）
   - 验证: name 不能为空
   - 提交: chatService.addFriend(AiFriend(...))，Navigator.pop

9. lib/screens/friends_screen.dart
   - class FriendsScreen extends StatelessWidget
   - Consumer<ChatService>
   - ListView 显示每个 AiFriend：AiAvatar + 名字 + 个性简介前50字
   - 点击: 先查找是否已有1对1房间，没有则 chatService.createRoom，然后 Navigator.push ChatScreen
   - Dismissible 滑动删除（确认弹窗）
   - FAB 跳转 AddFriendScreen

10. lib/screens/chat_screen.dart
    - class ChatScreen extends StatefulWidget，参数 ChatRoom room
    - initState: chatService.loadMessages(room.id)
    - ListView.builder 倒序显示消息（reverse: true）
    - 每条消息找对应 AI 的颜色（从 chatService.friends 查）
    - chatService.typingAiName != null 时显示 TypingIndicator
    - 底部: TextField + 发送按钮（chatService.isLoading 时禁用）
    - AppBar: 房间名，popup menu "Clear chat" → chatService.clearChat

11. lib/screens/home_screen.dart
    - class HomeScreen extends StatefulWidget
    - BottomNavigationBar: 聊天(Icons.chat)，好友(Icons.people)，设置(Icons.settings)
    - 聊天Tab: Consumer<ChatService>，ListView 显示 chatService.rooms
      - ListTile: 房间名，最后一条消息预览（需要从存储读或直接显示"Tap to chat"）
      - 点击 → ChatScreen
    - FAB（仅聊天Tab可见）: 创建群聊弹窗，输入群名，多选AI好友，chatService.createRoom(isGroup: true)
    - 好友Tab: FriendsScreen()
    - 设置Tab: SettingsScreen()

12. 更新 lib/main.dart:
    - import provider, 所有screens/services/theme
    - ChangeNotifierProvider<ChatService>
    - Consumer<ChatService> 在 builder 里 chatService.loadAll()（用 FutureBuilder 或 WidgetsBinding.instance.addPostFrameCallback）
    - MaterialApp(title: 'TogetherAI', theme: AppTheme.darkTheme, home: HomeScreen())

创建完所有文件后，运行 flutter analyze 检查错误，如有错误请修复。
不要运行 flutter pub get。
