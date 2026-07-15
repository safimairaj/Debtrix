// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/expense_model.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'group_screen.dart';
import 'create_group_screen.dart';
import 'main_shell.dart';

class HomeScreen extends StatelessWidget {
  final UserModel user;
  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: StreamBuilder<List<GroupModel>>(
          stream: SyncService().getUserGroupsStream(user.uid),
          builder: (context, snapshot) {
            final groups = snapshot.data ?? [];
            final totalSpend = groups.fold<double>(0, (s, g) => s + g.totalExpenses);
            final activeGroups = groups.where((g) => !g.isSettled).toList();
            final settledGroups = groups.where((g) => g.isSettled).toList();

            // Calculate what user owes vs is owed across all groups
            // (simplified — show total spend and group count)

            return CustomScrollView(
              slivers: [
                // ─── Header ──────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(),
                              style: TextStyle(color: textSecondary, fontSize: 13, fontFamily: 'Sora'),
                            ),
                            Text(
                              user.name.split(' ').first,
                              style: TextStyle(color: textPrimary, fontSize: 24, fontWeight: FontWeight.w700, fontFamily: 'Sora'),
                            ),
                          ],
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.3), blurRadius: 10)],
                          ),
                          child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 22),
                        ),
                      ],
                    ).animate().fadeIn().slideY(begin: -0.1),
                  ),
                ),

                // ─── Balance Summary Card ─────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF9B59B6), Color(0xFF5C35CC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.4), blurRadius: 28, offset: const Offset(0, 12))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Spent Across Groups',
                              style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Sora')),
                          const SizedBox(height: 8),
                          Text(
                            '₹${NumberFormat('#,##,###.##').format(totalSpend)}',
                            style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700, fontFamily: 'Sora'),
                          ),
                          const SizedBox(height: 18),
                          Container(height: 1, color: Colors.white.withOpacity(0.15)),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _Pill(icon: Icons.group_rounded, label: '${groups.length} Groups'),
                              const SizedBox(width: 10),
                              _Pill(icon: Icons.pending_rounded, label: '${activeGroups.length} Active', color: Colors.white),
                              const SizedBox(width: 10),
                              _Pill(icon: Icons.check_circle_rounded, label: '${settledGroups.length} Settled', color: const Color(0xFF00D9A6)),
                            ],
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 100.ms).scale(begin: const Offset(0.95, 0.95)),
                  ),
                ),

                // ─── Quick Actions ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.group_add_rounded,
                            label: 'New Group',
                            color: AppTheme.primary,
                            onTap: () => Navigator.push(context,
                                MaterialPageRoute(builder: (_) => CreateGroupScreen(currentUser: user))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionButton(
                            icon: Icons.receipt_long_rounded,
                            label: 'All Groups',
                            color: AppTheme.secondary,
                            onTap: () {
                              final shell = context.findAncestorStateOfType<MainShellState>();
                              shell?.switchToGroups();
                            },
                          ),
                        ),
                      ],
                    ).animate().fadeIn(delay: 200.ms),
                  ),
                ),

                // ─── Active Groups ─────────────────────────────────────
                if (activeGroups.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                      child: Text('Active Groups',
                          style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                        child: _CompactGroupCard(
                          group: activeGroups[i],
                          gradientIndex: i % AppTheme.groupGradients.length,
                          isDark: isDark,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => GroupScreen(group: activeGroups[i], currentUser: user))),
                        ).animate().fadeIn(delay: (i * 60).ms).slideY(begin: 0.1),
                      ),
                      childCount: activeGroups.length,
                    ),
                  ),
                ],

                // ─── Recent Activity ──────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                    child: Text('Recent Expenses',
                        style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
                  ),
                ),
                _RecentExpenses(groups: groups, user: user, isDark: isDark, textPrimary: textPrimary, textSecondary: textSecondary),

                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            );
          },
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning 👋' : h < 17 ? 'Good afternoon 👋' : 'Good evening 👋';
  }
}

