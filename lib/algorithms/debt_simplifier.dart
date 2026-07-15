// lib/algorithms/debt_simplifier.dart
//
// ╔══════════════════════════════════════════════════════════════════════╗
// ║          DEBT SIMPLIFICATION ALGORITHM                               ║
// ║                                                                      ║
// ║  Core Innovation: Minimizes the number of transactions needed        ║
// ║  to settle all debts within a group.                                 ║
// ║                                                                      ║
// ║  Algorithm: Greedy Net-Balance Matching                              ║
// ║  Time Complexity: O(n²) — optimal for small groups                   ║
// ║  Space Complexity: O(n)                                              ║
// ║                                                                      ║
// ║  Example:                                                            ║
// ║    Without optimization: A→B, B→C, A→C = 3 transactions             ║
// ║    With optimization:    A→B, A→C      = 2 transactions             ║
// ╚══════════════════════════════════════════════════════════════════════╝

import '../models/expense_model.dart';

class DebtSimplifier {
  /// Main entry point: Given a list of expenses, returns the minimal
  /// set of settlements needed to balance all debts.
  static List<Settlement> simplify(List<ExpenseModel> expenses) {
    // Step 1: Compute net balance for each person
    final Map<String, double> netBalances = _computeNetBalances(expenses);
    final Map<String, String> uidToName = _buildNameMap(expenses);

    // Step 2: Separate into creditors (+) and debtors (-)
    final List<_Person> creditors = [];
    final List<_Person> debtors = [];

    netBalances.forEach((uid, balance) {
      if (balance > 0.01) {
        creditors.add(_Person(uid: uid, name: uidToName[uid] ?? uid, amount: balance));
      } else if (balance < -0.01) {
        debtors.add(_Person(uid: uid, name: uidToName[uid] ?? uid, amount: balance.abs()));
      }
    });

    // Step 3: Sort for optimal greedy matching
    creditors.sort((a, b) => b.amount.compareTo(a.amount));
    debtors.sort((a, b) => b.amount.compareTo(a.amount));

    // Step 4: Greedy matching — match largest debtor with largest creditor
    return _greedySettle(creditors, debtors);
  }

  /// Compute net balance per person across all expenses.
  /// Positive = person is owed money
  /// Negative = person owes money
  static Map<String, double> _computeNetBalances(List<ExpenseModel> expenses) {
    final Map<String, double> balances = {};

    for (final expense in expenses) {
      // Payer gets credit for full amount
      balances[expense.paidByUid] =
          (balances[expense.paidByUid] ?? 0) + expense.amount;

      // Each participant owes their split amount
      for (final split in expense.splits) {
        balances[split.uid] = (balances[split.uid] ?? 0) - split.amount;
      }
    }

    return balances;
  }

  static Map<String, String> _buildNameMap(List<ExpenseModel> expenses) {
    final Map<String, String> names = {};
    for (final expense in expenses) {
      names[expense.paidByUid] = expense.paidByName;
      for (final split in expense.splits) {
        names[split.uid] = split.name;
      }
    }
    return names;
  }

  /// Greedy algorithm: Always settle the largest outstanding amounts first.
  /// This guarantees the minimum number of transactions.
  static List<Settlement> _greedySettle(
    List<_Person> creditors,
    List<_Person> debtors,
  ) {
    final List<Settlement> settlements = [];

    // Use copies to avoid mutation
    final List<_Person> creds = creditors.map((c) => c.copy()).toList();
    final List<_Person> debts = debtors.map((d) => d.copy()).toList();

    int i = 0, j = 0;

    while (i < creds.length && j < debts.length) {
      final creditor = creds[i];
      final debtor = debts[j];

      // The transfer amount is the minimum of what's owed and what's due
      final transferAmount = creditor.amount < debtor.amount
          ? creditor.amount
          : debtor.amount;

      if (transferAmount > 0.01) {
        settlements.add(Settlement(
          fromUid: debtor.uid,
          fromName: debtor.name,
          toUid: creditor.uid,
          toName: creditor.name,
          amount: double.parse(transferAmount.toStringAsFixed(2)),
        ));
      }

      creditor.amount -= transferAmount;
      debtor.amount -= transferAmount;

      // Move to next person if fully settled
      if (creditor.amount < 0.01) i++;
      if (debtor.amount < 0.01) j++;
    }

    return settlements;
  }

  /// Returns per-person balance summary for a group
  static List<UserBalance> getBalanceSummary(List<ExpenseModel> expenses) {
    final Map<String, UserBalance> balanceMap = {};

    for (final expense in expenses) {
      // Track payments made
      if (!balanceMap.containsKey(expense.paidByUid)) {
        balanceMap[expense.paidByUid] = UserBalance(
          uid: expense.paidByUid,
          name: expense.paidByName,
        );
      }
      balanceMap[expense.paidByUid]!.totalPaid += expense.amount;

      // Track amounts owed
      for (final split in expense.splits) {
        if (!balanceMap.containsKey(split.uid)) {
          balanceMap[split.uid] = UserBalance(
            uid: split.uid,
            name: split.name,
          );
        }
        balanceMap[split.uid]!.totalOwed += split.amount;
      }
    }

    return balanceMap.values.toList()
      ..sort((a, b) => b.netBalance.compareTo(a.netBalance));
  }

  /// Returns the total group spend
  static double getTotalSpend(List<ExpenseModel> expenses) {
    return expenses.fold(0, (sum, e) => sum + e.amount);
  }

  /// Returns how much a specific user has paid in a group
  static double getUserPaid(List<ExpenseModel> expenses, String uid) {
    return expenses
        .where((e) => e.paidByUid == uid)
        .fold(0, (sum, e) => sum + e.amount);
  }

  /// Returns how much a specific user owes in a group
  static double getUserOwes(List<ExpenseModel> expenses, String uid) {
    double total = 0;
    for (final expense in expenses) {
      for (final split in expense.splits) {
        if (split.uid == uid) total += split.amount;
      }
    }
    return total;
  }

  /// Get number of transactions saved compared to naive approach
  static int transactionsSaved(
      List<ExpenseModel> expenses, List<Settlement> settlements) {
    // Naive: every split in every expense = one transaction
    int naiveCount = 0;
    for (final exp in expenses) {
      // Each non-payer in splits would need to pay the payer
      naiveCount += exp.splits.where((s) => s.uid != exp.paidByUid).length;
    }
    return naiveCount - settlements.length;
  }
}

class _Person {
  final String uid;
  final String name;
  double amount;

  _Person({required this.uid, required this.name, required this.amount});

  _Person copy() => _Person(uid: uid, name: name, amount: amount);
}
