// lib/models/expense_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum SplitMethod { equal, percentage, custom, exactAmount }

extension SplitMethodExt on SplitMethod {
  String get label {
    switch (this) {
      case SplitMethod.equal: return 'Equal Split';
      case SplitMethod.percentage: return 'By Percentage';
      case SplitMethod.custom: return 'Custom Amount';
      case SplitMethod.exactAmount: return 'Exact Amount';
    }
  }

  String get icon {
    switch (this) {
      case SplitMethod.equal: return '⚖️';
      case SplitMethod.percentage: return '%';
      case SplitMethod.custom: return '✏️';
      case SplitMethod.exactAmount: return '₹';
    }
  }
}

enum ExpenseCategory {
  food,
  transport,
  accommodation,
  entertainment,
  shopping,
  utilities,
  medical,
  other
}

extension ExpenseCategoryExt on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.food: return 'Food';
      case ExpenseCategory.transport: return 'Transport';
      case ExpenseCategory.accommodation: return 'Accommodation';
      case ExpenseCategory.entertainment: return 'Entertainment';
      case ExpenseCategory.shopping: return 'Shopping';
      case ExpenseCategory.utilities: return 'Utilities';
      case ExpenseCategory.medical: return 'Medical';
      case ExpenseCategory.other: return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case ExpenseCategory.food: return '🍽️';
      case ExpenseCategory.transport: return '🚗';
      case ExpenseCategory.accommodation: return '🏨';
      case ExpenseCategory.entertainment: return '🎬';
      case ExpenseCategory.shopping: return '🛍️';
      case ExpenseCategory.utilities: return '⚡';
      case ExpenseCategory.medical: return '💊';
      case ExpenseCategory.other: return '📦';
    }
  }
}

class ExpenseSplit {
  final String uid;
  final String name;
  final double amount;
  final bool isPaid;

  ExpenseSplit({
    required this.uid,
    required this.name,
    required this.amount,
    this.isPaid = false,
  });

  factory ExpenseSplit.fromMap(Map<String, dynamic> map) {
    return ExpenseSplit(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      isPaid: map['isPaid'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'amount': amount,
      'isPaid': isPaid,
    };
  }
}

class ExpenseModel {
  final String id;
  final String groupId;
  final String description;
  final double amount;
  final String paidByUid;
  final String paidByName;
  final List<ExpenseSplit> splits;
  final SplitMethod splitMethod;
  final ExpenseCategory category;
  final DateTime createdAt;
  final String? notes;
  final String? receiptUrl;

  ExpenseModel({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.paidByUid,
    required this.paidByName,
    required this.splits,
    this.splitMethod = SplitMethod.equal,
    this.category = ExpenseCategory.other,
    required this.createdAt,
    this.notes,
    this.receiptUrl,
  });

  factory ExpenseModel.fromMap(Map<String, dynamic> map, String docId) {
    return ExpenseModel(
      id: docId,
      groupId: map['groupId'] ?? '',
      description: map['description'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      paidByUid: map['paidByUid'] ?? '',
      paidByName: map['paidByName'] ?? '',
      splits: (map['splits'] as List<dynamic>?)
              ?.map((s) => ExpenseSplit.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      splitMethod: SplitMethod.values.firstWhere(
        (e) => e.name == map['splitMethod'],
        orElse: () => SplitMethod.equal,
      ),
      category: ExpenseCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      notes: map['notes'],
      receiptUrl: map['receiptUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'groupId': groupId,
      'description': description,
      'amount': amount,
      'paidByUid': paidByUid,
      'paidByName': paidByName,
      'splits': splits.map((s) => s.toMap()).toList(),
      'splitMethod': splitMethod.name,
      'category': category.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'notes': notes,
      'receiptUrl': receiptUrl,
    };
  }
}

// ─── Settlement Model ─────────────────────────────────────────────────────────
class Settlement {
  final String fromUid;
  final String fromName;
  final String toUid;
  final String toName;
  final double amount;

  Settlement({
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.toName,
    required this.amount,
  });

  @override
  String toString() => '$fromName pays $toName ₹${amount.toStringAsFixed(2)}';
}

// ─── Balance Model ────────────────────────────────────────────────────────────
class UserBalance {
  final String uid;
  final String name;
  double totalPaid;
  double totalOwed;

  UserBalance({
    required this.uid,
    required this.name,
    this.totalPaid = 0,
    this.totalOwed = 0,
  });

  double get netBalance => totalPaid - totalOwed;
  bool get isOwed => netBalance > 0;
  bool get owes => netBalance < 0;
}
