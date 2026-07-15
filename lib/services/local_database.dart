// lib/services/local_database.dart
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense_model.dart';
import '../models/group_model.dart';
import '../models/user_model.dart';

/// SQLite local database for offline persistence.
/// On web: uses in-memory cache (SQLite not supported in browsers).
/// On mobile/desktop: uses SQLite for full offline persistence.
class LocalDatabase {
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();

  static Database? _db;

  // In-memory cache for web
  final Map<String, Map<String, dynamic>> _groupCache = {};
  final Map<String, Map<String, dynamic>> _expenseCache = {};
  final Map<String, Map<String, dynamic>> _userCache = {};

  bool get _useMemory => kIsWeb;

  Future<Database> get database async {
    if (_useMemory) throw Exception('Using memory cache on web');
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'smart_expense_splitter.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    // Groups table
    await db.execute('''
      CREATE TABLE groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        createdBy TEXT NOT NULL,
        members TEXT NOT NULL,
        category TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        totalExpenses REAL DEFAULT 0,
        isSettled INTEGER DEFAULT 0,
        syncStatus TEXT DEFAULT 'synced'
      )
    ''');

    // Expenses table
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        groupId TEXT NOT NULL,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        paidByUid TEXT NOT NULL,
        paidByName TEXT NOT NULL,
        splits TEXT NOT NULL,
        splitMethod TEXT NOT NULL,
        category TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        notes TEXT,
        receiptUrl TEXT,
        syncStatus TEXT DEFAULT 'synced'
      )
    ''');

    // Users table
    await db.execute('''
      CREATE TABLE users (
        uid TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        name TEXT NOT NULL,
        photoUrl TEXT,
        upiId TEXT,
        createdAt INTEGER NOT NULL,
        syncStatus TEXT DEFAULT 'synced'
      )
    ''');

    // Settlements table
    await db.execute('''
      CREATE TABLE settlements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        groupId TEXT NOT NULL,
        fromUid TEXT NOT NULL,
        fromName TEXT NOT NULL,
        toUid TEXT NOT NULL,
        toName TEXT NOT NULL,
        amount REAL NOT NULL,
        settledAt INTEGER NOT NULL,
        syncStatus TEXT DEFAULT 'synced'
      )
    ''');
  }

  // ════════════════════════════════════════════════════════════════════
  // GROUP OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<void> insertOrUpdateGroup(GroupModel group,
      {String syncStatus = 'synced'}) async {
    if (_useMemory) {
      _groupCache[group.id] = {
        ...group.toMap(),
        'id': group.id,
        'syncStatus': syncStatus,
      };
      return;
    }
    final db = await database;
    await db.insert(
      'groups',
      {
        'id': group.id,
        'name': group.name,
        'createdBy': group.createdBy,
        'members': jsonEncode(group.members.map((m) => m.toMap()).toList()),
        'category': group.category.name,
        'createdAt': group.createdAt.millisecondsSinceEpoch,
        'totalExpenses': group.totalExpenses,
        'isSettled': group.isSettled ? 1 : 0,
        'syncStatus': syncStatus,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<GroupModel>> getGroupsForUser(String uid) async {
    if (_useMemory) {
      return _groupCache.values
          .map((m) => _groupFromMap(m))
          .where((g) => g.members.any((m) => m.uid == uid))
          .toList();
    }
    final db = await database;
    final maps = await db.query('groups');
    final groups = maps.map((map) => _groupFromMap(map)).toList();
    // Filter groups where user is a member
    return groups.where((g) => g.members.any((m) => m.uid == uid)).toList();
  }

  Future<GroupModel?> getGroup(String groupId) async {
    if (_useMemory) {
      final m = _groupCache[groupId];
      return m != null ? _groupFromMap(m) : null;
    }
    final db = await database;
    final maps =
        await db.query('groups', where: 'id = ?', whereArgs: [groupId]);
    if (maps.isEmpty) return null;
    return _groupFromMap(maps.first);
  }

  Future<void> updateGroupSettled(String groupId, bool isSettled) async {
    if (_useMemory) {
      if (_groupCache.containsKey(groupId)) {
        _groupCache[groupId]!['isSettled'] = isSettled;
      }
      return;
    }
    final db = await database;
    await db.update(
      'groups',
      {'isSettled': isSettled ? 1 : 0, 'syncStatus': 'pending'},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<void> updateGroupTotal(String groupId, double total) async {
    if (_useMemory) {
      if (_groupCache.containsKey(groupId)) {
        _groupCache[groupId]!['totalExpenses'] = total;
      }
      return;
    }
    final db = await database;
    await db.update(
      'groups',
      {'totalExpenses': total},
      where: 'id = ?',
      whereArgs: [groupId],
    );
  }

  Future<void> deleteGroup(String groupId) async {
    if (_useMemory) {
      _groupCache.remove(groupId);
      _expenseCache.removeWhere((k, v) => v['groupId'] == groupId);
      return;
    }
    final db = await database;
    await db.delete('groups', where: 'id = ?', whereArgs: [groupId]);
    await db.delete('expenses', where: 'groupId = ?', whereArgs: [groupId]);
  }

  Future<List<GroupModel>> getPendingGroups() async {
    if (_useMemory) {
      return _groupCache.values
          .where((m) => m['syncStatus'] == 'pending')
          .map((m) => _groupFromMap(m))
          .toList();
    }
    final db = await database;
    final maps = await db.query('groups',
        where: 'syncStatus = ?', whereArgs: ['pending']);
    return maps.map((m) => _groupFromMap(m)).toList();
  }

  GroupModel _groupFromMap(Map<String, dynamic> map) {
    final membersJson = jsonDecode(map['members'] as String) as List;
    return GroupModel(
      id: map['id'] as String,
      name: map['name'] as String,
      createdBy: map['createdBy'] as String,
      members: membersJson
          .map((m) => GroupMember.fromMap(m as Map<String, dynamic>))
          .toList(),
      category: GroupCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => GroupCategory.other,
      ),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      totalExpenses: (map['totalExpenses'] as num?)?.toDouble() ?? 0,
      isSettled: (map['isSettled'] as int?) == 1,
    );
  }

  // ════════════════════════════════════════════════════════════════════
  // EXPENSE OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<void> insertOrUpdateExpense(ExpenseModel expense,
      {String syncStatus = 'synced'}) async {
    if (_useMemory) {
      _expenseCache[expense.id] = {
        'id': expense.id,
        'groupId': expense.groupId,
        'description': expense.description,
        'amount': expense.amount,
        'paidByUid': expense.paidByUid,
        'paidByName': expense.paidByName,
        'splits': jsonEncode(expense.splits.map((s) => s.toMap()).toList()),
        'splitMethod': expense.splitMethod.name,
        'category': expense.category.name,
        'createdAt': expense.createdAt.millisecondsSinceEpoch,
        'notes': expense.notes,
        'receiptUrl': expense.receiptUrl,
        'syncStatus': syncStatus,
      };
      return;
    }
    final db = await database;
    await db.insert(
      'expenses',
      {
        'id': expense.id,
        'groupId': expense.groupId,
        'description': expense.description,
        'amount': expense.amount,
        'paidByUid': expense.paidByUid,
        'paidByName': expense.paidByName,
        'splits': jsonEncode(expense.splits.map((s) => s.toMap()).toList()),
        'splitMethod': expense.splitMethod.name,
        'category': expense.category.name,
        'createdAt': expense.createdAt.millisecondsSinceEpoch,
        'notes': expense.notes,
        'receiptUrl': expense.receiptUrl,
        'syncStatus': syncStatus,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ExpenseModel>> getExpensesForGroup(String groupId) async {
    if (_useMemory) {
      return _expenseCache.values
          .where((m) => m['groupId'] == groupId)
          .map((m) => _expenseFromMap(m))
          .toList();
    }
    final db = await database;
    final maps = await db.query('expenses',
        where: 'groupId = ?', whereArgs: [groupId]);
    return maps.map((map) => _expenseFromMap(map)).toList();
  }

  Future<void> deleteExpense(String expenseId) async {
    if (_useMemory) {
      _expenseCache.remove(expenseId);
      return;
    }
    final db = await database;
    await db
        .delete('expenses', where: 'id = ?', whereArgs: [expenseId]);
  }

  Future<List<ExpenseModel>> getPendingExpenses() async {
    if (_useMemory) {
      return _expenseCache.values
          .where((m) => m['syncStatus'] == 'pending')
          .map((m) => _expenseFromMap(m))
          .toList();
    }
    final db = await database;
    final maps = await db.query('expenses',
        where: 'syncStatus = ?', whereArgs: ['pending']);
    return maps.map((m) => _expenseFromMap(m)).toList();
  }

  Future<void> markExpenseSynced(String expenseId) async {
    if (_useMemory) {
      if (_expenseCache.containsKey(expenseId)) {
        _expenseCache[expenseId]!['syncStatus'] = 'synced';
      }
      return;
    }
    final db = await database;
    await db.update('expenses', {'syncStatus': 'synced'},
        where: 'id = ?', whereArgs: [expenseId]);
  }

  ExpenseModel _expenseFromMap(Map<String, dynamic> map) {
    final splitsJson = jsonDecode(map['splits'] as String) as List;
    return ExpenseModel(
      id: map['id'] as String,
      groupId: map['groupId'] as String,
      description: map['description'] as String,
      amount: (map['amount'] as num).toDouble(),
      paidByUid: map['paidByUid'] as String,
      paidByName: map['paidByName'] as String,
      splits: splitsJson
          .map((s) => ExpenseSplit.fromMap(s as Map<String, dynamic>))
          .toList(),
      splitMethod: SplitMethod.values.firstWhere(
        (e) => e.name == map['splitMethod'],
        orElse: () => SplitMethod.equal,
      ),
      category: ExpenseCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      notes: map['notes'] as String?,
      receiptUrl: map['receiptUrl'] as String?,
    );
  }

  // ════════════════════════════════════════════════════════════════════
  // USER OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<void> insertOrUpdateUser(UserModel user) async {
    if (_useMemory) {
      _userCache[user.uid] = {
        'uid': user.uid,
        'email': user.email,
        'name': user.name,
        'photoUrl': user.photoUrl,
        'upiId': user.upiId,
        'createdAt': user.createdAt.millisecondsSinceEpoch,
      };
      return;
    }
    final db = await database;
    await db.insert(
      'users',
      {
        'uid': user.uid,
        'email': user.email,
        'name': user.name,
        'photoUrl': user.photoUrl,
        'upiId': user.upiId,
        'createdAt': user.createdAt.millisecondsSinceEpoch,
        'syncStatus': 'synced',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> getUser(String uid) async {
    if (_useMemory) {
      final m = _userCache[uid];
      return m != null ? _userFromMap(m) : null;
    }
    final db = await database;
    final maps =
        await db.query('users', where: 'uid = ?', whereArgs: [uid]);
    if (maps.isEmpty) return null;
    return _userFromMap(maps.first);
  }

  Future<UserModel?> findUserByEmail(String email) async {
    if (_useMemory) {
      final m = _userCache.values
          .firstWhere((m) => m['email'] == email.toLowerCase(),
              orElse: () => {});
      return m.isNotEmpty ? _userFromMap(m) : null;
    }
    final db = await database;
    final maps = await db
        .query('users', where: 'email = ?', whereArgs: [email.toLowerCase()]);
    if (maps.isEmpty) return null;
    return _userFromMap(maps.first);
  }

  UserModel _userFromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String,
      email: map['email'] as String,
      name: map['name'] as String,
      photoUrl: map['photoUrl'] as String?,
      upiId: map['upiId'] as String?,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  // SETTLEMENT OPERATIONS
  // ════════════════════════════════════════════════════════════════════

  Future<void> insertSettlement({
    required String groupId,
    required String fromUid,
    required String fromName,
    required String toUid,
    required String toName,
    required double amount,
    String syncStatus = 'synced',
  }) async {
    if (_useMemory) return; // settlements don't need local cache
    final db = await database;
    await db.insert('settlements', {
      'groupId': groupId,
      'fromUid': fromUid,
      'fromName': fromName,
      'toUid': toUid,
      'toName': toName,
      'amount': amount,
      'settledAt': DateTime.now().millisecondsSinceEpoch,
      'syncStatus': syncStatus,
    });
  }

  /// Close the database
  Future<void> close() async {
    final db = await database;
    await db.close();
    _db = null;
  }

  /// Clear all data (for testing/logout)
  Future<void> clearAll() async {
    if (_useMemory) {
      _groupCache.clear();
      _expenseCache.clear();
      _userCache.clear();
      return;
    }
    final db = await database;
    await db.delete('groups');
    await db.delete('expenses');
    await db.delete('users');
    await db.delete('settlements');
  }
}