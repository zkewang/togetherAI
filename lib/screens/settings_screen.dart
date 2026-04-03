import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/api_key_config.dart';
import '../models/api_provider.dart';
import '../services/chat_service.dart';
import '../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nicknameController = TextEditingController();
  final _signatureController = TextEditingController();
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSettings());
  }

  Future<void> _loadSettings() async {
    final nickname = await StorageService.getNickname();
    final signature = await StorageService.getSignature();
    _nicknameController.text = nickname ?? '';
    _signatureController.text = signature ?? '';
    setState(() => _isLoaded = true);
  }

  Future<void> _saveUserInfo() async {
    await StorageService.setNickname(_nicknameController.text.trim());
    await StorageService.setSignature(_signatureController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('用户信息已保存')),
      );
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  void _showAddApiKeyDialog() {
    final nameController = TextEditingController();
    final apiKeyController = TextEditingController();
    String? selectedProviderId;
    String? selectedModelId;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final provider = selectedProviderId != null
                ? ApiProviders.findById(selectedProviderId!)
                : null;

            return AlertDialog(
              title: const Text('添加 API 配置'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 配置名称
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: '配置名称',
                        hintText: '如：我的 DeepSeek',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 选择提供商
                    const Text('选择提供商',
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 8),
                    ...ApiProviders.all.map((p) {
                      final isSelected = selectedProviderId == p.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          onTap: () {
                            setDialogState(() {
                              selectedProviderId = p.id;
                              selectedModelId = null;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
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
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 20,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Text(p.name),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),

                    // API Key 输入
                    if (selectedProviderId != null) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: apiKeyController,
                        decoration: const InputDecoration(
                          labelText: 'API Key',
                          hintText: '请输入 API Key',
                        ),
                      ),
                    ],

                    // 选择模型
                    if (provider != null) ...[
                      const SizedBox(height: 16),
                      const Text('选择模型',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
                      const SizedBox(height: 8),
                      ...provider.models.map((m) {
                        final isSelected = selectedModelId == m.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: InkWell(
                            onTap: () {
                              setDialogState(() => selectedModelId = m.id);
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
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
                                    size: 20,
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(m.name,
                                            style: const TextStyle(
                                                fontSize: 14)),
                                        Text(m.description,
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade600)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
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
                    final name = nameController.text.trim();
                    final key = apiKeyController.text.trim();
                    if (name.isNotEmpty &&
                        selectedProviderId != null &&
                        key.isNotEmpty &&
                        selectedModelId != null) {
                      final config = ApiKeyConfig(
                        name: name,
                        providerId: selectedProviderId!,
                        apiKey: key,
                        modelId: selectedModelId!,
                      );
                      context.read<ChatService>().addApiKeyConfig(config);
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('添加'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteConfig(ApiKeyConfig config) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除 API 配置'),
        content: Text('确定要删除「${config.name}」吗？关联的 AI 伙伴将无法对话。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              context.read<ChatService>().removeApiKeyConfig(config.id);
              Navigator.pop(ctx);
            },
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);

    return Consumer<ChatService>(
      builder: (context, chatService, _) {
        final configs = chatService.apiKeyConfigs;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ========== 用户信息模块 ==========
              _buildSectionHeader(theme, Icons.person_outline, '个人信息'),
              const SizedBox(height: 12),
              TextField(
                controller: _nicknameController,
                decoration: const InputDecoration(
                  labelText: '昵称',
                  hintText: '输入你的昵称',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _signatureController,
                decoration: const InputDecoration(
                  labelText: '个性签名',
                  hintText: '写一句话介绍自己',
                  prefixIcon: Icon(Icons.edit_note),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _saveUserInfo,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: const Text('保存个人信息'),
              ),

              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 12),

              // ========== API Key 管理模块 ==========
              _buildSectionHeader(theme, Icons.key_outlined, 'API 配置管理'),
              const SizedBox(height: 12),

              if (configs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.inputDecorationTheme.fillColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.key_off_outlined,
                          size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text('还没有 API 配置',
                          style: TextStyle(color: Colors.grey.shade600)),
                      const SizedBox(height: 4),
                      Text('添加一个 API Key 后才能和 AI 伙伴对话',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                )
              else
                ...configs.map((config) {
                  final provider = ApiProviders.findById(config.providerId);
                  final model = provider?.models
                      .where((m) => m.id == config.modelId)
                      .firstOrNull;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      leading: CircleAvatar(
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.1),
                        child: Icon(Icons.smart_toy_outlined,
                            color: theme.colorScheme.primary),
                      ),
                      title: Text(config.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${provider?.name ?? config.providerId} · ${model?.name ?? config.modelId}',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.red, size: 20),
                        onPressed: () => _confirmDeleteConfig(config),
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _showAddApiKeyDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('添加 API 配置'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(ThemeData theme, IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
