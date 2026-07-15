// lib/screens/groups_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'group_screen.dart';
import 'create_group_screen.dart';

class GroupsListScreen extends StatelessWidget {
  final UserModel user;
  const GroupsListScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final textPrimary =
        isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final textSecondary =
        isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;
    final cardBg = isDark ? AppTheme.bgCard : AppTheme.bgCardWhite;
    final border = isDark ? AppTheme.divider : AppTheme.dividerLight;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('My Groups',
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora')),
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: AppTheme.primary.withOpacity(0.3),
                            blurRadius: 10)
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 22),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  CreateGroupScreen(currentUser: user))),
                    ),
                  ),
                ],
              ),
            ),

            // Groups
            Expanded(
              child: StreamBuilder<List<GroupModel>>(
                stream: SyncService().getUserGroupsStream(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: 4,
                      itemBuilder: (_, __) => const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: ShimmerCard(),
                      ),
                    );
                  }
                  final groups = snapshot.data ?? [];
                  if (groups.isEmpty) {
                    return EmptyState(
                      emoji: '📂',
                      title: 'No groups yet',
                      subtitle: 'Tap + to create your first group',
                      actionLabel: 'Create Group',
                      onAction: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  CreateGroupScreen(currentUser: user))),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                    itemCount: groups.length,
                    itemBuilder: (context, i) {
                      final group = groups[i];
                      return _GroupListTile(
                        group: group,
                        gradientIndex:
                            i % AppTheme.groupGradients.length,
                        cardBg: cardBg,
                        border: border,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => GroupScreen(
                                    group: group, currentUser: user))),
                        onDelete: () => _deleteGroup(context, group),
                      ).animate().fadeIn(delay: (i * 60).ms).slideX(begin: 0.1);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteGroup(BuildContext context, GroupModel group) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor:
            isDark ? AppTheme.bgCard : AppTheme.bgCardWhite,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Group',
            style: TextStyle(
                color: AppTheme.danger,
                fontFamily: 'Sora',
                fontWeight: FontWeight.w700)),
        content: Text(
            'Delete "${group.name}"? This cannot be undone.',
            style: TextStyle(
                color: isDark
                    ? AppTheme.textSecondary
                    : AppTheme.textSecondaryLight,
                fontFamily: 'Sora')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textMuted))),
          ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) {
      await SyncService().deleteGroup(group.id);
      if (context.mounted) showSnackBar(context, '🗑️ Deleted "${group.name}"');
    }
  }
}

class _GroupListTile extends StatelessWidget {
  final GroupModel group;
  final int gradientIndex;
  final Color cardBg;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _GroupListTile({
    required this.group,
    required this.gradientIndex,
    required this.cardBg,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
    required this.onDelete,
  });

  IconData get _icon {
    switch (group.category) {
      case GroupCategory.trip: return Icons.flight_rounded;
      case GroupCategory.home: return Icons.home_rounded;
      case GroupCategory.food: return Icons.restaurant_rounded;
      case GroupCategory.work: return Icons.work_rounded;
      case GroupCategory.event: return Icons.celebration_rounded;
      case GroupCategory.other: return Icons.category_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradient = group.isSettled
        ? const LinearGradient(colors: [Color(0xFF2ECC71), Color(0xFF00897B)])
        : AppTheme.groupGradients[gradientIndex];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Gradient icon
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group.name,
                          style: TextStyle(
                              color: textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Sora')),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.people_rounded,
                              color: AppTheme.textMuted, size: 13),
                          const SizedBox(width: 4),
                          Text('${group.members.length} members',
                              style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                  fontFamily: 'Sora')),
                          const SizedBox(width: 10),
                          Icon(Icons.label_rounded,
                              color: AppTheme.textMuted, size: 13),
                          const SizedBox(width: 4),
                          Text(group.category.label,
                              style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                  fontFamily: 'Sora')),
                        ],
                      ),
                    ],
                  ),
                ),

                // Right side
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${NumberFormat('#,##,###').format(group.totalExpenses)}',
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora'),
                    ),
                    const SizedBox(height: 4),
                    group.isSettled
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: AppTheme.success, size: 12),
                              SizedBox(width: 3),
                              Text('Settled',
                                  style: TextStyle(
                                      color: AppTheme.success,
                                      fontSize: 11,
                                      fontFamily: 'Sora')),
                            ],
                          )
                        : const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.pending_rounded,
                                  color: AppTheme.warning, size: 12),
                              SizedBox(width: 3),
                              Text('Active',
                                  style: TextStyle(
                                      color: AppTheme.warning,
                                      fontSize: 11,
                                      fontFamily: 'Sora')),
                            ],
                          ),
                  ],
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onDelete,
                  child: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.danger, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
