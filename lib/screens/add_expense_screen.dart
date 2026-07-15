// lib/screens/add_expense_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/expense_model.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class AddExpenseScreen extends StatefulWidget {
  final GroupModel group;
  final UserModel currentUser;

  const AddExpenseScreen(
      {super.key, required this.group, required this.currentUser});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _syncService = SyncService();

  String _paidByUid = '';
  String _paidByName = '';
  SplitMethod _splitMethod = SplitMethod.equal;
  ExpenseCategory _category = ExpenseCategory.food;
  bool _isLoading = false;

  final Map<String, TextEditingController> _customCtrls = {};
  final Map<String, bool> _memberIncluded = {};

  @override
  void initState() {
    super.initState();
    _paidByUid = widget.currentUser.uid;
    _paidByName = widget.currentUser.name;
    for (final member in widget.group.members) {
      _memberIncluded[member.uid] = true;
      _customCtrls[member.uid] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    for (final c in _customCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<GroupMember> get _includedMembers =>
      widget.group.members.where((m) => _memberIncluded[m.uid] == true).toList();

  double get _totalAmount => double.tryParse(_amountCtrl.text) ?? 0;

  double _getSplitAmount(GroupMember member) {
    if (_splitMethod == SplitMethod.equal) {
      final count = _includedMembers.length;
      return count > 0 ? _totalAmount / count : 0;
    } else if (_splitMethod == SplitMethod.custom) {
      return double.tryParse(_customCtrls[member.uid]?.text ?? '') ?? 0;
    } else if (_splitMethod == SplitMethod.percentage) {
      final pct = double.tryParse(_customCtrls[member.uid]?.text ?? '') ?? 0;
      return _totalAmount * pct / 100;
    }
    return 0;
  }

  double get _customTotal =>
      _includedMembers.fold(0, (sum, m) => sum + _getSplitAmount(m));

  bool get _isValid {
    if (_splitMethod == SplitMethod.equal) return true;
    final diff = (_totalAmount - _customTotal).abs();
    return diff < 0.05;
  }

  Future<void> _saveExpense() async {
    // Manual validation
    if (_amountCtrl.text.trim().isEmpty ||
        double.tryParse(_amountCtrl.text) == null ||
        double.parse(_amountCtrl.text) <= 0) {
      showSnackBar(context, 'Please enter a valid amount', isError: true);
      return;
    }
    if (_descCtrl.text.trim().isEmpty) {
      showSnackBar(context, 'Please enter a description', isError: true);
      return;
    }
    if (!_isValid) {
      showSnackBar(
        context,
        _splitMethod == SplitMethod.percentage
            ? 'Percentages must add up to 100%'
            : 'Split amounts must equal total ₹${_totalAmount.toStringAsFixed(2)}',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final splits = _includedMembers
          .map((m) => ExpenseSplit(
                uid: m.uid,
                name: m.name,
                amount: _getSplitAmount(m),
              ))
          .toList();

      final expense = ExpenseModel(
        id: '',
        groupId: widget.group.id,
        description: _descCtrl.text.trim(),
        amount: _totalAmount,
        paidByUid: _paidByUid,
        paidByName: _paidByName,
        splits: splits,
        splitMethod: _splitMethod,
        category: _category,
        createdAt: DateTime.now(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

      await _syncService.addExpense(expense);

      if (mounted) {
        Navigator.pop(context);
        showSnackBar(context, 'Expense added!');
      }
    } catch (e) {
      if (mounted) showSnackBar(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTheme.bgDark : AppTheme.bgLight;
    final cardBg = isDark ? AppTheme.bgCardLight : AppTheme.bgCardLightMode;
    final border = isDark ? AppTheme.divider : AppTheme.dividerLight;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.textPrimaryLight;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.textSecondaryLight;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('Add Expense', style: TextStyle(color: textPrimary, fontFamily: 'Sora', fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveExpense,
            child: _isLoading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary))
                : const Text('Save', style: TextStyle(color: AppTheme.primary, fontFamily: 'Sora', fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // ─── Amount ──────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    const Text('Total Amount', style: TextStyle(color: Colors.white70, fontSize: 13, fontFamily: 'Sora')),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text('₹', style: TextStyle(color: Colors.white70, fontSize: 24, fontFamily: 'Sora')),
                        ),
                        IntrinsicWidth(
                          child: TextFormField(
                            controller: _amountCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w700, fontFamily: 'Sora'),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: '0',
                              hintStyle: TextStyle(color: Colors.white38, fontSize: 48, fontFamily: 'Sora'),
                              filled: false,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),

              const SizedBox(height: 20),

              // ─── Description ──────────────────────────────────────
              AppTextField(
                label: 'Description',
                hint: 'e.g. Dinner, Flight tickets',
                controller: _descCtrl,
                prefixIcon: Icon(Icons.description_outlined, color: AppTheme.textMuted, size: 20),
              ).animate().fadeIn(delay: 100.ms),

              const SizedBox(height: 16),

              // ─── Category ─────────────────────────────────────────
              SectionHeader(title: 'Category'),
              const SizedBox(height: 10),
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ExpenseCategory.values.map((cat) {
                    final isSelected = _category == cat;
                    return GestureDetector(
                      onTap: () => setState(() => _category = cat),
                      child: AnimatedContainer(
                        duration: 200.ms,
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primary.withOpacity(0.15) : cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? AppTheme.primary : border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(cat.emoji, style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            Text(
                              cat.label,
                              style: TextStyle(
                                color: isSelected ? AppTheme.primary : textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                fontFamily: 'Sora',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ).animate().fadeIn(delay: 150.ms),

              const SizedBox(height: 20),

              // ─── Paid By ──────────────────────────────────────────
              SectionHeader(title: 'Paid By'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.bgCard : AppTheme.bgCardWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: DropdownButton<String>(
                  value: _paidByUid,
                  isExpanded: true,
                  dropdownColor: isDark ? AppTheme.bgCard : AppTheme.bgCardWhite,
                  underline: const SizedBox(),
                  style: TextStyle(color: textPrimary, fontFamily: 'Sora', fontSize: 14),
                  items: widget.group.members.map((member) {
                    return DropdownMenuItem(
                      value: member.uid,
                      child: Row(
                        children: [
                          AvatarWidget(initials: member.initials, size: 30),
                          const SizedBox(width: 10),
                          Text(member.uid == widget.currentUser.uid ? '${member.name} (You)' : member.name),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (uid) {
                    if (uid != null) {
                      final member = widget.group.members.firstWhere((m) => m.uid == uid);
                      setState(() {
                        _paidByUid = uid;
                        _paidByName = member.name;
                      });
                    }
                  },
                ),
              ).animate().fadeIn(delay: 200.ms),

              const SizedBox(height: 20),

              // ─── Split Method ─────────────────────────────────────
              SectionHeader(title: 'Split Method'),
              const SizedBox(height: 10),
              Row(
                children: [
                  // Only show Equal, Percent, Custom (removed Exact — same as Custom)
                  for (final method in [SplitMethod.equal, SplitMethod.percentage, SplitMethod.custom])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _splitMethod = method),
                        child: AnimatedContainer(
                          duration: 200.ms,
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: _splitMethod == method ? AppTheme.primary.withOpacity(0.15) : cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _splitMethod == method ? AppTheme.primary : border,
                              width: _splitMethod == method ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                method == SplitMethod.equal
                                    ? Icons.balance_rounded
                                    : method == SplitMethod.percentage
                                        ? Icons.percent_rounded
                                        : Icons.edit_rounded,
                                color: _splitMethod == method ? AppTheme.primary : AppTheme.textMuted,
                                size: 20,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                method == SplitMethod.equal ? 'Equal' : method == SplitMethod.percentage ? 'Percent' : 'Custom',
                                style: TextStyle(
                                  color: _splitMethod == method ? AppTheme.primary : textSecondary,
                                  fontSize: 11,
                                  fontWeight: _splitMethod == method ? FontWeight.w600 : FontWeight.normal,
                                  fontFamily: 'Sora',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ).animate().fadeIn(delay: 250.ms),

              const SizedBox(height: 20),

              // ─── Split Between ────────────────────────────────────
              SectionHeader(title: 'Split Between'),
              const SizedBox(height: 10),
              ...widget.group.members.asMap().entries.map((entry) {
                final member = entry.value;
                final included = _memberIncluded[member.uid] ?? true;
                final isEqual = _splitMethod == SplitMethod.equal;

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: included ? cardBg : (isDark ? AppTheme.bgCard : AppTheme.bgCardWhite),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: included ? AppTheme.primary.withOpacity(0.3) : border),
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _memberIncluded[member.uid] = !included),
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: included ? AppTheme.primary : Colors.transparent,
                            border: Border.all(color: included ? AppTheme.primary : AppTheme.textMuted, width: 2),
                          ),
                          child: included ? const Icon(Icons.check_rounded, color: Colors.white, size: 14) : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      AvatarWidget(initials: member.initials, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          member.uid == widget.currentUser.uid ? '${member.name} (You)' : member.name,
                          style: TextStyle(
                            color: included ? textPrimary : AppTheme.textMuted,
                            fontSize: 14,
                            fontFamily: 'Sora',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (isEqual && included)
                        Text(
                          '₹${_getSplitAmount(member).toStringAsFixed(2)}',
                          style: const TextStyle(color: AppTheme.secondary, fontSize: 13, fontWeight: FontWeight.w600, fontFamily: 'Sora'),
                        )
                      else if (!isEqual && included)
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: _customCtrls[member.uid],
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.right,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(color: textPrimary, fontSize: 13, fontFamily: 'Sora'),
                            decoration: InputDecoration(
                              hintText: _splitMethod == SplitMethod.percentage ? '%' : '0.00',
                              hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                              prefixText: _splitMethod == SplitMethod.percentage ? '' : '₹',
                              prefixStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                              filled: true,
                              fillColor: isDark ? AppTheme.bgSurface : AppTheme.bgSurfaceLight,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ).animate().fadeIn(delay: (entry.key * 50 + 300).ms);
              }),

              // Validation feedback
              if (_splitMethod != SplitMethod.equal && _totalAmount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _splitMethod == SplitMethod.percentage
                            ? 'Total: ${_customTotal.toStringAsFixed(1)}%'
                            : 'Allocated: ₹${_customTotal.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: _isValid ? AppTheme.success : AppTheme.danger,
                          fontSize: 13,
                          fontFamily: 'Sora',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        _splitMethod == SplitMethod.percentage ? 'Should be 100%' : 'Total: ₹${_totalAmount.toStringAsFixed(2)}',
                        style: TextStyle(color: textSecondary, fontSize: 12, fontFamily: 'Sora'),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // ─── Notes ───────────────────────────────────────────
              AppTextField(
                label: 'Notes (optional)',
                controller: _notesCtrl,
                maxLines: 2,
                prefixIcon: const Icon(Icons.notes_rounded, color: AppTheme.textMuted, size: 20),
              ).animate().fadeIn(delay: 350.ms),

              const SizedBox(height: 28),

              GradientButton(
                text: 'Add Expense',
                onPressed: _saveExpense,
                isLoading: _isLoading,
                icon: Icons.add_circle_outline_rounded,
              ).animate().fadeIn(delay: 400.ms),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}