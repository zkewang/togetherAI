import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/chat_room.dart';
import '../services/chat_service.dart';
import '../theme/app_theme.dart';
import '../widgets/message_bubble.dart';
import '../widgets/typing_indicator.dart';

class ChatScreen extends StatefulWidget {
  final ChatRoom room;

  const ChatScreen({super.key, required this.room});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatService>().loadMessages(widget.room.id);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();
    context.read<ChatService>().sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.room.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                context.read<ChatService>().clearChat(widget.room.id);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'clear',
                child: Text('清空聊天'),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<ChatService>(
        builder: (context, chatService, _) {
          final messages = chatService.currentMessages;
          final hasTyping = chatService.typingAiName != null;
          final itemCount = messages.length + (hasTyping ? 1 : 0);

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  reverse: true,
                  itemCount: itemCount,
                  itemBuilder: (context, index) {
                    if (hasTyping && index == 0) {
                      return TypingIndicator(
                          aiName: chatService.typingAiName!);
                    }

                    final msgIndex = hasTyping
                        ? messages.length - index
                        : messages.length - 1 - index;

                    if (msgIndex < 0 || msgIndex >= messages.length) {
                      return const SizedBox.shrink();
                    }

                    final msg = messages[msgIndex];
                    Color? senderColor;
                    if (!msg.isUser) {
                      try {
                        final friend = chatService.friends
                            .firstWhere((f) => f.id == msg.senderId);
                        senderColor =
                            AppTheme.hexToColor(friend.avatarColor);
                      } catch (_) {
                        senderColor = Colors.grey;
                      }
                    }

                    return MessageBubble(
                      message: msg,
                      senderColor: senderColor,
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                color: Theme.of(context).appBarTheme.backgroundColor,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: '输入消息...',
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: chatService.isLoading ? null : _send,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
