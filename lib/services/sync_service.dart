// lib/services/sync_service.dart
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/expense_model.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';
import 'local_database.dart';
import 'firestore_service.dart';

/// SyncService coordinates between SQLite (local) and Firebase (cloud).
/// - Online: writes to both SQLite + Firebase
/// - Offline: writes to SQLite only, marks as 'pending'
/// - On reconnect: syncs all pending SQLite records to Firebase
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final _local = LocalDatabase();
  final _remote = FirestoreService();
  final _connectivity = Connectivity();

  bool _isOnline = true;

  Future<void> initialize() async {
    // Check initial connectivity
    final result = await _connectivity.checkConnectivity();
    _isOnline = result != ConnectivityResult.none;

    // Listen for connectivity changes
    _connectivity.onConnectivityChanged.listen((result) {
      final wasOffline = !_isOnline;
      _isOnline = result != ConnectivityResult.none;

      // When coming back online, sync pending records
      if (wasOffline && _isOnline) {
        syncPendingToFirebase();
      }
    });
  }

  bool get isOnline => _isOnline;

  // ════════════════════════════════════════════════════════════════════
  // GROUP OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<String> createGroup({
    required String name,
    required String createdByUid,
    required List<GroupMember> members,
    required GroupCategory category,
  }) async {
    if (_isOnline) {
      // Online: write to Firebase first, then cache locally
      final groupId = await _remote.createGroup(
        name: name,
        createdByUid: createdByUid,
        members: members,
        category: category,
      );
      final group = GroupModel(
        id: groupId,
        name: name,
        createdBy: createdByUid,
        members: members,
        category: category,
        createdAt: DateTime.now(),
      );
      await _local.insertOrUpdateGroup(group, syncStatus: 'synced');
      return groupId;
    } else {
      // Offline: write to SQLite, mark as pending
      final groupId = 'local_${DateTime.now().millisecondsSinceEpoch}';
      final group = GroupModel(
        id: groupId,
        name: name,
        createdBy: createdByUid,
        members: members,
        category: category,
        createdAt: DateTime.now(),
      );
      await _local.insertOrUpdateGroup(group, syncStatus: 'pending');
      return groupId;
    }
  }

  Stream<List<GroupModel>> getUserGroupsStream(String uid) {
    if (_isOnline) {
      return _remote.getUserGroupsStreamV2(uid).map((groups) {
        for (final group in groups) {
          _local.insertOrUpdateGroup(group, syncStatus: 'synced');
        }
        return groups;
      });
    } else {
      return Stream.fromFuture(_local.getGroupsForUser(uid));
    }
  }

  Stream<GroupModel?> getGroupStream(String groupId) {
    if (_isOnline) {
      return _remote.getGroupStream(groupId).map((group) {
        if (group != null) {
          _local.insertOrUpdateGroup(group, syncStatus: 'synced');
        }
        return group;
      });
    } else {
      return Stream.fromFuture(_local.getGroup(groupId));
    }
  }

  Future<void> markGroupAsSettled(String groupId) async {
    await _local.updateGroupSettled(groupId, true);
    if (_isOnline) {
      await _remote.markGroupAsSettled(groupId);
    }
  }

  Future<void> deleteGroup(String groupId) async {
    await _local.deleteGroup(groupId);
    if (_isOnline) {
      await _remote.deleteGroup(groupId);
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // EXPENSE OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<String> addExpense(ExpenseModel expense) async {
    if (_isOnline) {
      // Online: write to Firebase, cache locally
      final expenseId = await _remote.addExpense(expense);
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
      await _local.insertOrUpdateExpense(expenseWithId, syncStatus: 'synced');
      return expenseId;
    } else {
      // Offline: write to SQLite only
      final expenseId =
          'local_expense_${DateTime.now().millisecondsSinceEpoch}';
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
      await _local.insertOrUpdateExpense(expenseWithId, syncStatus: 'pending');
      // Update local group total
      final expenses =
          await _local.getExpensesForGroup(expense.groupId);
      final total =
          expenses.fold<double>(0, (sum, e) => sum + e.amount);
      await _local.updateGroupTotal(expense.groupId, total);
      return expenseId;
    }
  }

  Stream<List<ExpenseModel>> getGroupExpensesStream(String groupId) {
    if (_isOnline) {
      // Online: use Firebase stream, cache locally
      return _remote.getGroupExpensesStream(groupId).map((expenses) {
        for (final expense in expenses) {
          _local.insertOrUpdateExpense(expense, syncStatus: 'synced');
        }
        return expenses;
      });
    } else {
      // Offline: return from SQLite
      return Stream.fromFuture(_local.getExpensesForGroup(groupId));
    }
  }

  Future<List<ExpenseModel>> getGroupExpenses(String groupId) async {
    if (_isOnline) {
      return await _remote.getGroupExpenses(groupId);
    } else {
      return await _local.getExpensesForGroup(groupId);
    }
  }

  Future<void> deleteExpense(String expenseId, String groupId) async {
    await _local.deleteExpense(expenseId);
    if (_isOnline) {
      await _remote.deleteExpense(expenseId, groupId);
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // USER OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<UserModel?> getUser(String uid) async {
    if (_isOnline) {
      final user = await _remote.getUser(uid);
      if (user != null) await _local.insertOrUpdateUser(user);
      return user;
    } else {
      return await _local.getUser(uid);
    }
  }

  Future<UserModel?> getUserData(String uid) async {
    return getUser(uid);
  }

  Future<UserModel?> findUserByEmail(String email) async {
    if (_isOnline) {
      return await _remote.findUserByEmail(email);
    } else {
      return await _local.findUserByEmail(email);
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // SETTLEMENT OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<void> recordSettlement({
    required String groupId,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
    required double amount,
  }) async {
    await _local.insertSettlement(
      groupId: groupId,
      fromUid: fromUid,
      fromName: fromName,
      toUid: toUid,
      toName: toName,
      amount: amount,
      syncStatus: _isOnline ? 'synced' : 'pending',
    );

    if (_isOnline) {
      await _remote.recordSettlement(
        groupId: groupId,
        fromUid: fromUid,
        fromName: fromName,
        toUid: toUid,
        toName: toName,
        amount: amount,
      );
    }
  }

  // ════════════════════════════════════════════════════════════════════
  // SYNC PENDING RECORDS TO FIREBASE
  // ════════════════════════════════════════════════════════════════════

  /// Called when device comes back online.
  /// Pushes all pending SQLite records to Firebase.
  Future<void> syncPendingToFirebase() async {
    if (!_isOnline) return;

    try {
      // Sync pending expenses
      final pendingExpenses = await _local.getPendingExpenses();
      for (final expense in pendingExpenses) {
        try {
          await _remote.addExpense(expense);
          await _local.markExpenseSynced(expense.id);
        } catch (e) {
          // Skip if already exists or other error
        }
      }

      // Sync pending groups
      final pendingGroups = await _local.getPendingGroups();
      for (final group in pendingGroups) {
        try {
          await _remote.createGroup(
            name: group.name,
            createdByUid: group.createdBy,
            members: group.members,
            category: group.category,
          );
        } catch (e) {
          // Skip if already exists
        }
      }
    } catch (e) {
      // Silent fail — will retry next time
    }
  }
}