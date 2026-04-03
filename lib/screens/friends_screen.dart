import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import '../widgets/ai_avatar.dart';
import 'chat_screen.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatService>(
      builder: (context, chatService, _) {
        final friends = chatService.friends;

        if (friends.isEmpty) {
          return const Center(child: Text('还没有好友，快去添加一个吧！'));
        }

        return ListView.builder(
          itemCount: friends.length,
          itemBuilder: (context, index) {
            final friend = friends[index];
            final prompt = friend.personalityPrompt;
            final subtitle = prompt.length > 60
                ? '${prompt.substring(0, 60)}...'
                : prompt;

            return Dismissible(
              key: Key(friend.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                color: Colors.red,
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              confirmDismiss: (direction) async {
                return await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('删除好友'),
                    content: Text('确定要删除 ${friend.name} 吗？'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('取消'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('删除'),
                      ),
                    ],
                  ),
                );
              },
              onDismissed: (_) {
                chatService.removeFriend(friend.id);
              },
              child: ListTile(
                leading: AiAvatar(friend: friend),
                title: Text(friend.name),
                subtitle: Text(subtitle),
                onTap: () {
                  // Find existing 1-on-1 room
                  final existingRoom =
                      chatService.rooms.cast<dynamic>().firstWhere(
                    (r) =>
                        r.aiIds.length == 1 &&
                        r.aiIds.first == friend.id &&
                        !r.isGroup,
                    orElse: () => null,
                  );

                  if (existingRoom != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(room: existingRoom),
                      ),
                    );
                  } else {
                    chatService
                        .createRoom(friend.name, [friend.id])
                        .then((_) {
                      final newRoom = chatService.rooms.last;
                      if (!context.mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(room: newRoom),
                        ),
                      );
                    });
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}
