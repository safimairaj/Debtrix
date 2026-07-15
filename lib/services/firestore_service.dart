// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/group_model.dart';
import '../models/expense_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // ════════════════════════════════════════════════════════════════════
  // GROUP OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  /// Create a new group
  Future<String> createGroup({
    required String name,
    required String createdByUid,
    required List<GroupMember> members,
    required GroupCategory category,
  }) async {
    final groupId = _uuid.v4();
    final group = GroupModel(
      id: groupId,
      name: name,
      createdBy: createdByUid,
      members: members,
      category: category,
      createdAt: DateTime.now(),
    );

    await _db.collection('groups').doc(groupId).set(group.toMap());
    return groupId;
  }

  /// Get groups for a specific user (real-time stream)
  Stream<List<GroupModel>> getUserGroupsStream(String uid) {
    return _db
        .collection('groups')
        .where('members', arrayContains: {'uid': uid})
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => GroupModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Fallback: fetch groups by checking member UIDs
  Stream<List<GroupModel>> getUserGroupsStreamV2(String uid) {
    return _db
        .collection('groups')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .where((doc) {
            final data = doc.data();
            final members = (data['members'] as List<dynamic>?) ?? [];
            return members.any((m) => (m as Map)['uid'] == uid);
          })
          .map((doc) => GroupModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  /// Get a single group as real-time stream
  Stream<GroupModel?> getGroupStream(String groupId) {
    return _db.collection('groups').doc(groupId).snapshots().map((doc) {
      if (doc.exists) return GroupModel.fromMap(doc.data()!, doc.id);
      return null;
    });
  }

  /// Get a single group
  Future<GroupModel?> getGroup(String groupId) async {
    final doc = await _db.collection('groups').doc(groupId).get();
    if (doc.exists) return GroupModel.fromMap(doc.data()!, doc.id);
    return null;
  }

  /// Add member to group
  Future<void> addMemberToGroup(String groupId, GroupMember member) async {
    await _db.collection('groups').doc(groupId).update({
      'members': FieldValue.arrayUnion([member.toMap()]),
    });
  }

  /// Update group total expenses
  Future<void> updateGroupTotal(String groupId, double total) async {
    await _db.collection('groups').doc(groupId).update({
      'totalExpenses': total,
    });
  }

  /// Delete group
  Future<void> deleteGroup(String groupId) async {
    // Delete all expenses in group
    final expenses = await _db
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .get();

    final batch = _db.batch();
    for (final doc in expenses.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_db.collection('groups').doc(groupId));
    await batch.commit();
  }

  // ════════════════════════════════════════════════════════════════════
  // EXPENSE OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  /// Add a new expense
  Future<String> addExpense(ExpenseModel expense) async {
    final expenseId = _uuid.v4();
    final expenseWithId = ExpenseModel(
      id: expenseId,
      groupId: expense.groupId,
      description: expense.description,
      amount: expense.amount,
      paidByUid: expense.paidByUid,
      paidByName: expense.paidByName,
      splits: expense.splits,
      splitMethod: expense.splitMethod,
      category: expense.category,
      createdAt: expense.createdAt,
      notes: expense.notes,
    );

    await _db.collection('expenses').doc(expenseId).set(expenseWithId.toMap());

    // Reset settled status and update group total
    await _db.collection('groups').doc(expense.groupId).update({
      'isSettled': false,
    });
    await _updateGroupTotal(expense.groupId);

    return expenseId;
  }

  /// Get expenses for a group (real-time stream)
  Stream<List<ExpenseModel>> getGroupExpensesStream(String groupId) {
    return _db
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ExpenseModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Get expenses for a group (one-time fetch)
  Future<List<ExpenseModel>> getGroupExpenses(String groupId) async {
    final snapshot = await _db
        .collection('expenses')
        .where('groupId', isEqualTo: groupId)
        .get();

    return snapshot.docs
        .map((doc) => ExpenseModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  /// Delete expense
  Future<void> deleteExpense(String expenseId, String groupId) async {
    await _db.collection('expenses').doc(expenseId).delete();
    await _updateGroupTotal(groupId);
  }

  /// Update group's total expense amount
  Future<void> _updateGroupTotal(String groupId) async {
    final expenses = await getGroupExpenses(groupId);
    final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    await updateGroupTotal(groupId, total);
  }

  // ════════════════════════════════════════════════════════════════════
  // USER OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) return UserModel.fromMap(doc.data()!);
    return null;
  }

  Future<UserModel?> getUserData(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) return UserModel.fromMap(doc.data()!);
    return null;
  }

  Future<UserModel?> findUserByEmail(String email) async {
    final query = await _db
        .collection('users')
        .where('email', isEqualTo: email.toLowerCase().trim())
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return UserModel.fromMap(query.docs.first.data());
    }
    return null;
  }

  // ════════════════════════════════════════════════════════════════════
  // SETTLEMENT RECORDS
  // ════════════════════════════════════════════════════════════════════

  /// Mark a group as fully settled
  Future<void> markGroupAsSettled(String groupId) async {
    await _db.collection('groups').doc(groupId).update({
      'isSettled': true,
      'settledAt': Timestamp.now(),
    });
  }

  Future<void> recordSettlement({
    required String groupId,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
    required double amount,
  }) async {
    await _db.collection('settlements').add({
      'groupId': groupId,
      'fromUid': fromUid,
      'fromName': fromName,
      'toUid': toUid,
      'toName': toName,
      'amount': amount,
      'settledAt': Timestamp.now(),
    });
  }
}