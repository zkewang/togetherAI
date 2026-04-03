You are a Flutter expert. The project is at D:\projects\ai-chat-app.

Existing files (read them first):
- lib/main.dart
- lib/models/ai_friend.dart (id, name, avatarColor hex, personalityPrompt, modelName)
- lib/models/chat_message.dart (id, content, senderId, senderName, timestamp, isUser, formattedTime)
- lib/models/chat_room.dart (id, name, aiIds List<String>, isGroup)
- lib/services/storage_service.dart (ALL methods are async Future, use await)

Create ALL of the following files with complete, runnable Dart code:

1. lib/theme/app_theme.dart
   - class AppTheme with static ThemeData get darkTheme (Material3, primary #7C4DFF, scaffold bg #12121F, card #1E1E2E, appBar #1A1A2E)
   - static ThemeData get lightTheme
   - static Color hexToColor(String hex)

2. lib/services/ai_service.dart
   - class AiServiceException implements Exception { final String message; final int? statusCode; }
   - class AiService with:
     static Future<String> sendMessage({required List<Map<String,String>> messages, required String modelName})
     - await StorageService.getApiKey() and await StorageService.getBaseUrl()
     - POST to $baseUrl/v1/chat/completions with Authorization: Bearer $apiKey
     - default baseUrl: https://api.together.xyz
     - return choices[0].message.content
     - 60 second timeout

3. lib/services/chat_service.dart
   - class ChatService extends ChangeNotifier
   - fields: List<AiFriend> friends=[], List<ChatRoom> rooms=[], List<ChatMessage> currentMessages=[], String? currentRoomId, String? typingAiName, bool isLoading=false
   - ChatRoom? get currentRoom
   - Future<void> loadAll() - await StorageService.getAiFriends() and getChatRooms()
   - Future<void> loadMessages(String roomId)
   - Future<void> addFriend(AiFriend friend)
   - Future<void> removeFriend(String id) - also remove related rooms and messages
   - Future<void> createRoom(String name, List<String> aiIds, {bool isGroup = false})
   - Future<void> deleteRoom(String id)
   - Future<void> sendMessage(String content):
     a. Create user ChatMessage, add to currentMessages, await StorageService.addChatMessage
     b. notifyListeners()
     c. Set isLoading=true
     d. For each aiId in currentRoom.aiIds:
        - Find AiFriend from friends list
        - typingAiName = ai.name; notifyListeners()
        - Build msgs: [{role:'system', content: ai.personalityPrompt + ' You are in a chat. Be yourself, have personality, emotions.'}]
          Then for each msg in currentMessages (except the one just added):
            if msg.senderId == ai.id: role='assistant', content=msg.content
            else: role='user', content= (msg.isUser ? msg.content : '[${msg.senderName}]: ${msg.content}')
          Add final user message
        - try: response = await AiService.sendMessage(messages: msgs, modelName: ai.modelName)
          Create AI ChatMessage(content: response, senderId: ai.id, senderName: ai.name, isUser: false)
          currentMessages.add(aiMsg); await StorageService.addChatMessage(currentRoomId!, aiMsg)
          notifyListeners()
          catch AiServiceException: create error message
     e. typingAiName = null; isLoading = false; notifyListeners()
   - Future<void> clearChat(String roomId)

4. lib/widgets/ai_avatar.dart
   - class AiAvatar extends StatelessWidget, params: AiFriend friend, double radius=20
   - CircleAvatar bg=AppTheme.hexToColor(friend.avatarColor), child=Text(friend.name[0].toUpperCase(), white bold)

5. lib/widgets/typing_indicator.dart
   - class TypingIndicator extends StatefulWidget, param: String aiName
   - SingleTickerProviderStateMixin, AnimationController repeat
   - Row with 3 animated dots (staggered intervals using CurvedAnimation)
   - Show "$aiName is typing..."

6. lib/widgets/message_bubble.dart
   - class MessageBubble extends StatelessWidget
   - params: ChatMessage message, Color? senderColor
   - isUser: right-aligned, primary color bubble, no name
   - !isUser: left-aligned, dark bubble (Color(0xFF2A2A3E)), show CircleAvatar(bg=senderColor) + senderName above content
   - Bottom right: formattedTime in small grey text
   - Rounded corners radius 16 (top-left 4 for AI, top-right 4 for user)

7. lib/screens/settings_screen.dart
   - class SettingsScreen extends StatefulWidget
   - TextEditingController for apiKey and baseUrl
   - initState: load from StorageService with addPostFrameCallback
   - apiKey field: obscureText toggle with eye icon
   - Save button: await StorageService.setApiKey/setBaseUrl, show SnackBar "Settings saved"

8. lib/screens/add_friend_screen.dart
   - class AddFriendScreen extends StatefulWidget
   - Form with GlobalKey<FormState>
   - Fields: name (required), personalityPrompt (multiline, 4 lines), modelName (default: meta-llama/Llama-3-8b-chat-hf)
   - Color picker: grid of 12 preset colors, selected shows check icon
   - Preset colors: #E53935, #8E24AA, #1E88E5, #00897B, #43A047, #FB8C00, #F4511E, #6D4C41, #546E7A, #3949AB, #00ACC1, #7CB342
   - Submit: validate, chatService.addFriend(AiFriend(name:..., avatarColor:selectedColor, personalityPrompt:..., modelName:...)), Navigator.pop

9. lib/screens/friends_screen.dart
   - class FriendsScreen extends StatelessWidget
   - Consumer<ChatService>
   - ListView of AiFriend with AiAvatar + name + first 60 chars of personalityPrompt
   - onTap: find existing 1-on-1 room (rooms where aiIds=[friend.id] && !isGroup), if none create one, Navigator.push ChatScreen
   - Dismissible swipe-to-delete with confirmDismiss dialog
   - FAB → Navigator.push AddFriendScreen

10. lib/screens/chat_screen.dart
    - class ChatScreen extends StatefulWidget, param: ChatRoom room
    - initState: WidgetsBinding.instance.addPostFrameCallback → chatService.loadMessages(room.id)
    - Consumer<ChatService>
    - ListView.builder reverse:true, itemCount = currentMessages.length + (typingAiName!=null ? 1 : 0)
    - For typing indicator: show TypingIndicator(aiName: typingAiName!) as first item (index 0 in reversed)
    - Each message: find senderColor from friends list
    - MessageBubble(message: msg, senderColor: color)
    - Bottom: Row with TextField (expand) + IconButton send (disabled when isLoading)
    - AppBar: room.name, PopupMenuButton with "Clear chat" item → chatService.clearChat(room.id)

11. lib/screens/home_screen.dart
    - class HomeScreen extends StatefulWidget
    - BottomNavigationBar: index 0=Chats(Icons.chat_bubble_outline), 1=Friends(Icons.people_outline), 2=Settings(Icons.settings_outlined)
    - Tab 0 body: Consumer<ChatService>, ListView of rooms:
      ListTile: leading CircleAvatar with room name initial, title room.name, subtitle "Tap to chat"
      onTap → Navigator.push ChatScreen(room: room)
      Empty state: center text "No chats yet. Add AI friends and start chatting!"
    - FAB (only tab 0): showDialog to create group chat:
      - TextField for group name
      - CheckboxListTile for each friend to select
      - Confirm: chatService.createRoom(name, selectedIds, isGroup:true)
    - Tab 1 body: FriendsScreen()
    - Tab 2 body: SettingsScreen()

12. Update lib/main.dart:
    - Replace entire file
    - imports: flutter/material.dart, provider, all screens, services, theme
    - void main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const MyApp()); }
    - class MyApp extends StatelessWidget
    - ChangeNotifierProvider<ChatService>(create: (_) => ChatService(), child: MaterialApp(...))
    - MaterialApp: title='TogetherAI', theme=AppTheme.darkTheme, home=const _AppLoader()
    - class _AppLoader extends StatefulWidget: initState calls chatService.loadAll() via addPostFrameCallback
    - Shows HomeScreen() after loading

After creating all files, run: flutter analyze
If there are errors, fix them all before finishing.
Do NOT run flutter pub get.
