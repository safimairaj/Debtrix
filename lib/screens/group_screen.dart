// lib/screens/group_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/expense_model.dart';
import '../algorithms/debt_simplifier.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'add_expense_screen.dart';
import 'settlement_screen.dart';

class GroupScreen extends StatefulWidget {
  final GroupModel group;
  final UserModel currentUser;

  const GroupScreen(
      {super.key, required this.group, required this.currentUser});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen>
    with SingleTickerProviderStateMixin {
  final _firestoreService = SyncService();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
      body: StreamBuilder<List<ExpenseModel>>(
        stream:
            _firestoreService.getGroupExpensesStream(widget.group.id),
        builder: (context, snapshot) {
          final expenses = snapshot.data ?? [];
          final settlements = DebtSimplifier.simplify(expenses);
          final balances =
              DebtSimplifier.getBalanceSummary(expenses);
          final totalSpend = DebtSimplifier.getTotalSpend(expenses);

          return NestedScrollView(
            headerSliverBuilder: (context, _) => [
              _buildSliverAppBar(totalSpend, expenses.length),
            ],
            body: Column(
              children: [
                // ─── Tab Bar ─────────────────────────────────────
                Container(
                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
                  child: TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: 'Expenses'),
                      Tab(text: 'Balances'),
                      Tab(text: 'Settle Up'),
                    ],
                    labelStyle: TextStyle(
                      fontFamily: 'Sora',
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    unselectedLabelStyle: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 13,
                    ),
                    labelColor: AppTheme.primary,
                    unselectedLabelColor: AppTheme.textMuted,
                    indicatorColor: AppTheme.primary,
                    indicatorSize: TabBarIndicatorSize.label,
                  ),
                ),

                // ─── Tab Views ────────────────────────────────────
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _ExpensesTab(
                        expenses: expenses,
                        currentUid: widget.currentUser.uid,
                        onDelete: (e) => _deleteExpense(e),
                      ),
                      _BalancesTab(
                        balances: balances,
                        currentUid: widget.currentUser.uid,
                        totalSpend: totalSpend,
                        memberCount: widget.group.members.length,
                      ),
                      _SettleTab(
                        settlements: settlements,
                        expenses: expenses,
                        group: widget.group,
                        currentUser: widget.currentUser,
                        onViewFull: () => _openSettlementScreen(
                            settlements, expenses),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.greenGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.secondary.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: _addExpense,
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: Icon(Icons.add, color: Colors.white),
          label: Text(
            'Add Expense',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Sora',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(double totalSpend, int expenseCount) {
    return SliverAppBar(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
      expandedHeight: 180,
      floating: false,
      pinned: true,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded,
            color: AppTheme.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          padding: const EdgeInsets.fromLTRB(24, 80, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.group.category.emoji,
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.group.name,
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Sora',
                          ),
                        ),
                        Text(
                          '${widget.group.members.length} members · $expenseCount expenses',
                          style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                            fontSize: 13,
                            fontFamily: 'Sora',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${NumberFormat('#,##,###').format(totalSpend)}',
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora',
                        ),
                      ),
                      Text(
                        'Total Spent',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                          fontFamily: 'Sora',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  GroupModel _currentGroup = GroupModel(
    id: '',
    name: '',
    createdBy: '',
    members: [],
    createdAt: DateTime.now(),
  );

  void _addExpense() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddExpenseScreen(
          group: _currentGroup.id.isEmpty ? widget.group : _currentGroup,
          currentUser: widget.currentUser,
        ),
      ),
    );
  }

  Future<void> _deleteExpense(ExpenseModel expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCard : AppTheme.bgCardWhite,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Expense',
            style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                fontFamily: 'Sora',
                fontWeight: FontWeight.w700)),
        content: Text(
          'Delete "${expense.description}"? This cannot be undone.',
          style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, fontFamily: 'Sora'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _firestoreService.deleteExpense(
          expense.id, widget.group.id);
      if (mounted) showSnackBar(context, 'Expense deleted');
    }
  }

  void _openSettlementScreen(
      List<Settlement> settlements, List<ExpenseModel> expenses) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettlementScreen(
          group: widget.group,
          settlements: settlements,
          expenses: expenses,
          currentUser: widget.currentUser,
        ),
      ),
    );
  }
}

// ─── Expenses Tab ─────────────────────────────────────────────────────────────
class _ExpensesTab extends StatelessWidget {
  final List<ExpenseModel> expenses;
  final String currentUid;
  final void Function(ExpenseModel) onDelete;

  const _ExpensesTab({
    required this.expenses,
    required this.currentUid,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return EmptyState(
        emoji: '🧾',
        title: 'No expenses yet',
        subtitle: 'Tap "Add Expense" to log your first shared expense',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: expenses.length,
      itemBuilder: (context, i) {
        final expense = expenses[i];
        final myShare = expense.splits
            .firstWhere(
              (s) => s.uid == currentUid,
              orElse: () => ExpenseSplit(uid: '', name: '', amount: 0),
            )
            .amount;
        final iPaid = expense.paidByUid == currentUid;

        return Dismissible(
          key: Key(expense.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) async {
            onDelete(expense);
            return false;
          },
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppTheme.danger.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                Icon(Icons.delete_outline_rounded, color: AppTheme.danger),
          ),
          child: GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgSurface : AppTheme.bgSurfaceLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      expense.category.emoji,
                      style: TextStyle(fontSize: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.description,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora',
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Paid by ${iPaid ? 'you' : expense.paidByName} · ${DateFormat('d MMM').format(expense.createdAt)}',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Sora',
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${expense.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Sora',
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      iPaid
                          ? 'you lent ₹${(expense.amount - myShare).toStringAsFixed(0)}'
                          : 'you owe ₹${myShare.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: iPaid ? AppTheme.success : AppTheme.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Sora',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: (i * 50).ms).slideY(begin: 0.1),
        );
      },
    );
  }
}

// ─── Balances Tab ─────────────────────────────────────────────────────────────
class _BalancesTab extends StatelessWidget {
  final List<UserBalance> balances;
  final String currentUid;
  final double totalSpend;
  final int memberCount;

