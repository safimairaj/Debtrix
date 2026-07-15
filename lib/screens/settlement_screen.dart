// lib/screens/settlement_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/expense_model.dart';
import '../algorithms/debt_simplifier.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class SettlementScreen extends StatefulWidget {
  final GroupModel group;
  final List<Settlement> settlements;
  final List<ExpenseModel> expenses;
  final UserModel currentUser;

  const SettlementScreen({
    super.key,
    required this.group,
    required this.settlements,
    required this.expenses,
    required this.currentUser,
  });

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen> {
  final _syncService = SyncService();
  final Set<int> _markedDone = {};

  double get _totalSpend => DebtSimplifier.getTotalSpend(widget.expenses);
  List<UserBalance> get _balances =>
      DebtSimplifier.getBalanceSummary(widget.expenses);
  int get _savedTransactions =>
      DebtSimplifier.transactionsSaved(widget.expenses, widget.settlements);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgDark : AppTheme.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('Settlement Report'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share_outlined),
            onPressed: _shareReport,
            tooltip: 'Share',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroCard(),
            const SizedBox(height: 20),
            if (_savedTransactions > 0) _buildAlgorithmInsight(),
            const SizedBox(height: 20),
            if (_balances.isNotEmpty) ...[
              SectionHeader(title: 'Spend Distribution'),
              const SizedBox(height: 12),
              _buildPieChart(),
              const SizedBox(height: 20),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SectionHeader(title: 'Required Payments'),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${widget.settlements.length} transactions',
                    style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Sora'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.settlements.isEmpty)
              EmptyState(
                emoji: '✅',
                title: 'All Settled!',
                subtitle: 'Everyone is perfectly balanced.',
              )
            else
              ...widget.settlements.asMap().entries.map(
                    (entry) => _SettlementCard(
                      index: entry.key,
                      settlement: entry.value,
                      currentUid: widget.currentUser.uid,
                      isDone: _markedDone.contains(entry.key),
                      onToggle: () => setState(() {
                        if (_markedDone.contains(entry.key)) {
                          _markedDone.remove(entry.key);
                        } else {
                          _markedDone.add(entry.key);
                        }
                      }),
                      onRecord: () =>
                          _recordSettlement(entry.key, entry.value),
                      onPayUPI: () => _openUPI(entry.value),
                    ),
                  ),
            const SizedBox(height: 20),
            SectionHeader(title: 'Balance Summary'),
            const SizedBox(height: 12),
            _buildBalanceTable(),
            const SizedBox(height: 32),
            if (widget.settlements.isNotEmpty &&
                _markedDone.length == widget.settlements.length)
              GradientButton(
                text: '🎉  Mark Group as Settled',
                gradient: AppTheme.greenGradient,
                onPressed: _markGroupSettled,
              ).animate().scale().fadeIn(),
          ],
        ),
      ),
    );
  }

  /// Opens UPI app with pre-filled payment details
  Future<void> _openUPI(Settlement settlement) async {
    // Find the payee's UPI ID from group members
    final payeeMember = widget.group.members
        .where((m) => m.uid == settlement.toUid)
        .firstOrNull;

    // Use UPI ID if available, otherwise show dialog to enter one
    String? upiId = payeeMember?.upiId;

    if (upiId == null || upiId.isEmpty) {
      // Ask user to enter UPI ID
      upiId = await _showUpiDialog(settlement.toName);
      if (upiId == null || upiId.isEmpty) return;
    }

    final amount = settlement.amount.toStringAsFixed(2);
    final note = Uri.encodeComponent(
        'Payment for ${widget.group.name} via SplitWise Pro');

    // UPI deep link format
    final upiUrl =
        'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(settlement.toName)}&am=$amount&cu=INR&tn=$note';

    try {
      final uri = Uri.parse(upiUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback: show UPI details to copy
        if (mounted) _showUpiDetails(settlement, upiId, amount);
      }
    } catch (e) {
      if (mounted) _showUpiDetails(settlement, upiId!, amount);
    }
  }

  Future<String?> _showUpiDialog(String payeeName) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCard : AppTheme.bgCardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'UPI ID for $payeeName',
          style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
              fontFamily: 'Sora',
              fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Enter the UPI ID to pay',
              style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, fontFamily: 'Sora'),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'UPI ID',
              hint: 'name@upi or phone@bank',
              controller: ctrl,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary),
            child: Text('Pay Now'),
          ),
        ],
      ),
    );
  }

  void _showUpiDetails(Settlement settlement, String upiId, String amount) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? AppTheme.bgCard : AppTheme.bgCardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('UPI Payment Details',
            style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                fontFamily: 'Sora',
                fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Open any UPI app and pay:',
                style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight, fontFamily: 'Sora')),
            const SizedBox(height: 16),
            _DetailRow(label: 'Pay To', value: settlement.toName),
            _DetailRow(label: 'UPI ID', value: upiId),
            _DetailRow(label: 'Amount', value: '₹$amount'),
            _DetailRow(label: 'Note', value: widget.group.name),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Close',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: upiId));
              Navigator.pop(ctx);
              showSnackBar(context, 'UPI ID copied!');
            },
            icon: Icon(Icons.copy, size: 16),
            label: Text('Copy UPI ID'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard() {
    final myBalance = _balances
        .firstWhere(
          (b) => b.uid == widget.currentUser.uid,
          orElse: () => UserBalance(
              uid: widget.currentUser.uid, name: widget.currentUser.name),
        )
        .netBalance;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient:
            myBalance >= 0 ? AppTheme.greenGradient : AppTheme.redGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (myBalance >= 0 ? AppTheme.secondary : AppTheme.danger)
                .withOpacity(0.3),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.group.name,
              style: TextStyle(
                  color: Colors.white70, fontSize: 13, fontFamily: 'Sora')),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Balance',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontFamily: 'Sora')),
                    const SizedBox(height: 4),
                    Text(
                      myBalance >= 0
                          ? '+ ₹${myBalance.abs().toStringAsFixed(2)}'
                          : '- ₹${myBalance.abs().toStringAsFixed(2)}',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora'),
                    ),
                    Text(
                      myBalance > 0
                          ? '₹${myBalance.toStringAsFixed(2)} owed to you'
                          : myBalance < 0
                              ? 'You owe ₹${myBalance.abs().toStringAsFixed(2)}'
                              : "You're all square!",
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontFamily: 'Sora'),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Group Total',
                      style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          fontFamily: 'Sora')),
                  Text(
                    '₹${_totalSpend.toStringAsFixed(0)}',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Sora'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn().scale(begin: const Offset(0.95, 0.95));
  }

  Widget _buildAlgorithmInsight() {
    final naive =
        DebtSimplifier.transactionsSaved(widget.expenses, []) +
            widget.settlements.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.warning.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.warning.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('🧠', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                'Debt Simplification Algorithm',
                style: TextStyle(
                    color: AppTheme.warning,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Sora'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _AlgoStat(
                  label: 'Without optimization',
                  value: '$naive transactions',
                  color: AppTheme.danger),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.arrow_forward_rounded,
                    color: AppTheme.textMuted, size: 18),
              ),
              _AlgoStat(
                  label: 'With optimization',
                  value: '${widget.settlements.length} transactions',
                  color: AppTheme.success),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '✅ Saved $_savedTransactions unnecessary payment${_savedTransactions > 1 ? 's' : ''} using greedy net-balance matching',
              style: TextStyle(
                  color: AppTheme.success, fontSize: 12, fontFamily: 'Sora'),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildPieChart() {
    final colors = [
      AppTheme.primary,
      AppTheme.secondary,
      AppTheme.accent,
      AppTheme.warning,
      const Color(0xFF00B4D8),
      const Color(0xFFE91E8C),
    ];

    final sections = _balances.asMap().entries.map((entry) {
      final i = entry.key;
      final b = entry.value;
      return PieChartSectionData(
        value: b.totalOwed,
        color: colors[i % colors.length],
        radius: 60,
        title: b.name.split(' ').first,
        titleStyle: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFamily: 'Sora'),
      );
    }).toList();

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: PieChart(PieChartData(
                sections: sections,
                centerSpaceRadius: 50,
                sectionsSpace: 3)),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _balances.asMap().entries.map((entry) {
              final i = entry.key;
              final b = entry.value;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: colors[i % colors.length],
                          shape: BoxShape.circle)),
                  const SizedBox(width: 4),
                  Text(
                    '${b.name.split(' ').first} (₹${b.totalOwed.toStringAsFixed(0)})',
                    style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                        fontSize: 11,
                        fontFamily: 'Sora'),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildBalanceTable() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: const [
              Expanded(
                  flex: 3,
                  child: Text('Member',
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Sora'))),
              Expanded(
                  flex: 2,
                  child: Text('Paid',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Sora'))),
              Expanded(
                  flex: 2,
                  child: Text('Share',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Sora'))),
              Expanded(
                  flex: 2,
                  child: Text('Balance',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontFamily: 'Sora'))),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: AppTheme.divider),
          ..._balances.map((b) {
            final net = b.netBalance;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        AvatarWidget(initials: b.name[0], size: 24),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            b.uid == widget.currentUser.uid
                                ? '${b.name.split(' ').first} (You)'
                                : b.name.split(' ').first,
                            style: TextStyle(
                                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                                fontSize: 13,
                                fontFamily: 'Sora'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('₹${b.totalPaid.toStringAsFixed(0)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                            fontSize: 13,
                            fontFamily: 'Sora')),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text('₹${b.totalOwed.toStringAsFixed(0)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textSecondary : AppTheme.textSecondaryLight,
                            fontSize: 13,
                            fontFamily: 'Sora')),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${net >= 0 ? '+' : ''}₹${net.toStringAsFixed(0)}',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                          color: net >= 0 ? AppTheme.success : AppTheme.danger,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Sora'),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms);
  }

  Future<void> _recordSettlement(int index, Settlement settlement) async {
    await _syncService.recordSettlement(
      groupId: widget.group.id,
      fromUid: settlement.fromUid,
      fromName: settlement.fromName,
      toUid: settlement.toUid,
      toName: settlement.toName,
      amount: settlement.amount,
    );
    setState(() => _markedDone.add(index));
    if (mounted) {
      showSnackBar(
          context, '${settlement.fromName} → ${settlement.toName} recorded!');
    }
  }

  void _shareReport() {
    final buffer = StringBuffer();
    buffer.writeln('💰 Settlement Report — ${widget.group.name}');
    buffer.writeln('Total Spent: ₹${_totalSpend.toStringAsFixed(2)}');
    buffer.writeln('');
    buffer.writeln('Required Payments:');
    for (final s in widget.settlements) {
      buffer.writeln(
          '  ${s.fromName} → ${s.toName}: ₹${s.amount.toStringAsFixed(2)}');
    }
    buffer.writeln('');
    buffer.writeln(
        '⚡ $_savedTransactions transactions saved via debt simplification!');
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    showSnackBar(context, 'Report copied to clipboard!');
  }

  Future<void> _markGroupSettled() async {
    try {
      for (final settlement in widget.settlements) {
        await _syncService.recordSettlement(
          groupId: widget.group.id,
          fromUid: settlement.fromUid,
          fromName: settlement.fromName,
          toUid: settlement.toUid,
          toName: settlement.toName,
          amount: settlement.amount,
        );
      }
      await _syncService.markGroupAsSettled(widget.group.id);
      if (mounted) {
        showSnackBar(context, '🎉 Group marked as settled!');
        Navigator.pop(context);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showSnackBar(context, e.toString(), isError: true);
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text('$label: ',
              style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  fontFamily: 'Sora')),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.textPrimary : AppTheme.textPrimaryLight,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Sora')),
          ),
        ],
      ),
    );
  }
}

