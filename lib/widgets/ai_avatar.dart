import 'package:flutter/material.dart';
import '../models/ai_friend.dart';
import '../theme/app_theme.dart';

class AiAvatar extends StatelessWidget {
  final AiFriend friend;
  final double radius;

  const AiAvatar({
    super.key,
    required this.friend,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.hexToColor(friend.avatarColor),
      child: Text(
        friend.name[0].toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