  const _BalancesTab({
    required this.balances,
    required this.currentUid,
    required this.totalSpend,
    required this.memberCount,
  });

  @override
  Widget build(BuildContext context) {
    if (balances.isEmpty) {
      return EmptyState(
        emoji: '⚖️',
        title: 'No balances yet',
        subtitle: 'Add expenses to see who owes whom',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Summary card
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Group Summary',
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                  fontSize: 12,
                  fontFamily: 'Sora',
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatItem(
                    label: 'Total Spent',
                    value: '₹${totalSpend.toStringAsFixed(0)}',
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                  ),
                  _StatItem(
                    label: 'Per Person',
                    value: memberCount > 0
                        ? '₹${(totalSpend / memberCount).toStringAsFixed(0)}'
                        : '₹0',
                    color: AppTheme.primary,
                  ),
                  _StatItem(
                    label: 'Members',
                    value: '$memberCount',
                    color: AppTheme.secondary,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        ...balances.asMap().entries.map((entry) {
          final i = entry.key;
          final balance = entry.value;
          final isMe = balance.uid == currentUid;
          final net = balance.netBalance;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isMe
                  ? AppTheme.primary.withOpacity(0.08)
                  : AppTheme.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isMe
                    ? AppTheme.primary.withOpacity(0.3)
                    : AppTheme.divider,
              ),
            ),
            child: Row(
              children: [
                AvatarWidget(initials: balance.name.substring(0, 1), size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? '${balance.name} (You)' : balance.name,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Paid ₹${balance.totalPaid.toStringAsFixed(0)} · Owes ₹${balance.totalOwed.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 11,
                          fontFamily: 'Sora',
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AmountDisplay(
                      amount: net,
                      showSign: true,
                      fontSize: 15,
                    ),
                    Text(
                      net > 0 ? 'gets back' : net < 0 ? 'owes' : 'settled',
                      style: TextStyle(
                        color: net > 0
                            ? AppTheme.success
                            : net < 0
                                ? AppTheme.danger
                                : AppTheme.textMuted,
                        fontSize: 10,
                        fontFamily: 'Sora',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(delay: (i * 60).ms).slideX(begin: 0.1);
        }),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatItem(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Sora',
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: AppTheme.textMuted,
            fontSize: 11,
            fontFamily: 'Sora',
          ),
        ),
      ],
    );
  }
}

// ─── Settle Tab ───────────────────────────────────────────────────────────────
class _SettleTab extends StatelessWidget {
  final List<Settlement> settlements;
  final List<ExpenseModel> expenses;
  final GroupModel group;
  final UserModel currentUser;
  final VoidCallback onViewFull;

  const _SettleTab({
    required this.settlements,
    required this.expenses,
    required this.group,
    required this.currentUser,
    required this.onViewFull,
  });

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return EmptyState(
        emoji: '🤝',
        title: 'Nothing to settle',
        subtitle: 'Add some expenses first',
      );
    }

    if (settlements.isEmpty) {
      return EmptyState(
        emoji: '✅',
        title: 'All settled up!',
        subtitle: 'Everyone is even. Great job!',
      );
    }

    final saved = DebtSimplifier.transactionsSaved(expenses, settlements);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Optimization badge
        if (saved > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.greenGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Text('⚡', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Smart Optimization Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora',
                        ),
                      ),
                      Text(
                        'Saved $saved transaction${saved > 1 ? 's' : ''} using our debt simplification algorithm',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontFamily: 'Sora',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95)),

        ...settlements.asMap().entries.map((entry) {
          final i = entry.key;
          final s = entry.value;
          final isMe = s.fromUid == currentUser.uid;

          return GlassCard(
            padding: const EdgeInsets.all(16),
            gradient: isMe
                ? LinearGradient(
                    colors: [
                      AppTheme.danger.withOpacity(0.08),
                      AppTheme.bgCard,
                    ],
                  )
                : null,
            child: Row(
              children: [
                AvatarWidget(
                    initials:
                        s.fromName.isNotEmpty ? s.fromName[0].toUpperCase() : '?',
                    size: 40),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.warning.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.arrow_forward_rounded,
                          color: AppTheme.warning, size: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${s.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: AppTheme.warning,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Sora',
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMe ? 'You pay ${s.toName}' : '${s.fromName} pays ${s.toName}',
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora',
                        ),
                      ),
                      if (isMe)
                        Text(
                          'You owe this amount',
                          style: TextStyle(
                            color: AppTheme.danger,
                            fontSize: 11,
                            fontFamily: 'Sora',
                          ),
                        ),
                    ],
                  ),
                ),
                AvatarWidget(
                  initials:
                      s.toName.isNotEmpty ? s.toName[0].toUpperCase() : '?',
                  size: 40,
                ),
              ],
            ),
          ).animate().fadeIn(delay: (i * 80).ms).slideY(begin: 0.15);
        }),

        const SizedBox(height: 16),
        GradientButton(
          text: 'View Full Settlement Report',
          onPressed: onViewFull,
          icon: Icons.receipt_long_rounded,
        ).animate().fadeIn(delay: 400.ms),
      ],
    );
  }
}