class _SettlementCard extends StatelessWidget {
  final int index;
  final Settlement settlement;
  final String currentUid;
  final bool isDone;
  final VoidCallback onToggle;
  final VoidCallback onRecord;
  final VoidCallback onPayUPI;

  const _SettlementCard({
    required this.index,
    required this.settlement,
    required this.currentUid,
    required this.isDone,
    required this.onToggle,
    required this.onRecord,
    required this.onPayUPI,
  });

  @override
  Widget build(BuildContext context) {
    final isMe = settlement.fromUid == currentUid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDone
            ? AppTheme.success.withOpacity(0.08)
            : isMe
                ? AppTheme.danger.withOpacity(0.06)
                : AppTheme.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDone
              ? AppTheme.success.withOpacity(0.4)
              : isMe
                  ? AppTheme.danger.withOpacity(0.2)
                  : AppTheme.divider,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Column(
                  children: [
                    AvatarWidget(
                        initials: settlement.fromName[0].toUpperCase(),
                        size: 44,
                        color: isMe ? AppTheme.danger : null),
                    const SizedBox(height: 4),
                    Text(
                      isMe ? 'You' : settlement.fromName.split(' ').first,
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          fontFamily: 'Sora'),
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.warning.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppTheme.warning.withOpacity(0.3)),
                        ),
                        child: Text(
                          '₹${settlement.amount.toStringAsFixed(2)}',
                          style: TextStyle(
                              color: AppTheme.warning,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Sora'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_forward_rounded,
                              color: AppTheme.textMuted, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            isMe ? 'you must pay' : 'must pay',
                            style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                                fontFamily: 'Sora'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    AvatarWidget(
                        initials: settlement.toName[0].toUpperCase(),
                        size: 44,
                        color: settlement.toUid == currentUid
                            ? AppTheme.success
                            : null),
                    const SizedBox(height: 4),
                    Text(
                      settlement.toUid == currentUid
                          ? 'You'
                          : settlement.toName.split(' ').first,
                      style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 10,
                          fontFamily: 'Sora'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Action buttons
          if (!isDone)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                children: [
                  // Mark Paid button
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRecord,
                      icon: Icon(Icons.check_circle_outline_rounded,
                          size: 16),
                      label: Text('Mark Paid',
                          style:
                              TextStyle(fontSize: 13, fontFamily: 'Sora')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.success,
                        side: const BorderSide(color: AppTheme.success),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  // Show Pay via UPI only for the person who owes
                  if (isMe) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onPayUPI,
                        icon: Text('₹',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        label: Text('Pay via UPI',
                            style:
                                TextStyle(fontSize: 12, fontFamily: 'Sora')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00D9A6),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.check_circle_rounded,
                      color: AppTheme.success, size: 16),
                  SizedBox(width: 6),
                  Text('Payment recorded',
                      style: TextStyle(
                          color: AppTheme.success,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Sora')),
                ],
              ),
            ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: (index * 80).ms)
        .slideY(begin: 0.15, delay: (index * 80).ms);
  }
}

class _AlgoStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _AlgoStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: TextStyle(
                color: color,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontFamily: 'Sora')),
        Text(label,
            style: TextStyle(
                color: AppTheme.textMuted, fontSize: 11, fontFamily: 'Sora')),
      ],
    );
  }
}