// Hack to access MainShell state — we use a different approach below

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _Pill({required this.icon, required this.label, this.color = Colors.white70});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 13),
        const SizedBox(width: 5),
        Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Sora')),
      ]),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: 'Sora')),
        ]),
      ),
    );
  }
}

class _CompactGroupCard extends StatelessWidget {
  final GroupModel group;
  final int gradientIndex;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  const _CompactGroupCard({
    required this.group, required this.gradientIndex, required this.isDark,
    required this.textPrimary, required this.textSecondary, required this.onTap,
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
    final cardBg = isDark ? AppTheme.bgCard : AppTheme.bgCardWhite;
    final border = isDark ? AppTheme.divider : AppTheme.dividerLight;
    final gradient = AppTheme.groupGradients[gradientIndex];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(14)),
              child: Icon(_icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.name, style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
                  const SizedBox(height: 3),
                  Text('${group.members.length} members · ${group.category.label}',
                      style: TextStyle(color: textSecondary, fontSize: 12, fontFamily: 'Sora')),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₹${NumberFormat('#,##,###').format(group.totalExpenses)}',
                    style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
                const SizedBox(height: 3),
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.pending_rounded, color: AppTheme.warning, size: 12),
                  SizedBox(width: 3),
                  Text('Active', style: TextStyle(color: AppTheme.warning, fontSize: 11, fontFamily: 'Sora')),
                ]),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _RecentExpenses extends StatelessWidget {
  final List<GroupModel> groups;
  final UserModel user;
  final bool isDark;
  final Color textPrimary;
  final Color textSecondary;

  const _RecentExpenses({required this.groups, required this.user, required this.isDark, required this.textPrimary, required this.textSecondary});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.bgCard : AppTheme.bgCardWhite,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: isDark ? AppTheme.divider : AppTheme.dividerLight),
            ),
            child: Column(children: [
              Icon(Icons.receipt_long_rounded, color: AppTheme.textMuted, size: 40),
              const SizedBox(height: 10),
              Text('No expenses yet', style: TextStyle(color: textPrimary, fontSize: 15, fontWeight: FontWeight.w600, fontFamily: 'Sora')),
              const SizedBox(height: 4),
              Text('Create a group and add your first expense', style: TextStyle(color: textSecondary, fontSize: 12, fontFamily: 'Sora'), textAlign: TextAlign.center),
            ]),
          ),
        ),
      );
    }

    // Collect recent expenses from all groups
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) {
          final group = groups[i];
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
            child: StreamBuilder<List<ExpenseModel>>(
              stream: SyncService().getGroupExpensesStream(group.id),
              builder: (context, snapshot) {
                final expenses = snapshot.data ?? [];
                if (expenses.isEmpty) return const SizedBox.shrink();
                final latest = expenses.reduce((a, b) => a.createdAt.isAfter(b.createdAt) ? a : b);
                final cardBg = isDark ? AppTheme.bgCard : AppTheme.bgCardWhite;
                final border = isDark ? AppTheme.divider : AppTheme.dividerLight;
                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GroupScreen(group: group, currentUser: user))),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                          child: Center(child: Text(latest.category.emoji, style: const TextStyle(fontSize: 18))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(latest.description, style: TextStyle(color: textPrimary, fontSize: 14, fontWeight: FontWeight.w600, fontFamily: 'Sora')),
                            Text('${group.name} · ${latest.paidByName}', style: TextStyle(color: textSecondary, fontSize: 12, fontFamily: 'Sora')),
                          ]),
                        ),
                        Text('₹${latest.amount.toStringAsFixed(0)}',
                            style: const TextStyle(color: AppTheme.primary, fontSize: 14, fontWeight: FontWeight.w700, fontFamily: 'Sora')),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
        childCount: groups.length,
      ),
    );
  }
}