import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/api_provider.dart';
import '../services/chat_service.dart';
import 'add_friend_screen.dart';
import 'chat_screen.dart';
import 'friends_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 伙伴'),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          _ChatsTab(),
          FriendsScreen(),
          SettingsScreen(),
        ],
      ),
      floatingActionButton: _buildFab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: '聊天',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: '好友',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: '设置',
          ),
        ],
      ),
    );
  }

  Widget? _buildFab() {
    if (_currentIndex == 0) {
      return FloatingActionButton(
        onPressed: () => _showCreateGroupDialog(context),
        child: const Icon(Icons.group_add),
      );
    } else if (_currentIndex == 1) {
      return FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddFriendScreen()),
          );
        },
        child: const Icon(Icons.add),
      );
    }
    return null;
  }

  void _showCreateGroupDialog(BuildContext context) {
    final chatService = context.read<ChatService>();
    final nameController = TextEditingController();
    final selectedIds = <String>{};
    String? selectedDirectorConfigId;
    int preferredRounds = 3;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final configs = chatService.apiKeyConfigs;

            return AlertDialog(
              title: const Text('创建群聊'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration:
                          const InputDecoration(labelText: '群聊名称'),
                    ),
                    const SizedBox(height: 16),

                    // 选择群聊成员
                    const Text('选择群成员',
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 4),
                    ...chatService.friends.map((friend) {
                      return CheckboxListTile(
                        title: Text(friend.name),
                        value: selectedIds.contains(friend.id),
                        onChanged: (val) {
                          setDialogState(() {
                            if (val == true) {
                              selectedIds.add(friend.id);
                            } else {
                              selectedIds.remove(friend.id);
                            }
                          });
                        },
                      );
                    }),

                    // 选择裁判 AI 使用的 API 配置
                    if (selectedIds.length >= 2) ...[
                      const SizedBox(height: 12),
                      const Text('裁判 AI 配置',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
                      const Text('用于协调群聊中 AI 的发言顺序',
                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 8),
                      ...configs.map((config) {
                        final isSelected =
                            selectedDirectorConfigId == config.id;
                        final provider =
                            ApiProviders.findById(config.providerId);
                        final model = provider?.models
                            .where((m) => m.id == config.modelId)
                            .firstOrNull;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: InkWell(
                            onTap: () {
                              setDialogState(() {
                                selectedDirectorConfigId = config.id;
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.1)
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey.shade300,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle
                                        : Icons.circle_outlined,
                                    size: 18,
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${config.name}（${model?.name ?? config.modelId}）',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],

                    // 自由对话轮数设置
                    if (selectedIds.length >= 2) ...[
                      const SizedBox(height: 16),
                      const Text('自由对话轮数',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
                      const Text(
                          '裁判 AI 会参考此设置，但会根据对话热度灵活调整',
                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Slider(
                              value: preferredRounds.toDouble(),
                              min: 1,
                              max: 10,
                              divisions: 9,
                              label: '$preferredRounds 轮',
                              onChanged: (v) {
                                setDialogState(
                                    () => preferredRounds = v.round());
                              },
                            ),
                          ),
                          SizedBox(
                            width: 50,
                            child: Text(
                              '$preferredRounds 轮',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('取消'),
                ),
                TextButton(
                  onPressed: () {
                    if (nameController.text.trim().isNotEmpty &&
                        selectedIds.isNotEmpty) {
                      chatService.createRoom(
                        nameController.text.trim(),
                        selectedIds.toList(),
                        isGroup: true,
                        directorApiKeyConfigId: selectedDirectorConfigId,
                        preferredFreeRounds: preferredRounds,
                      );
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('创建'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ChatsTab extends StatelessWidget {
  const _ChatsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatService>(
      builder: (context, chatService, _) {
        final rooms = chatService.rooms;

        if (rooms.isEmpty) {
          return const Center(
            child: Text('还没有聊天，添加 AI 好友开始聊天吧！'),
          );
        }

        return ListView.builder(
          itemCount: rooms.length,
          itemBuilder: (context, index) {
            final room = rooms[index];
            return ListTile(
              leading: CircleAvatar(
                child: Text(room.name[0].toUpperCase()),
              ),
              title: Text(room.name),
              subtitle: const Text('点击开始聊天'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(room: room),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
